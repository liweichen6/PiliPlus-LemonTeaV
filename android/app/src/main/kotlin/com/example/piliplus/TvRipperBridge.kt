package com.example.piliplus

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/*
 * The Dart side's way to the Kotlin thread ripper (docs/tv/PLAN.md, M18.5):
 * `lib/services/thread_ripper/ripper_player.dart` opens one [TvRipperProxy]
 * per open of a player and gets its loopback addresses, and passes on the
 * player's buffer and stalls for automatic concurrency. Each player's
 * [TvRipperAuto] outlives its sessions, as the Dart's lived in the player's
 * controller: learned limits survive a change of video. On every Android
 * device, phones too, for ExoPlayer and mpv alike.
 */
object TvRipperBridge : MethodChannel.MethodCallHandler {
    private const val CHANNEL = "com.example.piliplus/ripper"
    private const val TAG = "TvRipper"

    private class Player {
        val auto = TvRipperAuto()
        var proxy: TvRipperProxy? = null
    }

    // On the ripper's loop thread.
    private val players = HashMap<Int, Player>()
    private val main = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(
        SupervisorJob() + TvRipperThreads.loop + CoroutineExceptionHandler { _, error ->
            Log.w(TAG, "ripper bridge task failed", error)
        },
    )

    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler(this)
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
                    )
                    // The old session serves the player until it asks the
                    // new one: at a switch of quality it reads the old media
                    // until the open swaps it.
                    player.proxy?.let(proxy::takeOver)
                    player.proxy = proxy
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
                        if (player.proxy === proxy) player.proxy = null
                        Log.w(TAG, "ripper session failed to open", error)
                        main.post { result.error("ripper", error.message, null) }
                    }
                }
            }

            "close" -> {
                // dispose: the player is gone, and its automatic mode with it.
                val dispose = call.argument<Boolean>("dispose") ?: false
                TvRipperThreads.post {
                    val player = if (dispose) players.remove(id) else players[id]
                    player?.proxy?.close()
                    player?.proxy = null
                }
                result.success(null)
            }

            "buffer" -> {
                val ahead = call.argument<Double>("ahead") ?: 0.0
                val playing = call.argument<Boolean>("playing") ?: false
                val cacheFull = call.argument<Boolean>("cacheFull")
                TvRipperThreads.post { players[id]?.proxy?.buffer(ahead, playing, cacheFull) }
                result.success(null)
            }

            "stall" -> {
                TvRipperThreads.post { players[id]?.proxy?.stall() }
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    fun nudgeForSeek() = TvRipperThreads.post {
        for (player in players.values) player.proxy?.nudgeForSeek()
    }

    fun abortStaleLoad(beforeNanos: Long, videoOnly: Boolean = false) = TvRipperThreads.post {
        for (player in players.values) player.proxy?.abortStaleLoad(beforeNanos, videoOnly)
    }
}
