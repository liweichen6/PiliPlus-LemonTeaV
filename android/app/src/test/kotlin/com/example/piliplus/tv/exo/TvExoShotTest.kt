package com.example.piliplus.tv.exo

import android.content.Context
import android.content.ContextWrapper
import android.graphics.SurfaceTexture
import android.os.Handler
import android.view.PixelCopy
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.common.ColorInfo
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.TrackSelectionParameters
import androidx.media3.common.VideoSize
import androidx.media3.exoplayer.ExoPlayer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.IOException
import java.lang.reflect.Proxy

/**
 * `M20.15`: 截图 in [TvExoShot], with this test as Android's side. It answers
 * the copy when and as each test says, and runs the other threads' work by
 * hand. Every shot gets one answer, and every picture is freed.
 */
class TvExoShotTest : TvExoShot.Device<String, String> {
    private val shot = TvExoShot(this)
    private val sdr = TvExoShot.Shown("layer", 1920, 1080, 1f, hdr = null)
    private val saved = mapOf("file" to "shot.png")

    /** What was asked of Android, and what the user got. */
    private val asked = ArrayList<String>()
    private val answers = ArrayList<Map<String, String>>()

    private var copied: ((Int) -> Unit)? = null
    private val offMain = ArrayDeque<() -> Unit>()
    private val onMain = ArrayDeque<() -> Unit>()
    private var timer: Pair<Long, () -> Unit>? = null
    private var memory = true
    private var gone = false
    private var threads = true
    private var writeFails: Throwable? = null

    override fun picture(width: Int, height: Int): String {
        if (!memory) throw OutOfMemoryError()
        return "${width}x$height".also { asked.add("picture $it") }
    }

    override fun copy(from: String, into: String, done: (Int) -> Unit) {
        if (gone) throw IllegalArgumentException("Surface isn't valid")
        asked.add("copy $from")
        copied = done
    }

    override fun write(picture: String): String {
        writeFails?.let { throw it }
        asked.add("write")
        return "shot.png"
    }

    override fun free(picture: String) = asked.add("free").let { }

    override fun offMain(work: () -> Unit) {
        if (!threads) throw OutOfMemoryError("pthread_create")
        offMain.add(work)
    }

    override fun onMain(work: () -> Unit) = onMain.add(work).let { }

    override fun after(ms: Long, work: () -> Unit) {
        timer = ms to work
    }

    private fun take(shown: TvExoShot.Shown<String> = sdr) = shot.take(shown) { answers.add(it) }

    private fun work() {
        offMain.removeFirst()()
        onMain.removeFirst()()
    }

    private fun why() = answers.map { it["why"] }

    /** Nothing is left behind: the next shot goes as the first. */
    private fun thenOneWorks() {
        answers.clear()
        asked.clear()
        memory = true
        gone = false
        threads = true
        writeFails = null
        take()
        copied!!(PixelCopy.SUCCESS)
        work()
        assertEquals(listOf(saved), answers)
        assertEquals(listOf("picture 1920x1080", "copy layer", "write", "free"), asked)
    }

    @Test
    fun aShotIsCopiedThenWrittenOffTheMainThreadThenAnswered() {
        thenOneWorks()
        // The copy came in time.
        timer!!.second()
        assertEquals(1, answers.size)
        thenOneWorks()
    }

    /** The last frame's own size, whatever the layer's: mpv's rule for its shape. */
    @Test
    fun thePictureIsTheVideosSizeAsShown() {
        assertEquals(1920 to 1080, TvExoShot.size(1920, 1080, 1f))
        assertEquals(3996 to 2160, TvExoShot.size(3996, 2160, 1f))
        assertEquals(1080 to 1920, TvExoShot.size(1080, 1920, 1f))
        assertEquals(1920 to 1080, TvExoShot.size(1440, 1080, 4f / 3))
        assertEquals(720 to 640, TvExoShot.size(720, 480, 3f / 4))
        assertEquals(1920 to 1080, TvExoShot.size(1920, 1080, 0f))
        assertNull(TvExoShot.size(0, 0, 1f))
        take(sdr.copy(width = 1440, pixelRatio = 4f / 3))
        assertEquals("picture 1920x1080", asked.first())
    }

    @Test
    fun withNoPictureNothingIsAsked() {
        take(sdr.copy(surface = null))
        take(sdr.copy(width = 0, height = 0))
        take(sdr.copy(hdr = TvExoShot.HDR))
        take(sdr.copy(hdr = TvExoShot.DOLBY_VISION))
        assertEquals(listOf("noPicture", "noPicture", "hdr", "dolbyVision"), why())
        assertEquals(emptyList<String>(), asked)
        thenOneWorks()
    }

    @Test
    fun theSurfaceCanGoJustBefore() {
        gone = true
        take()
        assertEquals(listOf("noPicture"), why())
        assertEquals(listOf("picture 1920x1080", "free"), asked)
        thenOneWorks()
    }

    @Test
    fun eachOfPixelCopysErrorsIsAnswered() {
        val said = mapOf(
            PixelCopy.ERROR_UNKNOWN to "failed",
            PixelCopy.ERROR_TIMEOUT to "late",
            PixelCopy.ERROR_SOURCE_NO_DATA to "noPicture",
            PixelCopy.ERROR_SOURCE_INVALID to "noPicture",
            PixelCopy.ERROR_DESTINATION_INVALID to "failed",
        )
        for ((error, why) in said) {
            answers.clear()
            asked.clear()
            take()
            copied!!(error)
            assertEquals(listOf(why), why())
            assertEquals("free", asked.last())
        }
        thenOneWorks()
    }

    @Test
    fun aLateCopyIsGivenUpOnceAndFreedWhenItComes() {
        for (late in listOf(PixelCopy.SUCCESS, PixelCopy.ERROR_UNKNOWN)) {
            answers.clear()
            asked.clear()
            take()
            val copy = copied!!
            assertEquals(TvExoShot.COPY_MS, timer!!.first)
            timer!!.second()
            assertEquals(listOf("late"), why())
            // Android still writes into the picture, and there's only one.
            take()
            assertEquals(listOf("late", "busy"), why())
            assertEquals(listOf("picture 1920x1080", "copy layer"), asked)
            copy(late)
            assertEquals("free", asked.last())
            assertEquals(2, answers.size)
            assertEquals(0, offMain.size)
        }
        thenOneWorks()
    }

    @Test
    fun twoAtOnceMakeOnePicture() {
        take()
        take()
        copied!!(PixelCopy.SUCCESS)
        take()
        // The PNG takes longer than a copy may.
        timer!!.second()
        assertEquals(listOf("busy", "busy"), why())
        work()
        assertEquals(saved, answers.last())
        assertEquals(1, asked.count { it.startsWith("picture") })
        thenOneWorks()
    }

    @Test
    fun noMemoryIsAnsweredWhereverItEnds() {
        memory = false
        take()
        memory = true
        threads = false
        take()
        copied!!(PixelCopy.SUCCESS)
        threads = true
        writeFails = OutOfMemoryError()
        take()
        copied!!(PixelCopy.SUCCESS)
        work()
        assertEquals(listOf("memory", "memory", "memory"), why())
        assertEquals(2, asked.count { it == "free" })
        thenOneWorks()
    }

    @Test
    fun aFullStorageIsAnswered() {
        writeFails = IOException("ENOSPC")
        take()
        copied!!(PixelCopy.SUCCESS)
        work()
        assertEquals(listOf("notWritten"), why())
        assertEquals("free", asked.last())
        thenOneWorks()
    }

    @Test
    fun hdrIsToldByTheStreamAndByItsDecoder() {
        assertEquals(C.COLOR_TRANSFER_ST2084, TvExoShot.TRANSFER_PQ)
        assertEquals(C.COLOR_TRANSFER_HLG, TvExoShot.TRANSFER_HLG)
        assertNull(TvExoShot.hdrOf(false, C.COLOR_TRANSFER_SDR, null))
        assertNull(TvExoShot.hdrOf(false, Format.NO_VALUE, null))
        assertEquals("hdr", TvExoShot.hdrOf(false, C.COLOR_TRANSFER_ST2084, null))
        assertEquals("hdr", TvExoShot.hdrOf(false, null, C.COLOR_TRANSFER_HLG))
        assertEquals("dolbyVision", TvExoShot.hdrOf(true, null, C.COLOR_TRANSFER_HLG))
    }

    // ---- What the engine hands it ----

    private var size = VideoSize(1440, 1080, 4f / 3)
    private var format: Format? = format(MimeTypes.VIDEO_H264, C.COLOR_TRANSFER_SDR)
    private var tracks = TrackSelectionParameters.DEFAULT
    private var valid = true
    private val surface = object : Surface(null as SurfaceTexture?) {
        override fun isValid() = valid
    }

    @Test
    fun theEngineHandsOverTheLayerAndTheVideosSize() {
        val engine = engine()
        assertEquals(TvExoShot.Shown(surface, 1440, 1080, 4f / 3, null), engine.shown())
        format = format(MimeTypes.VIDEO_H265, C.COLOR_TRANSFER_ST2084)
        assertEquals("hdr", engine.shown().hdr)
        format = format(MimeTypes.VIDEO_DOLBY_VISION, C.COLOR_TRANSFER_HLG)
        assertEquals("dolbyVision", engine.shown().hdr)
    }

    @Test
    fun theEngineHasNoSurfaceForSoundAloneNorOnceItWent() {
        val engine = engine()
        valid = false
        assertNull(engine.shown().surface)
        valid = true
        assertEquals(surface, engine.shown().surface)
        tracks = tracks.buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, true).build()
        assertNull(engine.shown().surface)
        tracks = TrackSelectionParameters.DEFAULT
        engine.lose(surface, others = false)
        assertNull(engine.shown().surface)
    }

    @Test
    fun theEngineWithNoPlayerHasNothing() {
        val engine = engine(player = false)
        assertEquals(TvExoShot.Shown<Surface>(null, 0, 0, 1f, null), engine.shown())
    }

    private fun format(mime: String, transfer: Int) = Format.Builder().setSampleMimeType(mime)
        .setColorInfo(ColorInfo.Builder().setColorTransfer(transfer).build()).build()

    private fun engine(player: Boolean = true): TvExoEngine {
        val context = object : ContextWrapper(null) {
            override fun getPackageName() = "test"
            override fun getApplicationContext(): Context = this
        }
        val main = Handler()
        val engine = TvExoEngine(context, main, TvExoCodecProbe(context, main)) { _, _ -> }
        engine.bind(surface)
        if (!player) return engine
        val exo = Proxy.newProxyInstance(javaClass.classLoader, arrayOf(ExoPlayer::class.java)) { _, method, _ ->
            when (method.name) {
                "getVideoSize" -> size
                "getVideoFormat" -> format
                "getTrackSelectionParameters" -> tracks
                "getPlaybackState" -> TvExoRules.STATE_READY
                "clearVideoSurface" -> null
                else -> error("the engine asked the player for ${method.name}")
            }
        }
        TvExoEngine::class.java.getDeclaredField("player").apply { isAccessible = true }.set(engine, exo)
        return engine
    }
}
