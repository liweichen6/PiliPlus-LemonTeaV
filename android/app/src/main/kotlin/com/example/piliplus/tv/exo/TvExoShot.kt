package com.example.piliplus.tv.exo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlendMode
import android.graphics.Canvas
import android.graphics.ColorSpace
import android.graphics.Gainmap
import android.graphics.Paint
import android.os.Build
import android.os.Handler
import android.util.Log
import android.view.PixelCopy
import android.view.Surface
import androidx.annotation.RequiresApi
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.nio.IntBuffer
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
 * A normal video's picture is a PNG, and HDR / 杜比视界's an Ultra HDR JPEG
 * (`M20.20`, `M20.22`): Android would make it far too dark an SDR picture, so
 * the copy keeps the frame's own numbers and [TvExoShotHdr] makes the picture.
 *
 * It holds the order of things and what is refused; [Device] is Android's
 * side, which the JVM tests stand in for. All of it is the main thread's but
 * [Device.write].
 */
class TvExoShot<S : Any, P : Any>(private val device: Device<S, P>) {
    /**
     * What the player shows now: its [surface], the last frame's size and
     * pixel ratio, and its [light] ([shownLight]).
     */
    data class Shown<S : Any>(
        val surface: S?,
        val width: Int,
        val height: Int,
        val pixelRatio: Float,
        val light: Light?,
    )

    /** How a frame's numbers stand for light. */
    enum class Light {
        SDR, PQ, HLG, DOLBY_VISION_PQ, DOLBY_VISION_HLG;

        val isHlg: Boolean get() = this == HLG || this == DOLBY_VISION_HLG
    }

    interface Device<S : Any, P : Any> {
        /** Android's version. */
        val sdk: Int

        /** A picture to copy into. Throws `OutOfMemoryError`. */
        fun picture(width: Int, height: Int, light: Light): P

        /**
         * Copies the last frame in [from]. [done] gets `PixelCopy`'s result
         * on the main thread, however late; until then [into] is in use.
         * Throws `IllegalArgumentException` for a surface that has gone.
         */
        fun copy(from: S, into: P, done: (Int) -> Unit)

        /** Writes [picture] to a file and names it. Off the main thread. */
        fun write(picture: P, light: Light): String

        fun free(picture: P)

        fun offMain(work: () -> Unit)

        fun onMain(work: () -> Unit)

        fun after(ms: Long, work: () -> Unit)
    }

    /** From a shot's start until its picture is freed, given up or not. */
    private var busy = false

    /**
     * Copies what's [shown] and gives [answer] once: `file`, a picture in the
     * cache that Dart deletes, or `why` there's none. A copy that takes
     * [COPY_MS] is given up; its picture is freed when it does come, and until
     * then no other shot starts, so pictures of 33 MB (4K) or 133 MB (8K)
     * never pile up.
     */
    fun take(shown: Shown<S>, answer: (Map<String, String>) -> Unit) {
        val surface = shown.surface
        val size = size(shown.width, shown.height, shown.pixelRatio)
        if (busy) return answer(no(BUSY))
        val light = shown.light
        if (surface == null || size == null || light == null) return answer(no(NO_PICTURE))
        refusal(light, device.sdk)?.let { return answer(no(it)) }
        val picture = try {
            device.picture(size.first, size.second, light)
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
                    write(picture, light, ::end)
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

    /** The file takes a second or so at 4K, on a thread of its own. */
    private fun write(picture: P, light: Light, end: (Map<String, String>) -> Unit) {
        try {
            device.offMain {
                val result = try {
                    mapOf("file" to device.write(picture, light))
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
         * A stream's light, by the first of its [transfers] that is PQ or HLG:
         * its decoder's word, which Android goes by too, then the stream's own.
         * 杜比视界 Profile 5/8.1 output PQ (or omit transfer for Profile 5);
         * Profile 8.4 outputs HLG.
         */
        fun lightOf(dolbyVision: Boolean, vararg transfers: Int?): Light =
            when (transfers.firstOrNull { it == TRANSFER_PQ || it == TRANSFER_HLG }) {
                TRANSFER_HLG -> if (dolbyVision) Light.DOLBY_VISION_HLG else Light.HLG
                TRANSFER_PQ -> if (dolbyVision) Light.DOLBY_VISION_PQ else Light.PQ
                else -> if (dolbyVision) Light.DOLBY_VISION_PQ else Light.SDR
            }

        /**
         * The light of the frame on the layer, while a change of 画质 has two
         * streams under way: the one [read], and the one last [drawn]. Null
         * when an HDR or 杜比视界 frame is due over an SDR one, or over none:
         * a copy made for the one could get the other.
         */
        fun shownLight(read: Light?, drawn: Light?): Light? = when {
            drawn != null && drawn != Light.SDR -> drawn
            read != null && read != Light.SDR -> null
            else -> drawn ?: read
        }

        /**
         * Why a frame of [light] can't be a picture on Android's [sdk], or
         * null. HDR and 杜比视界 need a 10-bit PQ or HLG bitmap and `Gainmap`,
         * which Android added in 14 (`M20.20`, `M20.22`).
         */
        fun refusal(light: Light, sdk: Int): String? = when (light) {
            Light.SDR -> null
            Light.PQ, Light.HLG -> HDR.takeIf { sdk < TvExoShotHdr.SDK }
            Light.DOLBY_VISION_PQ, Light.DOLBY_VISION_HLG ->
                DOLBY_VISION.takeIf { sdk < TvExoShotHdr.SDK }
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

        override val sdk = Build.VERSION.SDK_INT

        /**
         * `PixelCopy` converts the video's BT.709 colors into the bitmap's
         * color space. Into sRGB that lightens the dark tones, while the
         * screen and mpv show the video's numbers as they are: a BT.709
         * bitmap keeps them, and [write] marks it sRGB for an ordinary PNG.
         *
         * PQ's and HLG's numbers stay in the same way, in a bitmap of their
         * own: 10 bits a color in the same 4 bytes a pixel.
         */
        override fun picture(width: Int, height: Int, light: Light): Bitmap = when {
            sdk >= TvExoShotHdr.SDK && light != Light.SDR -> numbers(width, height, light.isHlg)
            KEEPS_NUMBERS -> Bitmap.createBitmap(
                width, height, Bitmap.Config.ARGB_8888, true,
                ColorSpace.get(ColorSpace.Named.BT709),
            )
            else -> Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        }

        /** A bitmap for PQ's or HLG's own numbers. */
        @RequiresApi(TvExoShotHdr.SDK)
        private fun numbers(width: Int, height: Int, hlg: Boolean) = Bitmap.createBitmap(
            width, height, Bitmap.Config.RGBA_1010102, false,
            ColorSpace.get(if (hlg) ColorSpace.Named.BT2020_HLG else ColorSpace.Named.BT2020_PQ),
        )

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
         * The name's end tells Dart which kind it is.
         */
        override fun write(picture: Bitmap, light: Light): String {
            val since = System.nanoTime()
            folder.mkdirs()
            // Left by a page or an app that ended before it read its own.
            val old = System.currentTimeMillis() - KEEP_MS
            folder.listFiles()?.forEach { if (it.lastModified() < old) it.delete() }
            val hdr = sdk >= TvExoShotHdr.SDK && light != Light.SDR
            val file = File.createTempFile("shot", if (hdr) ".jpg" else ".png", folder)
            try {
                val written = file.outputStream().buffered().use {
                    if (hdr) jpeg(picture, light, it) else png(picture, it)
                }
                if (!written) throw IOException("no picture")
            } catch (e: Throwable) {
                file.delete()
                throw e
            }
            Log.i(TAG, "shot ${file.extension}=${file.length() / 1024}KB in ${ms(since)}ms")
            return file.path
        }

        private fun png(picture: Bitmap, to: OutputStream): Boolean {
            // A video has no see-through pixels: a smaller PNG, sooner.
            picture.setHasAlpha(false)
            // The label only; the numbers stay ([picture]).
            if (KEEPS_NUMBERS) picture.setColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            return picture.compress(Bitmap.CompressFormat.PNG, 100, to)
        }

        /**
         * An Ultra HDR JPEG: [TvExoShotHdr]'s SDR picture, which any app
         * shows, with its gain as the gain map, by which Android 14 and later
         * show the light again. Two more bitmaps of the [frame]'s size, 33 MB
         * each at 4K, and the frame goes before the JPEG is made.
         *
         * The gain has a point for each pixel: with one for four, a small
         * highlight lost up to half its light. Over 4K it is one for four,
         * for the memory.
         */
        @RequiresApi(TvExoShotHdr.SDK)
        private fun jpeg(frame: Bitmap, light: Light, to: OutputStream): Boolean {
            val since = System.nanoTime()
            val bitmaps = ArrayList<Bitmap>()
            try {
                val hlg = light.isHlg
                val strip = numbers(frame.width, TvExoShotHdr.STRIP, hlg).also(bitmaps::add)
                val sdr = Bitmap.createBitmap(frame.width, frame.height, Bitmap.Config.ARGB_8888, false)
                    .also(bitmaps::add)
                val part = if (frame.width * frame.height > PIXELS_4K) 2 else 1
                val hdr = TvExoShotHdr(part, hlg = hlg)
                val map = Bitmap.createBitmap(
                    hdr.parts(frame.width), hdr.parts(frame.height), Bitmap.Config.ARGB_8888, false,
                ).also(bitmaps::add)
                hdr.draw(frame.width, frame.height, object : TvExoShotHdr.Strips {
                    private val canvas = Canvas(strip)
                    private val paint = Paint(0).apply { blendMode = BlendMode.SRC }

                    // Android gives a bitmap's own numbers only whole: a strip
                    // of the same kind takes them over as they are.
                    override fun read(y: Int, rows: Int, pixels: IntArray) {
                        canvas.drawBitmap(frame, 0f, -y.toFloat(), paint)
                        strip.copyPixelsToBuffer(IntBuffer.wrap(pixels))
                    }

                    override fun write(y: Int, rows: Int, pixels: IntArray, gain: IntArray) {
                        sdr.setPixels(pixels, 0, sdr.width, 0, y, sdr.width, rows)
                        map.setPixels(gain, 0, map.width, 0, y / part, map.width, hdr.parts(rows))
                    }
                })
                frame.recycle()
                // `setPixels` takes sRGB's numbers: the label comes after them.
                sdr.setColorSpace(ColorSpace.get(ColorSpace.Named.DISPLAY_P3))
                val peak = hdr.peak
                // With nothing over SDR's white there's no more light to give.
                if (peak > 1) {
                    sdr.gainmap = Gainmap(map).apply {
                        setRatioMax(peak, peak, peak)
                        displayRatioForFullHdr = hdr.full
                    }
                }
                val kind = when (light) {
                    Light.PQ -> "PQ"
                    Light.HLG -> "HLG"
                    Light.DOLBY_VISION_PQ -> "DV-PQ"
                    Light.DOLBY_VISION_HLG -> "DV-HLG"
                    Light.SDR -> "SDR"
                }
                Log.i(
                    TAG,
                    "shot $kind peak=${(peak * 203).toInt()}nits full=${(hdr.full * 203).toInt()}nits " +
                        "mapped in ${ms(since)}ms",
                )
                return sdr.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, to)
            } finally {
                bitmaps.forEach(Bitmap::recycle)
            }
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
            const val JPEG_QUALITY = 97

            /** Bilibili's widest 4K has 4096 by 2160. */
            const val PIXELS_4K = 4096 * 2304

            /** `setColorSpace` came with Android 10; before it, sRGB as it was. */
            val KEEPS_NUMBERS = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        }
    }
}
