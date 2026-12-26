package com.example.piliplus.tv.exo

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.TvBridge
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.WeakHashMap

/**
 * The TV's player (docs/tv/PLAN.md, M17.7): Media3 1.11.1 drawing into a
 * `SurfaceView` under Flutter's view, so the decoder writes to the video plane
 * (`hwRender:1, gdec:0`). It plays every video and every live room on TV
 * (M17.6, decision 5), and on phones and tablets by default (M20), driven
 * over a method channel by `lib/tv/`.
 *
 * Split by concern in `M21.3` (`S5`): this file keeps the channel and each
 * open's generation; [TvExoEngine] has the Media3 player, its renderers and
 * its data sources; [TvExoSurfaceHost] the layer under Flutter's view;
 * [TvExoShot] a phone's 截图; and [TvExoCodecProbe] what the decoders, the
 * display and the audio output take.
 *
 * Events to Dart carry the generation of the open they belong to.
 */
@OptIn(UnstableApi::class)
class TvExoPlayer private constructor(
    activity: Activity,
    private val channel: MethodChannel,
) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private val probe = TvExoCodecProbe(activity.applicationContext, main)
    private val engine = TvExoEngine(activity.applicationContext, main, probe, ::send)
    private val host = TvExoSurfaceHost(activity, main, engine)
    private val shot = TvExoShot(TvExoShot.Phone(activity.applicationContext, main))

    /** The open that events belong to, as Dart numbered it. */
    private var gen = 0

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "create" -> {
                    engine.create(keepDecoder = call.argument<Boolean>("keepDecoder") ?: false)
                    result.success(null)
                }
                "open" -> {
                    open(call)
                    result.success(null)
                }
                "play" -> {
                    engine.play()
                    result.success(null)
                }
                "pause" -> {
                    engine.pause()
                    result.success(null)
                }
                "playsOnReturn" -> {
                    engine.playsOnReturn()
                    result.success(null)
                }
                "seek" -> {
                    engine.seek(call.argument<Number>("ms")!!.toLong())
                    result.success(null)
                }
                "setRate" -> {
                    engine.setRate(call.argument<Number>("rate")!!.toFloat())
                    result.success(null)
                }
                "setVolume" -> {
                    engine.setVolume(call.argument<Number>("volume")!!.toFloat())
                    result.success(null)
                }
                "setNormalization" -> {
                    setNormalization(call)
                    result.success(null)
                }
                "setVideoEnabled" -> {
                    engine.setVideoEnabled(call.arguments as Boolean)
                    result.success(null)
                }
                "stop" -> {
                    engine.stop()
                    result.success(null)
                }
                "dispose" -> {
                    release()
                    result.success(null)
                }
                "screenshot" -> shot.take(engine.shown(), result::success)
                "shownMs" -> result.success(engine.shownMs())
                "stats" -> result.success(engine.stats())
                "heapLimit" -> result.success(Runtime.getRuntime().maxMemory())
                "normalHeap" -> result.success(normalHeap(host.activity))
                "socMaker" -> result.success(TvExoCodecProbe.socMaker())
                "decoders" -> probe.offMain(call.method, result) { probe.decoders() }
                "supports" -> {
                    val streams = call.arguments as List<*>
                    probe.offMain(call.method, result) { probe.supports(streams) }
                }
                "audioSupport" -> {
                    val codecs = call.arguments as List<*>
                    probe.offMain(call.method, result) { probe.audioSupport(codecs) }
                }
                "capabilities" -> {
                    // The display is read here; the decoders on the codec thread.
                    val display = probe.displayCapabilities(host.activity)
                    probe.offMain(call.method, result) { probe.capabilities() + display }
                }
                "displayHdr" -> result.success(probe.displayHdrTypes(host.activity))
                "layerRect" -> {
                    host.layerRect(call.arguments as? Map<*, *>)
                    result.success(null)
                }
                "setTransparent" -> result.success(host.setTransparent(call.arguments as Boolean))
                "testRequest" -> result.success(takeTestRequest())
                else -> result.notImplemented()
            }
        } catch (e: Throwable) {
            Log.e(TAG, "${call.method} failed", e)
            result.error("exo", e.toString(), null)
        }
    }

    /**
     * `video` and an optional `audio` for a video's two tracks, merged; a live
     * room's single URL as FLV (progressive) or HLS. The caps are Dart's
     * resolved buffer settings for this kind of media. The open's generation
     * takes over once its media is built, before the player takes it.
     */
    private fun open(call: MethodCall) {
        val video = call.argument<String>("video")!!
        val open = TvExoEngine.Open(
            video = video,
            audio = call.argument<String>("audio"),
            live = call.argument<Boolean>("live") ?: false,
            hls = call.argument<Boolean>("hls") ?: Uri.parse(video).path.orEmpty().endsWith(".m3u8"),
            maxPixels = call.argument<Number>("maxPixels")?.toInt() ?: 0,
            tryAnyway = call.argument<Boolean>("tryAnyway") ?: false,
            bufferBytes = call.argument<Number>("bufferBytes")!!.toLong(),
            bufferMs = call.argument<Number>("bufferMs")!!.toLong(),
            headers = call.argument<Map<String, String>>("headers") ?: emptyMap(),
            startMs = call.argument<Number>("startMs")?.toLong() ?: 0L,
            play = call.argument<Boolean>("play") ?: true,
            videoOff = call.argument<Boolean>("videoOff") ?: false,
            rate = call.argument<Number>("rate")?.toFloat() ?: 1f,
            gen = call.argument<Int>("gen")!!,
        )
        engine.open(open) { gen = open.gen }
    }

    /** `mode` is `off`, `loudness` (gainDb, ceilingDb) or `dynamic`. */
    private fun setNormalization(call: MethodCall) {
        fun num(key: String) = call.argument<Number>(key)!!.toDouble()
        Log.i(TAG, "normalization ${call.arguments}")
        when (call.argument<String>("mode")) {
            "loudness" -> engine.normalize(
                loudness = TvExoLoudnessProcessor.Settings(num("gainDb"), num("ceilingDb")),
            )
            "dynamic" -> engine.normalize(
                dynamic = TvExoDynamicNormalizer.Settings.of(
                    frameMs = num("frameMs"),
                    window = num("window"),
                    targetRms = num("targetRms"),
                    peak = num("peak"),
                    maxGain = num("maxGain"),
                ),
            )
            else -> engine.normalize()
        }
    }

    private fun release() = engine.release()

    /** A re-created activity on this engine ([TvExoSurfaceHost.attach]). */
    private fun attach(newActivity: Activity) = host.attach(newActivity)

    private fun send(type: String, args: Map<String, Any?>) {
        channel.invokeMethod(type, args + ("gen" to gen))
    }

    /** The dev build's test page, asked for with `--es tv_exo_test` at launch. */
    private fun takeTestRequest(): String? {
        val activity = host.activity
        if (!activity.packageName.endsWith(".dev")) return null
        val intent = activity.intent ?: return null
        return intent.getStringExtra(TEST_EXTRA).also { intent.removeExtra(TEST_EXTRA) }
    }

    companion object {
        // One tag for the whole bridge, which the log tools read.
        private const val TAG = "TvExoPlayer"
        private const val CHANNEL = "com.example.piliplus/tv_exo"
        private const val TEST_EXTRA = "tv_exo_test"

        /** One player per engine, so a re-created activity finds it (`F6`). */
        private val players = WeakHashMap<FlutterEngine, TvExoPlayer>()

        fun register(flutterEngine: FlutterEngine, activity: Activity) {
            players[flutterEngine]?.let {
                it.attach(activity)
                return
            }
            val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            val exo = TvExoPlayer(activity, channel)
            channel.setMethodCallHandler(exo)
            players[flutterEngine] = exo
            val heapLog = TvExoHeapLog(
                activity,
                exo.main,
                TvExoNotes(TvBridge.isDevPackage(activity.packageName)),
                exo.engine::bufferBytes,
            )
            heapLog.start()
            flutterEngine.addEngineLifecycleListener(
                object : FlutterEngine.EngineLifecycleListener {
                    // A hot restart: Dart starts over and makes a new player.
                    override fun onPreEngineRestart() = exo.release()

                    override fun onEngineWillDestroy() {
                        heapLog.stop()
                        exo.release()
                        players.remove(flutterEngine)
                    }
                },
            )
        }

        /**
         * The Java heap Android gives an app here that doesn't ask for more,
         * in bytes. The buffer's defaults follow it, not the larger one that
         * `android:largeHeap` gives this app (`M20.18`).
         */
        private fun normalHeap(context: Context): Long =
            context.getSystemService(ActivityManager::class.java).memoryClass.toLong() shl 20

        /**
         * Releases every player and its decoders, for 退出应用 and 重启应用,
         * which end the process: a process killed while holding hardware
         * decoders is the suspected trigger of the TV's media service hang
         * (M19.6).
         */
        fun releaseAll() {
            players.values.forEach { it.release() }
        }
    }
}
