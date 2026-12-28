package com.example.piliplus.tv.exo

import android.content.Context
import android.content.ContextWrapper
import android.graphics.SurfaceTexture
import android.media.MediaCodec
import android.media.MediaFormat
import android.os.Handler
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.common.ColorInfo
import androidx.media3.common.Format
import androidx.media3.common.MediaLibraryInfo
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.Clock
import androidx.media3.common.util.Log
import androidx.media3.common.util.ThrowingRunnable
import androidx.media3.decoder.DecoderInputBuffer
import androidx.media3.exoplayer.ExoPlaybackException
import androidx.media3.exoplayer.FormatHolder
import androidx.media3.exoplayer.Renderer
import androidx.media3.exoplayer.RendererConfiguration
import androidx.media3.exoplayer.analytics.PlayerId
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecRenderer
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.SampleStream
import androidx.media3.exoplayer.video.MediaCodecVideoRenderer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.lang.reflect.Proxy
import java.nio.ByteBuffer

/**
 * `M20.12`: what the app's own video renderer asks of a decoder, with Media3
 * 1.11.1's renderer under it and a decoder that gives back each frame it's
 * fed. It declares what `<physical-tv>`'s does: 60 at 4K, 120 at 1080p.
 */
class TvExoDecoderRateTest {
    private val uhd = format(3840, 2160)
    private val hd = format(1920, 1080)
    private val surface = object : Surface(null as SurfaceTexture?) {
        override fun isValid() = true
    }

    /** Every rate a decoder was told, and `new` where one was made. */
    private val told = ArrayList<Any>()

    /** The dev build's log. */
    private val lines = ArrayList<String>()

    private lateinit var engine: TvExoEngine
    private val renderer = renderer()
    private var atUs = 0L

    /** 50 fps. */
    private var frameUs = 20_000L

    @Test
    fun aSpeedPickAsksForNoMoreThanTheDecoderDeclares() {
        open(uhd)
        play()
        assertEquals(listOf<Any>("new", 50f), told())
        for (speed in listOf(1.25f, 1.5f, 2f, 3f)) speed(speed)
        assertEquals(listOf<Any>(60f), told())
        speed(1f)
        assertEquals(listOf<Any>(50f), told())
    }

    @Test
    fun aSmallerVideoGetsItsOwnRate() {
        open(hd)
        play()
        speed(2f)
        speed(3f)
        assertEquals(listOf<Any>("new", 50f, 100f, 120f), told())
    }

    /** 画质 and 重载视频 open again, and the decoder may stay. */
    @Test
    fun aKeptDecoderIsAskedForTheNewSizesRateOnlyOnceItIsThere() {
        open(uhd)
        play()
        speed(2f)
        told()
        // Still at 4K: 100 would end it.
        open(hd)
        assertEquals(emptyList<Any>(), told())
        play()
        assertEquals(listOf<Any>(100f), told())
        // Back up, it slows down before the first 4K frame goes in.
        open(uhd)
        assertEquals(listOf<Any>(60f), told())
        play()
        open(uhd)
        play()
        assertEquals(emptyList<Any>(), told())
    }

    /** Home and back. The next video can make a new one too. */
    @Test
    fun aNewDecoderIsToldTheRateAsItStarts() {
        open(uhd)
        play()
        speed(2f)
        told()
        leaveAndReturn()
        assertEquals(listOf<Any>("new", 60f), told())
        // With one frame out, as after a pause, Media3 has nothing measured.
        play(2)
        leaveAndReturn()
        assertEquals(listOf<Any>("new", 60f), told())
        play()
        assertEquals(emptyList<Any>(), told())
    }

    /** 重试 must not ask for what may have ended the decoder. */
    @Test
    fun aDecoderAfterAFailureIsToldNothingUntilTheNextSpeedPick() {
        open(hd)
        play()
        speed(2f)
        told()
        fail()
        open(hd)
        play()
        assertEquals(listOf<Any>("new"), told())
        speed(1.5f)
        assertEquals(listOf<Any>(75f), told())
    }

    /** The same where the decoder refuses the rate it's made with. */
    @Test
    fun aDecoderAfterOneThatDidNotStartIsToldNothing() {
        open(hd)
        play()
        speed(2f)
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, null)
        told()
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, surface)
        fail()
        assertEquals(emptyList<Any>(), told())
        open(hd)
        play()
        assertEquals(listOf<Any>("new"), told())
    }

    @Test
    fun aSpeedPickedInADecodersFirstFramesIsKept() {
        open(hd)
        play()
        leaveAndReturn()
        play(3)
        told()
        speed(2f)
        assertEquals(listOf<Any>(100f), told())
    }

    @Test
    fun aVideoOfAnotherFrameRateGetsItsOwnOnceMeasured() {
        open(hd)
        play()
        told()
        frameUs = 40_000
        open(hd)
        assertEquals(emptyList<Any>(), told())
        play()
        assertEquals(listOf<Any>(25f), told())
    }

    /**
     * 仍要尝试 on a 4K stream of 120 fps: `<physical-tv>` refuses the rate,
     * and that ends the try. No speed adds to it.
     */
    @Test
    fun aVideosOwnFrameRateIsAskedForPastTheCap() {
        frameUs = 8_000
        open(uhd)
        play()
        assertEquals(listOf<Any>("new", 125f), told())
        speed(2f)
        assertEquals(emptyList<Any>(), told())
    }

    /** Media3 goes by the last video's until it has measured the next one. */
    @Test
    fun theLastVideosFrameRateDoesNotPassTheNextOnesCap() {
        open(uhd)
        play()
        told()
        frameUs = 8_000
        open(hd)
        play()
        assertEquals(listOf<Any>(125f), told())
        frameUs = 20_000
        // Down before the first 4K frame goes in, and never up on the way.
        open(uhd)
        assertEquals(listOf<Any>(60f), told())
        play()
        assertEquals(listOf<Any>(50f), told())
    }

    /** As above, where the next video gets a new decoder. */
    @Test
    fun aSpeedPickedBeforeANewDecodersFirstFrameKeepsToTheCap() {
        frameUs = 8_000
        open(hd)
        play()
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, null)
        open(uhd)
        told()
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, surface)
        render()
        speed(2f)
        assertEquals(listOf<Any>("new", 60f), told())
    }

    /**
     * `M27.22`: a frame drawn while paused, of the video before or from before
     * a seek, says nothing of the next one. Taken for it, a surface that came
     * before the next one was drawn asked for a seek the decoder didn't need.
     */
    @Test
    fun aFrameDrawnWhilePausedCountsUntilTheNextOpenOrSeek() {
        val state = TvExoEngine::class.java.getDeclaredField("surfaceState").apply { isAccessible = true }
            .get(engine) as TvExoSurfaceState<*>
        for (open in listOf(true, false)) {
            open(hd)
            renderer.stop()
            renderer.resetPosition(atUs, true)
            play(2)
            assertEquals(true, state.drawnStill)
            if (open) {
                renderer.disable()
                enable(hd)
            } else {
                renderer.resetPosition(atUs, true)
            }
            assertEquals("open $open", false, state.drawnStill)
            play(2)
            assertEquals("open $open", true, state.drawnStill)
        }
    }

    /**
     * `M20.15`: a change of 画质 from HDR, or to it. Until the new video's
     * first frame is drawn the last one's is on screen, and 截图 goes by it.
     */
    @Test
    fun theScreenshotGoesByTheFrameDrawn() {
        val pq = hd.buildUpon()
            .setColorInfo(ColorInfo.Builder().setColorTransfer(C.COLOR_TRANSFER_ST2084).build()).build()
        open(pq)
        assertEquals(null, engine.shown().light)
        play()
        assertEquals(TvExoShot.Light.PQ, engine.shown().light)
        open(hd)
        assertEquals(TvExoShot.Light.PQ, engine.shown().light)
        play()
        assertEquals(TvExoShot.Light.SDR, engine.shown().light)
    }

    /** What a device check greps for. */
    @Test
    fun theLogTellsTheRateWantedItsCapAndTheRateSent() {
        open(uhd)
        play()
        lines.clear()
        speed(2f)
        speed(3f)
        assertEquals(
            listOf(
                "m2012 rate wanted=100.0 cap=60.0 sent=60.0 speed=2.0 had=50.0 size=3840x2160",
                "m2012 rate wanted=150.0 cap=60.0 sent=no speed=3.0 had=60.0 size=3840x2160",
            ),
            lines,
        )
    }

    @After
    fun media3AsItWas() {
        MediaLibraryInfo.setEnableWorkarounds(true)
        Log.setLogger(Log.Logger.DEFAULT)
    }

    private fun told(): List<Any> = told.toList().also { told.clear() }

    /** Opens [format], over what plays: the renderer reads as far as the format. */
    private fun open(format: Format) {
        if (renderer.state == Renderer.STATE_STARTED) renderer.stop()
        if (renderer.state == Renderer.STATE_ENABLED) renderer.disable()
        enable(format)
        renderer.start()
        render()
    }

    private fun enable(format: Format) = renderer.enable(
        RendererConfiguration.DEFAULT, arrayOf(format), Stream(format), atUs,
        false, true, atUs, 0, MediaSource.MediaPeriodId(Any()),
    )

    /** Half a second or less. */
    private fun play(frames: Int = 30) = repeat(frames) {
        atUs += frameUs
        render()
    }

    /** Home and back on the TV, where the decoder goes with the surface. */
    private fun leaveAndReturn() {
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, null)
        renderer.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, surface)
        render()
    }

    /** The decoder fails, or the next one doesn't start, and the player stops. */
    private fun fail() {
        failing = true
        assertThrows(ExoPlaybackException::class.java) { render() }
        failing = false
        renderer.stop()
        renderer.disable()
        renderer.reset()
    }

    private var failing = false

    private fun failIfDue() {
        if (!failing) return
        // Media3 knows a decoder's error by where it was thrown.
        throw IllegalStateException().apply {
            stackTrace = arrayOf(StackTraceElement("android.media.MediaCodec", "native", null, -2))
        }
    }

    private fun speed(speed: Float) {
        renderer.setPlaybackSpeed(speed, speed)
        noteRate()
    }

    private fun render() {
        renderer.render(atUs, 0)
        noteRate()
    }

    /** Android's own classes do nothing here, so the rate is read from Media3. */
    private fun noteRate() {
        val rate = rateField.getFloat(renderer)
        if (rate > 0 && rate != last) told.add(rate)
        last = rate
    }

    private var last = -1f

    private fun format(width: Int, height: Int) =
        Format.Builder().setSampleMimeType(MimeTypes.VIDEO_H264).setWidth(width).setHeight(height).build()

    /** A video from [atUs] on, that doesn't name its frame rate. */
    private inner class Stream(private val format: Format) : SampleStream {
        private var nextUs = atUs
        private var named = false

        override fun isReady() = true
        override fun maybeThrowError() {}
        override fun skipData(positionUs: Long) = 0
        override fun readData(holder: FormatHolder, buffer: DecoderInputBuffer, readFlags: Int): Int {
            if (!named || readFlags and SampleStream.FLAG_REQUIRE_FORMAT != 0) {
                named = true
                holder.format = format
                return C.RESULT_FORMAT_READ
            }
            // One frame at a time, as it's due, and none without a decoder.
            if (nextUs > atUs || readFlags and SampleStream.FLAG_OMIT_SAMPLE_DATA != 0) return C.RESULT_NOTHING_READ
            buffer.setFlags(C.BUFFER_FLAG_KEY_FRAME)
            buffer.timeUs = nextUs
            buffer.ensureSpaceForWrite(1)
            buffer.data!!.put(0)
            nextUs += frameUs
            return C.RESULT_BUFFER_READ
        }
    }

    /** A decoder that gives back each frame it's fed. */
    private fun decoder(): MediaCodecAdapter {
        failIfDue()
        told.add("new")
        last = -1f
        val fed = ArrayDeque<Long>()
        var formatDue = true
        val input = ByteBuffer.allocate(16)
        return proxy { method, args ->
            if (method != "release") failIfDue()
            when (method) {
                "useBuffer" -> (args[0] as ThrowingRunnable<*>).run()
                "dequeueInputBufferIndex" -> 0
                "getInputBuffer", "getOutputBuffer" -> input.also { it.clear() }
                "queueInputBuffer" -> fed.addLast(args[3] as Long).let { }
                "dequeueOutputBufferIndex" -> when {
                    fed.isEmpty() -> MediaCodec.INFO_TRY_AGAIN_LATER
                    formatDue -> MediaCodec.INFO_OUTPUT_FORMAT_CHANGED.also { formatDue = false }
                    else -> 0.also {
                        (args[0] as MediaCodec.BufferInfo).presentationTimeUs = fed.removeFirst()
                        (args[0] as MediaCodec.BufferInfo).size = 1
                    }
                }
                "getOutputFormat" -> MediaFormat()
                "flush" -> fed.clear()
                "registerOnBufferAvailableListener", "needsReconfiguration" -> false
                else -> null
            }
        }
    }

    private inline fun <reified T> proxy(crossinline answer: (String, Array<Any?>) -> Any?): T =
        Proxy.newProxyInstance(javaClass.classLoader, arrayOf(T::class.java)) { _, method, args ->
            answer(method.name, args ?: emptyArray())
        } as T

    private fun renderer(): MediaCodecVideoRenderer {
        // Neither works without Android: its fixes for some models read the
        // model's name, and its log words an exception with Android's.
        MediaLibraryInfo.setEnableWorkarounds(false)
        Log.setLogger(proxy { _, _ -> })
        val context = object : ContextWrapper(null) {
            override fun getPackageName() = "test"
            override fun getApplicationContext(): Context = this
        }
        val main = Handler()
        val probe = object : TvExoCodecProbe(context, main) {
            override fun rateCap(d: MediaCodecInfo?, format: Format) = if (format.width > 1920) 60f else 120f
        }
        val info = MediaCodecInfo.newInstance(
            "c2.test.decoder", MimeTypes.VIDEO_H264, MimeTypes.VIDEO_H264, null, true, false, true, false, false,
        )
        // It takes another size without starting again, as the TV's does.
        MediaCodecInfo::class.java.getField("adaptive").apply { isAccessible = true }.set(info, true)
        val builder = MediaCodecVideoRenderer.Builder(context)
            .setMediaCodecSelector { _, _, _ -> listOf(info) }
            .setCodecAdapterFactory { decoder() }
            // Its forecaster needs a `Range`, which does nothing here.
            .experimentalSetLateThresholdToDropDecoderInputUs(C.TIME_UNSET)
        engine = TvExoEngine(context, main, probe) { _, _ -> }
        TvExoEngine::class.java.getDeclaredField("notes").apply { isAccessible = true }
            .set(engine, TvExoNotes(on = true) { lines += it })
        val made = Class.forName(TvExoEngine::class.java.name + "\$PlaneVideoRenderer").declaredConstructors.single()
            .apply { isAccessible = true }
            .newInstance(engine, builder) as MediaCodecVideoRenderer
        made.init(0, PlayerId.UNSET, Clock.DEFAULT)
        made.handleMessage(Renderer.MSG_SET_VIDEO_OUTPUT, surface)
        return made
    }

    private companion object {
        val rateField = MediaCodecRenderer::class.java.getDeclaredField("codecOperatingRate").apply { isAccessible = true }
    }
}
