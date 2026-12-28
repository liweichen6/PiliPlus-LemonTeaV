package com.example.piliplus.tv.exo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.os.Build
import android.os.Handler
import android.util.Log
import android.view.PixelCopy
import android.view.Surface
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

/**
 * 截图 under ExoPlayer on a phone or tablet (`M20.15`). The decoder draws
 * straight into the layer, so the app never holds the picture: Android's
 * `PixelCopy` reads back the last frame the decoder gave the layer's surface.
 *
 * That frame is the video's own, before the screen places it: the whole
 * picture whatever the pinch zoom, the fit or the small player, with no
 * danmaku, subtitles or controls, which are Flutter's. [take] scales it to
 * [size], the video's size as shown, as mpv's screenshot is.
 *
 * It holds the order of things and what is refused; [Device] is Android's
 * side, which the JVM tests stand in for. All of it is the main thread's but
 * [Device.write].
 */
class TvExoShot<S : Any, P : Any>(private val device: Device<S, P>) {
    /**
     * What the player shows now: its [surface], the last frame's size and
     * pixel ratio, and [hdr], the kind of HDR in it ([hdrOf]).
     */
    data class Shown<S : Any>(
        val surface: S?,
        val width: Int,
        val height: Int,
        val pixelRatio: Float,
        val hdr: String?,
    )

    interface Device<S : Any, P : Any> {
        /** A picture to copy into. Throws `OutOfMemoryError`. */
        fun picture(width: Int, height: Int): P

        /**
         * Copies the last frame in [from]. [done] gets `PixelCopy`'s result
         * on the main thread, however late; until then [into] is in use.
         * Throws `IllegalArgumentException` for a surface that has gone.
         */
        fun copy(from: S, into: P, done: (Int) -> Unit)

        /** Writes [picture] as a PNG and names the file. Off the main thread. */
        fun write(picture: P): String

        fun free(picture: P)

        fun offMain(work: () -> Unit)

        fun onMain(work: () -> Unit)

        fun after(ms: Long, work: () -> Unit)
    }

    /** From a shot's start until its picture is freed, given up or not. */
    private var busy = false

    /**
     * Copies what's [shown] and gives [answer] once: `file`, a PNG in the
     * cache that Dart deletes, or `why` there's none. A copy that takes
     * [COPY_MS] is given up; its picture is freed when it does come, and until
     * then no other shot starts, so pictures of 33 MB (4K) or 133 MB (8K)
     * never pile up.
     */
    fun take(shown: Shown<S>, answer: (Map<String, String>) -> Unit) {
        val surface = shown.surface
        val size = size(shown.width, shown.height, shown.pixelRatio)
        if (busy) return answer(no(BUSY))
        if (surface == null || size == null) return answer(no(NO_PICTURE))
        shown.hdr?.let { return answer(no(it)) }
        val picture = try {
            device.picture(size.first, size.second)
        } catch (_: OutOfMemoryError) {
            return answer(no(MEMORY))
        }
        busy = true
        var copying = true
        var givenUp = false

        fun end(result: Map<String, String>) {
            busy = false
            if (!givenUp) answer(result)
        }

        try {
            device.copy(surface, picture) { result ->
                copying = false
                val why = copyError(result)
                if (why != null || givenUp) {
                    device.free(picture)
                    end(no(why ?: LATE))
                } else {
                    write(picture, ::end)
                }
            }
        } catch (e: IllegalArgumentException) {
            Log.w(TAG, "shot: $e")
            device.free(picture)
            return end(no(NO_PICTURE))
        }
        device.after(COPY_MS) {
            if (copying) {
                givenUp = true
                answer(no(LATE))
            }
        }
    }

    /** The PNG takes a second or so at 4K, on a thread of its own. */
    private fun write(picture: P, end: (Map<String, String>) -> Unit) {
        try {
            device.offMain {
                val result = try {
                    mapOf("file" to device.write(picture))
                } catch (e: Throwable) {
                    // The storage is full, or the memory.
                    Log.w(TAG, "shot: $e")
                    no(if (e is OutOfMemoryError) MEMORY else NOT_WRITTEN)
                } finally {
                    device.free(picture)
                }
                device.onMain { end(result) }
            }
        } catch (e: OutOfMemoryError) {
            // No thread to be had.
            device.free(picture)
            end(no(MEMORY))
        }
    }

    companion object {
        private const val TAG = "TvExoPlayer"

        // Why there's no picture; `lib/tv/tv_exo_shot.dart` has the words.
        const val NO_PICTURE = "noPicture"
        const val HDR = "hdr"
        const val DOLBY_VISION = "dolbyVision"
        const val BUSY = "busy"
        const val LATE = "late"
        const val MEMORY = "memory"
        const val NOT_WRITTEN = "notWritten"
        const val FAILED = "failed"

        /** Android itself waits half a second for a frame still being drawn. */
        const val COPY_MS = 3000L

        private fun no(why: String) = mapOf("why" to why)

        /**
         * The video's size as shown, from the last frame's own and its pixel
         * ratio, by the longer side as mpv's screenshot does it: pixels that
         * aren't square stretch one side, and never lose any of the other.
         * Null before a first frame. Media3 has a rotation in both already.
         */
        fun size(width: Int, height: Int, pixelRatio: Float): Pair<Int, Int>? = when {
            width <= 0 || height <= 0 -> null
            pixelRatio > 1f -> Pair((width * pixelRatio).toInt(), height)
            pixelRatio > 0f && pixelRatio < 1f -> Pair(width, (height / pixelRatio).toInt())
            else -> Pair(width, height)
        }

        /**
         * The kind of HDR in a stream, by its type or by any of its
         * [transfers] (the stream's own and its decoder's word), or null for
         * SDR. Its picture isn't copied: as SDR it came out 45 to 68% too
         * dark on an Android 16 phone (measured 2026-12-25).
         */
        fun hdrOf(dolbyVision: Boolean, vararg transfers: Int?): String? = when {
            dolbyVision -> DOLBY_VISION
            transfers.any { it == TRANSFER_PQ || it == TRANSFER_HLG } -> HDR
            else -> null
        }

        /** What `PixelCopy`'s [result] means here; null for a picture. */
        fun copyError(result: Int): String? = when (result) {
            PixelCopy.SUCCESS -> null
            // No frame since the surface or the decoder began, or the surface went.
            PixelCopy.ERROR_SOURCE_NO_DATA, PixelCopy.ERROR_SOURCE_INVALID -> NO_PICTURE
            PixelCopy.ERROR_TIMEOUT -> LATE
            else -> FAILED
        }

        // `MediaFormat.COLOR_TRANSFER_ST2084` and `_HLG`, Media3's too.
        const val TRANSFER_PQ = 6
        const val TRANSFER_HLG = 7
    }

    /** Android's side of [TvExoShot]. */
    class Phone(context: Context, private val main: Handler) : Device<Surface, Bitmap> {
        private val folder = File(context.cacheDir, "exo_shot")

        /**
         * `PixelCopy` converts the video's BT.709 colors into the bitmap's
         * color space. Into sRGB that lightens the dark tones, while the
         * screen and mpv show the video's numbers as they are: a BT.709
         * bitmap keeps them, and [write] marks it sRGB for an ordinary PNG.
         */
        override fun picture(width: Int, height: Int): Bitmap =
            if (KEEPS_NUMBERS) {
                Bitmap.createBitmap(
                    width, height, Bitmap.Config.ARGB_8888, true,
                    ColorSpace.get(ColorSpace.Named.BT709),
                )
            } else {
                Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            }

        // On the main thread, where the surface can't go meanwhile. Android
        // copies on its render thread, but on this one before 14.
        override fun copy(from: Surface, into: Bitmap, done: (Int) -> Unit) {
            val since = System.nanoTime()
            PixelCopy.request(from, into, { result ->
                Log.i(TAG, "shot ${into.width}x${into.height} copy=$result in ${ms(since)}ms")
                done(result)
            }, main)
        }

        /**
         * Through a file, and only its name to Dart: over the channel a PNG's
         * bytes are copied twice in the Java heap, which an 8K one could fill.
         */
        override fun write(picture: Bitmap): String {
            val since = System.nanoTime()
            folder.mkdirs()
            // Left by a page or an app that ended before it read its own.
            val old = System.currentTimeMillis() - KEEP_MS
            folder.listFiles()?.forEach { if (it.lastModified() < old) it.delete() }
            // A video has no see-through pixels: a smaller PNG, sooner.
            picture.setHasAlpha(false)
            // The label only; the numbers stay ([picture]).
            if (KEEPS_NUMBERS) picture.setColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            val file = File.createTempFile("shot", ".png", folder)
            try {
                val written = file.outputStream().buffered().use {
                    picture.compress(Bitmap.CompressFormat.PNG, 100, it)
                }
                if (!written) throw IOException("no PNG")
            } catch (e: Throwable) {
                file.delete()
                throw e
            }
            Log.i(TAG, "shot png=${file.length() / 1024}KB in ${ms(since)}ms")
            return file.path
        }

        override fun free(picture: Bitmap) = picture.recycle()

        override fun offMain(work: () -> Unit) {
            thread(name = "TvExoShot") { work() }
        }

        override fun onMain(work: () -> Unit) {
            main.post(work)
        }

        override fun after(ms: Long, work: () -> Unit) {
            main.postDelayed(work, ms)
        }

        private fun ms(since: Long) = (System.nanoTime() - since) / 1_000_000

        private companion object {
            const val KEEP_MS = 60_000L

            /** `setColorSpace` came with Android 10; before it, sRGB as it was. */
            val KEEPS_NUMBERS = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        }
    }
}
