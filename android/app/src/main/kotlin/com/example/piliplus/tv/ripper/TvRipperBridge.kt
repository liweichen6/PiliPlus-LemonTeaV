package com.example.piliplus.tv.ripper

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/*
 * The Dart side's way to the Kotlin thread ripper (docs/tv/PLAN.md, M18.5,
 * M18.6): `lib/services/thread_ripper/ripper_player.dart` opens one
 * [TvRipperProxy] (VOD) or [TvRipperLive] (live HLS fMP4) per open of a player
 * and gets its loopback addresses, and passes on the player's buffer and
 * stalls for automatic concurrency on VOD. Each player's [TvRipperAuto]
 * outlives its sessions, as the Dart's lived in the player's controller:
 * learned limits survive a change of video. On every Android device, phones
 * too, for ExoPlayer and mpv alike.
 */
object TvRipperBridge : MethodChannel.MethodCallHandler {
    private const val CHANNEL = "com.example.piliplus/ripper"
    private const val TAG = "TvRipper"

    private class Player {
        val auto = TvRipperAuto()
        var session: TvRipperSession? = null
        val vodProxy: TvRipperProxy? get() = session as? TvRipperProxy
        val liveProxy: TvRipperLive? get() = session as? TvRipperLive
    }

    // On the ripper's loop thread.
    private val players = HashMap<Int, Player>()
    private val nodeTimings = TvRipperNodeTimings()
    @Volatile private var latestLive: TvRipperLive? = null
    @Volatile private var activeNetwork: Network? = null
    @Volatile private var hadNetwork = false
    private val networkCallbackRegistered = AtomicBoolean(false)
    private val main = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(
        SupervisorJob() + TvRipperThreads.loop + CoroutineExceptionHandler { _, error ->
            Log.w(TAG, "ripper bridge task failed", error)
        },
    )

    fun register(engine: FlutterEngine, context: Context? = null) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler(this)
        context?.let(::registerNetworkCallback)
    }

    private fun registerNetworkCallback(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        if (!networkCallbackRegistered.compareAndSet(false, true)) return
        val appContext = context.applicationContext ?: context
        val manager = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return
        try {
            manager.registerDefaultNetworkCallback(
                object : ConnectivityManager.NetworkCallback() {
                    override fun onAvailable(network: Network) {
                        val changed = hadNetwork && activeNetwork != network
                        hadNetwork = true
                        activeNetwork = network
                        if (changed) onNetworkChanged()
                    }

                    override fun onLost(network: Network) {
                        if (activeNetwork == network) {
                            activeNetwork = null
                            onNetworkChanged()
                        }
                    }
                },
            )
        } catch (error: Throwable) {
            networkCallbackRegistered.set(false)
            Log.w(TAG, "could not watch network changes", error)
        }
    }

    /** Clears cross-open node timings and cached DNS failures after a network change (M27.11). */
    internal fun onNetworkChanged() {
        TvRipperProxy.clearDnsCache()
        TvRipperThreads.post { nodeTimings.clear() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id")
        if (id == null) {
            result.error("ripper", "no player id", null)
            return
        }
        when (call.method) {
            "open" -> {
                val video = call.argument<List<String>>("video").orEmpty()
                val audio = call.argument<List<String>>("audio")
                val concurrency = call.argument<Int>("concurrency") ?: 8
                val auto = call.argument<Boolean>("auto") ?: true
                val overseas = call.argument<Boolean>("overseas") ?: false
                val customHosts = call.argument<List<String>>("customHosts").orEmpty()
                val userAgent = call.argument<String>("userAgent").orEmpty()
                scope.launch {
                    val player = players.getOrPut(id, ::Player)
                    val proxy = TvRipperProxy(
                        concurrency.coerceIn(1, 128),
                        overseas,
                        customHosts,
                        if (auto) player.auto else null,
                        userAgent,
                        nodeTimings = nodeTimings,
                    )
                    // The old session serves the player until it asks the
                    // new one: at a switch of quality it reads the old media
                    // until the open swaps it.
                    val old = player.session
                    if (old != null && old === latestLive) latestLive = null
                    old?.let(proxy::takeOver)
                    player.session = proxy
                    try {
                        proxy.start()
                        val videoUrl = proxy.register(video)
                        val audioUrl = audio?.takeIf { it.isNotEmpty() }?.let { proxy.register(it, isAudio = true) }
                        main.post { result.success(mapOf("video" to videoUrl, "audio" to audioUrl)) }
                    } catch (error: CancellationException) {
                        throw error
                    } catch (error: Throwable) {
                        // The direct links play, as when the Dart proxy failed.
                        proxy.close()
                        if (player.session === proxy) player.session = null
                        Log.w(TAG, "ripper session failed to open", error)
                        main.post { result.error("ripper", error.message, null) }
                    }
                }
            }

            "openLive" -> {
                val url = call.argument<String>("url").orEmpty()
                val customHosts = call.argument<List<String>>("customHosts").orEmpty()
                val userAgent = call.argument<String>("userAgent").orEmpty()
                val referer = call.argument<String>("referer").orEmpty()
                if (!TvLiveRules.isPlaylist(TvLiveRules.unwrap(url))) {
                    TvRipperThreads.post {
                        val player = players[id]
                        val old = player?.session
                        if (old != null && old === latestLive) latestLive = null
                        old?.close()
                        player?.session = null
                    }
                    result.success(null)
                    return
                }
                scope.launch {
                    val player = players.getOrPut(id, ::Player)
                    val existing = player.liveProxy?.detachAccel(url, customHosts)
                    val headers = buildMap {
                        if (userAgent.isNotEmpty()) put("User-Agent", userAgent)
                        if (referer.isNotEmpty()) put("Referer", referer)
                    }
                    val live = TvRipperLive(
                        playlistUrl = url,
                        customHosts = customHosts,
                        headers = headers,
                        existingAccel = existing,
                        log = { Log.i(TAG, "live $it") },
                    )
                    player.session?.let(live::takeOver)
                    player.session = live
                    latestLive = live
                    try {
                        val loopbackUrl = live.start()
                        main.post { result.success(mapOf("video" to loopbackUrl)) }
                    } catch (error: CancellationException) {
                        throw error
                    } catch (error: Throwable) {
                        live.close()
                        if (player.session === live) player.session = null
                        if (latestLive === live) latestLive = null
                        Log.w(TAG, "live ripper session failed to open", error)
                        main.post { result.error("ripper", error.message, null) }
                    }
                }
            }

            "close" -> {
                // dispose: the player is gone, and its automatic mode with it.
                val dispose = call.argument<Boolean>("dispose") ?: false
                TvRipperThreads.post {
                    val player = if (dispose) players.remove(id) else players[id]
                    val old = player?.session
                    if (old != null && old === latestLive) latestLive = null
                    old?.close()
                    player?.session = null
                }
                result.success(null)
            }

            "buffer" -> {
                val ahead = call.argument<Double>("ahead") ?: 0.0
                val playing = call.argument<Boolean>("playing") ?: false
                val cacheFull = call.argument<Boolean>("cacheFull")
                TvRipperThreads.post { players[id]?.vodProxy?.buffer(ahead, playing, cacheFull) }
                result.success(null)
            }

            "stall" -> {
                TvRipperThreads.post { players[id]?.vodProxy?.stall() }
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    fun liveStats(): Map<String, Int>? = latestLive?.stats()

    fun liveHosts(): List<String>? = latestLive?.hosts()

    /** ExoPlayer's live room plays, or is paused ([TvLiveAccel.playing]). */
    fun livePlaying(on: Boolean) = TvRipperThreads.post { latestLive?.playing(on) }

    fun nudgeForSeek() = TvRipperThreads.post {
        for (player in players.values) player.vodProxy?.nudgeForSeek()
    }

    fun abortStaleLoad(beforeNanos: Long, videoOnly: Boolean = false) = TvRipperThreads.post {
        for (player in players.values) player.vodProxy?.abortStaleLoad(beforeNanos, videoOnly)
    }
}
