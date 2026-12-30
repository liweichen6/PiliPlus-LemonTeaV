package com.example.piliplus.tv.clip

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import com.example.piliplus.tv.clip.TvClipRules.Refused
import com.example.piliplus.tv.exo.TvExoCodecProbe
import com.example.piliplus.tv.clip.TvClipHdr.Light
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

/**
 * 动态截图 in MP4 on a phone or tablet (`M20.16`), for `lib/tv/tv_clip.dart`:
 * - `supports`: for each stream, what its clip would be, or `why` there's none.
 * - `start`: makes a clip and answers with its `file`, which Dart saves and
 *   deletes, or with `why`. `progress` comes back while it works.
 * - `cancel`: `start` answers at once, and the work ends soon after.
 *
 * One clip at a time, and all of it but the work itself on the main thread.
 */
class TvClipBridge private constructor(
    private val context: Context,
    private val channel: MethodChannel,
) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private val probe = TvExoCodecProbe(context, main)

    private class Running(
        private val main: Handler,
        private val result: MethodChannel.Result,
        val job: TvClipJob<*>,
    ) {
        private val watch = TvClipWatch(job::beat, job::waiting)
        private var answered = false
        var hung = false

        fun answer(a: Map<String, Any?>) {
            if (answered) {
                // Made just as 取消 was tapped.
                (a["file"] as? String)?.let { File(it).delete() }
                return
            }
            answered = true
            result.success(a)
        }

        fun tick() {
            if (running !== this) return
            when (watch.tick()) {
                TvClipWatch.Says.GO_ON -> Unit
                TvClipWatch.Says.STOP -> {
                    Log.w(TAG, "clip: the codecs have stood still for ${TvClipWatch.STILL_S} s")
                    job.stop(TvClipRules.STUCK)
                }
                TvClipWatch.Says.GIVE_UP -> {
                    if (!hung) Log.w(TAG, "clip: a codec doesn't answer")
                    hung = true
                    answer(mapOf("why" to TvClipRules.HUNG))
                }
            }
            main.postDelayed(::tick, TICK_MS)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "supports" -> {
                val streams = call.arguments as List<*>
                probe.offMain("clip supports", result) { supports(streams) }
            }
            "start" -> start(call, result)
            "cancel" -> {
                running?.run {
                    job.stop(TvClipRules.CANCELLED)
                    answer(mapOf("why" to TvClipRules.CANCELLED))
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun supports(streams: List<*>): List<Map<String, Any?>> {
        val known = HashMap<Any, List<TvClipRules.Codec>>()
        fun codecs(encoder: Boolean, mime: String, s: TvClipRules.Stream) =
            known.getOrPut(listOf(encoder, mime, s.width, s.height)) {
                TvClipCodecs.declared(encoder, mime, s.width, s.height)
            }
        return streams.map { item ->
            val m = item as Map<*, *>
            val s = TvClipRules.Stream(
                m["codecs"] as? String,
                (m["width"] as? Number)?.toInt() ?: 0,
                (m["height"] as? Number)?.toInt() ?: 0,
                (m["frameRate"] as? Number)?.toDouble() ?: 0.0,
                (m["bitRate"] as? Number)?.toInt() ?: 0,
                // Which of the two HDR kinds only the stream says, and both
                // take the same encoder.
                if (m["hdr"] == true) Light.PQ else Light.SDR,
            )
            try {
                val c = TvClipRules.choose(s, { codecs(false, it, s) }, { codecs(true, it, s) })
                mapOf(
                    "codec" to TvClipRules.name(c.mime),
                    "bytesPerSecond" to TvClipRules.bytes(c.bitRate, 1000),
                )
            } catch (e: Refused) {
                Log.i(TAG, "clip: no ${s.codecs} ${s.width}x${s.height}: $e")
                mapOf("why" to e.why) + e.facts
            }
        }
    }

    private fun start(call: MethodCall, result: MethodChannel.Result) {
        running?.let {
            result.success(mapOf("why" to if (it.hung) TvClipRules.HUNG else TvClipRules.BUSY))
            return
        }
        val ask = TvClipJob.Ask(
            call.argument<String>("codecs"),
            call.argument<Number>("frameRate")?.toDouble() ?: 0.0,
            call.argument<Number>("bitRate")?.toInt() ?: 0,
            call.argument<Number>("startMs")!!.toLong(),
            call.argument<Number>("endMs")!!.toLong(),
        )
        val motion = call.argument<Boolean>("motion") == true
        val requireHdr = call.argument<Boolean>("requireHdr") == true
        val files = files ?: TvClipFiles(File(context.cacheDir, "tv_clip")).also { files = it }
        val kit = TvClipKit(
            call.argument<String>("video")!!,
            call.argument<String>("audio"),
            call.argument<Map<String, String>>("headers").orEmpty(),
            files::next,
        )
        var shown = 0
        val job = TvClipJob(kit, ask) { done ->
            val percent = (done * 100).toInt()
            if (percent > shown) {
                shown = percent
                main.post { channel.invokeMethod("progress", done) }
            }
        }
        val run = Running(main, result, job)
        running = run
        // The screen can go off in the middle, and the phone would sleep.
        val awake = context.getSystemService(PowerManager::class.java)
            ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "PiliPlus:clip")
            ?.apply { acquire(AWAKE_MS) }
        thread(name = "TvClip") {
            val answer = make(job, ask, motion, requireHdr, files)
            main.post {
                if (awake?.isHeld == true) awake.release()
                running = null
                run.answer(answer)
            }
        }
        main.postDelayed(run::tick, TICK_MS)
    }

    private fun make(
        job: TvClipJob<*>,
        ask: TvClipJob.Ask,
        motion: Boolean,
        requireHdr: Boolean,
        files: TvClipFiles,
    ): Map<String, Any?> {
        val answer = try {
            val mp4Path = job.run()
            if (!motion) {
                mapOf("file" to mp4Path)
            } else {
                val mp4File = File(mp4Path)
                val outFile = files.next("jpg")
                try {
                    job.checkCancelled()
                    if (requireHdr && job.light == Light.SDR) throw Refused(TvClipRules.HDR_VIDEO)
                    val stats = TvClipMotion.fromMp4(context, mp4File, outFile, job.light) {
                        job.checkCancelled()
                        job.pulse()
                    }
                    Log.i(
                        TAG,
                        "clip motion: jpeg=${stats.jpegBytes / 1024}KB mp4=${stats.mp4Bytes / 1024}KB " +
                            "out=${stats.outBytes / 1024}KB in ${stats.ms}ms",
                    )
                    mapOf("file" to outFile.path)
                } catch (e: IOException) {
                    throw Refused(TvClipRules.NOT_WRITTEN, mapOf("detail" to e.toString()))
                } finally {
                    mp4File.delete()
                }
            }
        } catch (e: Refused) {
            mapOf("why" to e.why) + e.facts
        } catch (e: Throwable) {
            Log.e(TAG, "clip failed", e)
            mapOf("why" to TvClipRules.FAILED, "detail" to e.toString())
        }
        log(ask, job.facts, answer)
        return answer
    }

    /** A line each for the read, the decode, the encode and the whole time. */
    private fun log(ask: TvClipJob.Ask, f: Map<String, Any?>, answer: Map<String, Any?>) {
        Log.i(TAG, "clip: ${ask.startMs}..${ask.endMs} ms of ${ask.codecs} ${f["size"]}@${f["fps"]} ${f["light"]}")
        Log.i(TAG, "clip read: ${f["readBytes"]} bytes in ${f["readMs"]} ms, open after ${f["openMs"]} ms, video from ${f["beginsUs"]} us")
        Log.i(TAG, "clip decode: ${f["decoder"]} ${f["before"]} frames before the start in ${f["beforeMs"]} ms, drew ${f["drawn"]}")
        Log.i(
            TAG,
            "clip encode: ${f["encoder"]} ${f["mime"]} at ${f["bitRate"]} bit/s, ${f["frames"]} frames of " +
                "${f["videoBytes"]} bytes in ${f["clipMs"]} ms, ${f["packets"]} of sound from ${f["leadMs"]} ms before",
        )
        Log.i(TAG, "clip whole: ${f["ms"]} ms, codecs after ${f["codecsMs"]} ms, $answer")
    }

    companion object {
        private const val CHANNEL = "com.example.piliplus/tv_clip"

        // The player's, which the log tools read and `<phone-2>` lets through.
        private const val TAG = "TvExoPlayer"
        private const val TICK_MS = 1000L
        private const val AWAKE_MS = 30 * 60_000L

        /**
         * The clip that's being made, until its thread is done, given up or
         * not. One for the process: a new activity has a bridge of its own.
         */
        private var running: Running? = null

        /** One for the process too: a file of its own time can still be in use. */
        private var files: TvClipFiles? = null

        fun register(engine: FlutterEngine, context: Context) {
            val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            channel.setMethodCallHandler(TvClipBridge(context.applicationContext, channel))
        }
    }
}
