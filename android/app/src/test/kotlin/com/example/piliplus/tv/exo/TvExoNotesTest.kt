package com.example.piliplus.tv.exo

import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.exoplayer.mediacodec.MediaCodecDecoderException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * The dev build's notes for `M20.10`, `M20.11`, `M20.12` and `M27.18`: silent
 * in a release build, and in words a log can be searched for.
 */
class TvExoNotesTest {
    private val lines = mutableListOf<String>()
    private val notes = TvExoNotes(on = true) { lines += it }

    @Test
    fun aReleaseBuildMakesNoTextAtAll() {
        val off = TvExoNotes(on = false) { lines += it }
        off.note(TvExoNotes.SEEKS) {
            fail("made the text")
            ""
        }
        assertTrue(lines.isEmpty())
        notes.note(TvExoNotes.SEEKS) { "seek by=dart" }
        assertEquals(listOf("m2010 seek by=dart"), lines)
    }

    @Test
    fun statesAndJumpsAreMedia3s() {
        assertEquals("none", TvExoNotes.stateName(null))
        assertEquals("idle", TvExoNotes.stateName(Player.STATE_IDLE))
        assertEquals("buffering", TvExoNotes.stateName(Player.STATE_BUFFERING))
        assertEquals("ready", TvExoNotes.stateName(Player.STATE_READY))
        assertEquals("ended", TvExoNotes.stateName(Player.STATE_ENDED))
        assertEquals("auto", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_AUTO_TRANSITION))
        assertEquals("seek", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_SEEK))
        assertEquals("seekAdjustment", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_SEEK_ADJUSTMENT))
        assertEquals("skip", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_SKIP))
        assertEquals("remove", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_REMOVE))
        assertEquals("internal", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_INTERNAL))
        assertEquals("silenceSkip", TvExoNotes.jumpName(Player.DISCONTINUITY_REASON_SILENCE_SKIP))
        assertEquals("99", TvExoNotes.jumpName(99))
    }

    @Test
    fun aRateMedia3DoesntHaveIsNone() {
        assertEquals("none", TvExoNotes.rate(-1f))
        assertEquals("59.94", TvExoNotes.rate(59.94006f))
        assertEquals("120.0", TvExoNotes.rate(120f))
    }

    @Test
    fun theChainKeepsEveryCauseAndHidesTheLinksQuery() {
        val codec = IllegalStateException("codec died at http://127.0.0.1:1/v.m4s?sign=secret now")
        val decoder = MediaCodecDecoderException(codec, null)
        val chain = TvExoNotes.chain(RuntimeException("Playback error", decoder))
        assertTrue(chain, chain.startsWith("RuntimeException: Playback error <- MediaCodecDecoderException[decoder=null code=0x"))
        assertTrue(chain, chain.endsWith(" <- IllegalStateException: codec died at http://127.0.0.1:1/v.m4s?… now"))
        assertFalse(chain, chain.contains("secret"))
    }

    @Test
    fun aChainThatNamesItselfEnds() {
        val a = RuntimeException("a")
        val b = RuntimeException("b", a)
        a.initCause(b)
        assertEquals(8, TvExoNotes.chain(a).split(" <- ").size)
    }

    @Test
    fun aProcessorTellsItsAudioAndTheGainItApplies() {
        val processor = TvExoLoudnessProcessor().also { it.notes = notes }
        assertEquals("loudness pcm=none active=false settings=off", processor.describe())
        processor.configure(AudioProcessor.AudioFormat(48000, 2, C.ENCODING_PCM_16BIT))
        processor.flush(AudioProcessor.StreamMetadata.DEFAULT)
        assertEquals(
            listOf("m2011 configured loudness pcm=16bit/48000Hz/2ch active=true settings=off"),
            lines,
        )
        // A new gain is noted once, with the first buffer it works on.
        lines.clear()
        processor.current = TvExoLoudnessProcessor.Settings(gainDb = 3.5, ceilingDb = -1.0)
        assertTrue(lines.isEmpty())
        repeat(3) {
            processor.queueInput(ByteBuffer.allocateDirect(4).order(ByteOrder.nativeOrder()))
            processor.output
        }
        assertEquals(
            listOf("m2011 applied loudness settings=Settings(gainDb=3.5, ceilingDb=-1.0)"),
            lines,
        )
    }

    @Test
    fun audioAProcessorDoesntTakeSaysSo() {
        val processor = TvExoDynamicNormalizer().also { it.notes = notes }
        processor.configure(AudioProcessor.AudioFormat(96000, 2, C.ENCODING_PCM_24BIT))
        assertFalse(processor.isActive)
        assertEquals(
            listOf("m2011 configured dynamic pcm=24bit/96000Hz/2ch active=false settings=off"),
            lines,
        )
    }
}
