package com.example.piliplus.tv.exo

import android.content.Context
import android.content.ContextWrapper
import android.media.AudioDeviceInfo
import android.media.MediaCodec
import android.media.MediaFormat
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaLibraryInfo
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Timeline
import androidx.media3.common.util.Clock
import androidx.media3.common.util.Log
import androidx.media3.common.util.ThrowingRunnable
import androidx.media3.decoder.DecoderInputBuffer
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.FormatHolder
import androidx.media3.exoplayer.MediaClock
import androidx.media3.exoplayer.PlayerMessage
import androidx.media3.exoplayer.Renderer
import androidx.media3.exoplayer.RendererConfiguration
import androidx.media3.exoplayer.analytics.PlayerId
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import androidx.media3.exoplayer.audio.MediaCodecAudioRenderer
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.SampleStream
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.lang.reflect.Proxy
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * `M20.17`: 倍速 with a sound that goes out undecoded, on Media3 1.11.1's own
 * audio renderer and sink, over an output and a decoder made here. Each step
 * is 10 ms of playing. The output takes 杜比全景声 as it is, as
 * `<physical-tv>`'s does over eARC, and holds 0.4 s of sound, as the run of
 * 2026-12-24 showed there.
 */
class TvExoSpeedSinkTest {
    private val atmos = format(MimeTypes.AUDIO_E_AC3_JOC)
    private val aac = format(MimeTypes.AUDIO_AAC)

    /** As Bilibili's Hi-Res: 8192 frames a block, stereo at 24 bits, and no largest frame named. */
    private val flac = format(MimeTypes.AUDIO_FLAC).buildUpon().setInitializationData(
        listOf(
            "fLaC".toByteArray() + byteArrayOf(0x80.toByte(), 0, 0, 34, 0x20, 0, 0x20) +
                ByteArray(7) + byteArrayOf(0x0B, 0xB8.toByte(), 0x03, 0x70) + ByteArray(20),
        ),
    ).build()

    /** What the packet at a time holds. */
    private var packet: (Long) -> ByteArray = { PACKET }

    /** Whether something here decodes 杜比全景声, and whether that fails. */
    private var decodable = true
    private var failing = false

    /** How many decoders were made, failing ones too. */
    private var decoders = 0

    /** How many packets a decoder holds before it takes no more. */
    private var held = 4

    /** How much sound the decoder makes in a second, or no limit; it keeps 4 packets ready. */
    private var pace: Double? = null
    private var ready = 0.0

    /**
     * Whether an output plays nothing until it holds as much as it has to, as
     * an Android track: all it can, but for `M20.19`'s.
     */
    private var fills = false

    /** What the outputs that start early have to hold, in frames. */
    private val early = ArrayList<Int>()

    /** Time since the last sound, and how often an output that played ran out. */
    private var silentMs = 0
    private var dry = 0
    private var nowMs = 0L

    /** Every output opened, `joc` or `pcm`, and the one open now. */
    private val outputs = ArrayList<String>()
    private var output: Output? = null

    /** The dev build's log. */
    private val lines = ArrayList<String>()

    private lateinit var renderer: MediaCodecAudioRenderer
    private var speedSink: TvExoSpeedSink? = null
    private var onRefused: (Int, Float) -> Unit = { _, _ -> }

    /** Media3's own clock around [renderer], for [App]. */
    private var clock: PlayerClock? = null
    private lateinit var stream: Stream
    private var endUs = Long.MAX_VALUE
    private var positionUs = 0L

    // ---- What Media3 does on its own: the cause ----

    /**
     * The log of 2026-12-24, 04:09: after a video at 1.5x, 杜比全景声 plays at
     * 1x while the clock runs at 1.5x, and the next pick is undone and holds
     * the picture until the sound has caught up. Once this fails, a newer
     * Media3 may no longer need [TvExoSpeedChain].
     */
    @Test
    fun media3AloneRunsTheClockAwayFromTheSoundAndThenHoldsThePicture() {
        make(alone = true)
        open(aac)
        speed(1.5f)
        play(2_000)
        open(atmos)
        play(10_000)
        assertEquals(1f, speed())
        assertEquals(5.0, behind(), 0.2)
        speed(2f)
        val still = play(12_000)
        assertEquals(1f, speed())
        assertTrue("still for $still ms", still > 3_000)
    }

    // ---- Decoded for the speed ----

    @Test
    fun aSpeedPickHoldsAndTheSoundIsDecodedForIt() {
        make()
        open(atmos)
        play(3_000)
        assertEquals(listOf("joc"), outputs)
        for (picked in listOf(1.5f, 2f)) {
            speed(picked)
            val still = play(1_000)
            assertTrue("still for $still ms", still < 100)
            assertEquals(picked, speed())
            assertPlaysAt(picked)
        }
        assertEquals(listOf("joc", "pcm"), outputs)
    }

    @Test
    fun atOneTheSoundGoesOutUndecodedAgainAndTheClockStaysWithIt() {
        make()
        open(atmos)
        play(1_000)
        speed(2f)
        play(3_000)
        speed(1f)
        val still = play(1_500)
        assertTrue("still for $still ms", still < 100)
        assertEquals(listOf("joc", "pcm", "joc"), outputs)
        assertPlaysAt(1f)
        assertEquals(0.0, behind(), 0.05)
    }

    @Test
    fun aSpeedLeftOverIsTreatedAsAPick() {
        make()
        open(aac)
        speed(1.5f)
        play(1_000)
        open(atmos)
        play(1_000)
        assertEquals(listOf("pcm", "pcm"), outputs)
        assertEquals(1.5f, speed())
        assertPlaysAt(1.5f)
    }

    /** A seek between the pick and the switch, which Media3 then forgets. */
    @Test
    fun aSeekRightAfterThePickLosesNothing() {
        // The output takes a packet every 32 ms, so one of these finds it full.
        for (steps in 0..3) {
            make()
            open(atmos)
            play(1_000 + steps * 10)
            speed(1.5f)
            step()
            renderer.resetPosition(positionUs, true)
            play(1_000)
            assertEquals("pcm", outputs.last())
            assertPlaysAt(1.5f)
            speed(1f)
            step()
            renderer.resetPosition(positionUs, true)
            play(1_000)
            assertEquals("joc", outputs.last())
            assertPlaysAt(1f)
            assertEquals(0.0, behind(), 0.05)
        }
    }

    /**
     * A pick in a video's last moments, with some or all of it read, which
     * then plays again from the start.
     */
    @Test
    fun aPickJustBeforeTheEndStillLetsTheVideoEnd() {
        for (left in 0..60) for ((first, then) in listOf(1f to 1.5f, 1.5f to 1f)) {
            make()
            endUs = 4_000_000
            open(atmos)
            speed(first)
            play(((4_000 - left * 10) / first).toInt())
            speed(then)
            play(1_500)
            assertTrue("$left, $first", renderer.isEnded)
            positionUs = 0
            stream.nextUs = 0
            renderer.resetPosition(0, true)
            play(500)
            assertEquals(if (then == 1f) "joc" else "pcm", outputs.last())
            assertPlaysAt(then)
        }
    }

    /**
     * Two picks in a video's last moments, back to the speed it had, with the
     * decoder still handing out what it holds. Media3 never feeds a decoder
     * made after the end was read, so it must not be told to start over then.
     */
    @Test
    fun twoPicksJustBeforeTheEndStillLetTheVideoEnd() {
        for (packets in listOf(4, 16)) for (left in 0..140) for (gap in listOf(1, 2, 5, 10)) {
            for ((first, then) in listOf(1f to 2f, 2f to 1f)) {
                make()
                held = packets
                endUs = 4_000_000
                open(atmos)
                speed(first)
                play(((4_000 - left * 10) / first).toInt())
                speed(then)
                play(gap * 10)
                speed(first)
                play(1_500)
                assertTrue("$packets, $left, $gap, $first", renderer.isEnded)
            }
        }
    }

    /** Holding Select for 3x and letting go at once. */
    @Test
    fun quickPicksEndOnTheLastOne() {
        make()
        open(atmos)
        play(1_000)
        for (picked in listOf(3f, 1f, 3f, 1f)) {
            speed(picked)
            step()
        }
        play(2_000)
        assertEquals("joc", outputs.last())
        assertPlaysAt(1f)
        speed(3f)
        play(2_000)
        assertEquals("pcm", outputs.last())
        assertPlaysAt(3f)
        // While the decoder is still handing out what it has.
        for (picked in listOf(1f, 3f, 1f)) {
            speed(picked)
            step()
        }
        play(2_000)
        assertEquals("joc", outputs.last())
        assertPlaysAt(1f)
    }

    // ---- Refused ----

    @Test
    fun withNoDecoderThePickIsRefusedAtOnceAndNothingStops() {
        make()
        decodable = false
        open(atmos)
        play(3_000)
        speed(1.5f)
        assertEquals(1f, speed())
        val still = play(3_000)
        assertTrue("still for $still ms", still < 100)
        assertEquals(listOf("joc"), outputs)
        assertPlaysAt(1f)
        assertEquals(0.0, behind(), 0.05)
    }

    @Test
    fun withNoDecoderASpeedLeftOverIsRefusedAndTheClockGoesWithTheSound() {
        make()
        decodable = false
        open(aac)
        speed(1.5f)
        play(2_000)
        open(atmos)
        play(10_000)
        assertEquals(1f, speed())
        assertEquals(0.0, behind(), 0.05)
        speed(2f)
        val still = play(3_000)
        assertTrue("still for $still ms", still < 100)
        assertEquals(0.0, behind(), 0.05)
    }

    @Test
    fun aDecoderThatFailsGivesTheSoundBackAtOne() {
        make()
        open(atmos)
        play(1_000)
        failing = true
        speed(1.5f)
        play(2_000)
        assertEquals(1f, speed())
        assertEquals("joc", outputs.last())
        assertPlaysAt(1f)
        speed(2f)
        assertEquals(1f, speed())
        // The rest goes on as before.
        failing = false
        speed(1.5f)
        assertEquals(1f, speed())
        open(aac)
        speed(1.5f)
        play(1_000)
        assertPlaysAt(1.5f)
    }

    /**
     * A decoder that fails once it plays, with the output full, and one that
     * fails right after Select is let go: it still hands out what it has, but
     * 1x is asked for by then.
     */
    @Test
    fun aDecoderThatFailsLaterGivesTheSoundBackToo() {
        for (packets in listOf(4, 16)) for (decoded in listOf(10, 50, 400, 1_000)) for (then in listOf(1f, 3f)) {
            make()
            held = packets
            failing = false
            lines.clear()
            open(atmos)
            play(1_000)
            speed(3f)
            play(decoded)
            failing = true
            speed(then)
            play(2_000)
            assertEquals("joc", outputs.last())
            assertPlaysAt(1f)
            assertEquals(0.0, behind(), 0.05)
            val why = if (then == 1f) "the decoder failed at speed 1.0" else "speed 3.0 refused: the decoder failed"
            assertTrue("$lines", "m2017 $why, audio/eac3-joc" in lines)
            speed(3f)
            assertEquals(1f, speed())
        }
    }

    /** The same in a video's last moments, with some or all of it read. */
    @Test
    fun aDecoderThatFailsJustBeforeTheEndStillLetsTheVideoEnd() {
        var refused = 0
        for (packets in listOf(4, 16)) for (left in 0..140) for (then in listOf(1f, 1.5f)) {
            make()
            held = packets
            failing = false
            lines.clear()
            endUs = 4_000_000
            open(atmos)
            speed(1.5f)
            play(((4_000 - left * 10) / 1.5).toInt())
            failing = true
            speed(then)
            play(1_500)
            val case = "$packets, $left, $then"
            assertTrue(case, renderer.isEnded)
            // What Media3's clock reads of the sink: with all of the sound
            // read, no undecoded one comes to bring 1x.
            if ("m2017 speed 1.5 refused: the decoder failed, audio/eac3-joc" in lines) {
                refused++
                assertEquals(case, 1f, speed())
            }
        }
        assertTrue("$refused", refused > 0)
    }

    /**
     * `M27.22`: a decoder that fails once, as when Android takes it back,
     * costs the 倍速 for that open only: a pick in the next one is heard, and
     * holds from there on.
     */
    @Test
    fun aDecoderThatFailedInOneOpenIsTriedAgainInTheNext() {
        make()
        val app = App()
        app.open(atmos, 1, 1f)
        app.play(1_000)
        failing = true
        app.pick(1.5f)
        app.play(1_000)
        assertEquals(listOf("1.5 to 1.0 in open 1"), app.told)
        failing = false
        app.told.clear()
        app.open(atmos, 2, 1f)
        app.play(1_000)
        app.pick(1.5f)
        app.play(1_000)
        assertPlaysAt(1.5f)
        // The next ones are asked for the speed Dart kept.
        for (open in 3..5) {
            app.open(atmos, open, 1.5f)
            app.play(1_000)
            assertPlaysAt(1.5f)
        }
        assertEquals(emptyList<String>(), app.told)
    }

    /**
     * One that never works is tried once in an open, and only for a speed:
     * the refusal puts Dart's back to 1x, so the next open asks for none.
     */
    @Test
    fun aDecoderThatAlwaysFailsIsTriedOnceInAnOpen() {
        make()
        failing = true
        val app = App()
        for (open in 1..3) {
            app.open(atmos, open, 1f)
            app.play(1_000)
            assertEquals(open - 1, decoders)
            for (picked in listOf(1.5f, 2f, 3f)) {
                app.pick(picked)
                app.play(1_000)
                assertEquals("open $open, $picked", open, decoders)
                assertEquals("$picked to 1.0 in open $open", app.told.last())
                assertEquals(1f, app.speed)
                assertPlaysAt(1f)
            }
            assertEquals("joc", outputs.last())
        }
        assertEquals(9, app.told.size)
    }

    // ---- What Dart hears of it (`M27.21`) ----

    /**
     * The same with nothing left to play when the decoder fails: at 3x it is
     * too slow, as `<physical-tv>`'s, or it gave nothing for 0.6 s. Media3's
     * clock doesn't read the sink then. With sound left it does, and the sink
     * has already said it: one refusal, one toast.
     */
    @Test
    fun aRefusalIsToldOnceHoweverLittleSoundIsLeft() {
        for (stalls in listOf(false, true)) for (packets in listOf(4, 16)) {
            var refused = 0
            for (left in 0..140) {
                make()
                held = packets
                pace = 2.9
                failing = false
                lines.clear()
                endUs = 4_000_000
                val app = App()
                app.open(atmos, 1, 1f)
                app.pick(if (stalls) 1.5f else 3f)
                while (positionUs < 4_000_000 - left * STEP_US) app.play(10)
                if (stalls) {
                    pace = 0.0
                    app.play(600)
                }
                failing = true
                app.play(1_500)
                val case = "$stalls, $packets, $left"
                assertTrue(case, renderer.isEnded)
                if (lines.none { "refused: the decoder failed" in it }) continue
                refused++
                assertEquals(case, listOf("${if (stalls) 1.5f else 3f} to 1.0 in open 1"), app.told)
                assertEquals(case, 1f, app.speed)
                assertEquals(case, 1f, speed())
            }
            assertTrue("$refused", refused > 0)
        }
    }

    /**
     * 倍速 picked just before the next open, for a sound that can't take it.
     * Dart is at the next open by then and hears nothing of the last one, so
     * each open asks for its speed again: the new sound takes it, or refuses
     * it for itself. Wherever the refusal was by then: with Dart, on its way
     * to the main thread, or still to come.
     */
    @Test
    fun theNextOpenTakesTheSpeedOrRefusesItForItself() {
        for (was in listOf("told", "on its way", "to come")) for (next in listOf(aac, atmos)) {
            make()
            decodable = false
            val app = App()
            app.open(atmos, 1, 1f)
            app.play(1_000)
            app.pick(1.5f)
            if (was != "to come") app.playbackThread()
            if (was == "told") app.mainThread()
            app.told.clear()
            app.open(next, 2, 1.5f)
            app.play(1_000)
            val case = "$was, ${next.sampleMimeType}"
            val plays = if (next == aac) 1.5f else 1f
            assertEquals(case, if (next == aac) emptyList() else listOf("1.5 to 1.0 in open 2"), app.told)
            assertEquals(case, plays, app.speed)
            assertEquals(case, plays, speed())
            val from = positionUs
            app.play(1_000)
            assertEquals(case, plays.toDouble(), (positionUs - from) / 1e6, 0.05)
        }
    }

    /** The same speed again is no pick: no move of the sound, and no early start (`M20.19`). */
    @Test
    fun theNextOpenAtTheSameSpeedIsDecodedFromTheStart() {
        make()
        fills = true
        val app = App()
        app.open(atmos, 1, 1f)
        app.play(1_000)
        app.pick(1.5f)
        app.play(1_000)
        assertEquals(listOf(4_800), early)
        lines.clear()
        app.open(atmos, 2, 1.5f)
        app.play(1_000)
        assertEquals(listOf("joc", "pcm", "pcm"), outputs)
        assertEquals(listOf(4_800), early)
        assertEquals(listOf("m2017 sound is pcm at speed 1.5, audio/eac3-joc"), lines.filter { "m2017" in it })
        assertEquals(emptyList<String>(), app.told)
        assertPlaysAt(1.5f)
    }

    /** Select held for 3x and let go: only the speed asked for last is answered. */
    @Test
    fun aRefusalOfAnEarlierPickIsNotTold() {
        for (then in listOf(1f, 1.5f)) {
            make()
            decodable = false
            val app = App()
            app.open(atmos, 1, 1f)
            app.play(1_000)
            app.pick(3f)
            app.playbackThread()
            app.pick(then)
            app.play(1_000)
            assertEquals(if (then == 1f) emptyList() else listOf("1.5 to 1.0 in open 1"), app.told)
            assertEquals(1f, app.speed)
            assertEquals(1f, speed())
        }
    }

    // ---- The silence as the sound moves to PCM (`M20.19`) ----

    /**
     * `<physical-tv>`'s decoder, which makes 2.9 s of sound a second. Its own
     * 0.25 s to start a track comes on top of what these tests find.
     */
    private fun onTheTv() {
        make()
        fills = true
        held = 16
        pace = 2.9
        open(atmos)
        play(2_000)
    }

    @Test
    fun decodedSoundPlaysOnceItsOutputHoldsATenthOfASecond() {
        for (picked in listOf(1.5f, 2f)) {
            onTheTv()
            speed(picked)
            val silent = silence(2_000)
            assertEquals("pcm", outputs.last())
            assertTrue("silent for $silent ms at $picked", silent <= 50)
            // The output fills up from there, and never runs out.
            play(8_000)
            assertEquals("ran out at $picked", 0, dry)
            assertEquals(HELD_US / 1e6, output!!.leftUs() / 1e6, 0.05)
            assertPlaysAt(picked)
        }
        assertEquals(listOf(4_800, 4_800), early)
    }

    /**
     * Above 2x the decoder can't fill an output that already plays, so it
     * fills up first, as all of them did before.
     */
    @Test
    fun aboveTwoTheOutputFillsUpFirst() {
        onTheTv()
        speed(3f)
        val silent = silence(2_000)
        assertTrue("silent for $silent ms", silent > 300)
        assertEquals(emptyList<Int>(), early)
    }

    /** Select held for 3x just after a pick, before the new output is made. */
    @Test
    fun theOutputGoesByTheSpeedAskedForWhenItIsMade() {
        onTheTv()
        speed(1.5f)
        play(200)
        assertEquals(listOf("joc"), outputs)
        speed(3f)
        play(1_000)
        assertEquals(listOf("joc", "pcm"), outputs)
        assertEquals(emptyList<Int>(), early)
    }

    /** Only the move: not another sound, an open, a seek or the way back. */
    @Test
    fun everyOtherOutputFillsUpFirst() {
        make()
        fills = true
        open(aac)
        speed(1.5f)
        play(1_000)
        open(atmos)
        play(1_000)
        renderer.resetPosition(positionUs, true)
        play(1_000)
        assertEquals(listOf("pcm", "pcm", "pcm"), outputs)
        speed(1f)
        play(2_000)
        assertEquals("joc", outputs.last())
        assertEquals(emptyList<Int>(), early)
        speed(2f)
        play(2_000)
        assertEquals(listOf(4_800), early)
        renderer.resetPosition(positionUs, true)
        play(1_000)
        assertEquals("pcm", outputs.last())
        // Another video, right after 直通.
        speed(1f)
        play(2_000)
        assertEquals("joc", outputs.last())
        open(aac)
        play(1_000)
        assertEquals("pcm", outputs.last())
        assertEquals(listOf(4_800), early)
    }

    /**
     * A seek after the pick, before the new output is made: it cuts the old
     * sound off, so no move is left to shorten. A pick after a seek is one.
     */
    @Test
    fun aSeekSoonAfterThePickFillsUpFirst() {
        for (picked in listOf(1.5f, 2f)) for (paused in listOf(false, true)) {
            for (after in listOf(0, 10, 50, 100, 200, 300)) {
                early.clear()
                outputs.clear()
                onTheTv()
                if (paused) renderer.stop()
                speed(picked)
                play(after)
                val case = "$picked, $after ms, paused $paused"
                assertEquals(case, listOf("joc"), outputs)
                renderer.resetPosition(positionUs, true)
                if (paused) renderer.start()
                play(1_000)
                assertEquals(case, "pcm", outputs.last())
                assertEquals(case, emptyList<Int>(), early)
                assertPlaysAt(picked)
                speed(1f)
                play(1_000)
                renderer.resetPosition(positionUs, true)
                play(500)
                speed(picked)
                play(1_000)
                assertEquals(case, listOf(4_800), early)
            }
        }
    }

    /** Each part of the silence, for the device check. */
    @Test
    fun theLogTimesEachPartOfAMove() {
        onTheTv()
        lines.clear()
        speed(1.5f)
        play(2_000)
        assertEquals(
            """
            m2019 +0ms to pcm at speed 1.5
            m2019 +20ms the old track has all its sound, and plays out
            m2019 +430ms the old track is done
            m2019 +430ms 16bit track made in 0ms, plays once it has 19200 of 76800 bytes
            m2019 +430ms told to play, 0ms in the call
            m2019 +450ms has 20640 bytes, enough to play
            m2019 +460ms heard 0ms ago, silent for 30ms
            """.trimIndent(),
            lines.filter { "m2019" in it }.joinToString("\n"),
        )
        lines.clear()
        renderer.resetPosition(positionUs, true)
        play(1_000)
        assertEquals(emptyList<String>(), lines)
    }

    // ---- What isn't passed through ----

    @Test
    fun aDecodedSoundKeepsItsDecoderThroughSpeedPicks() {
        make()
        open(aac)
        play(1_000)
        for (picked in listOf(1.5f, 1f, 2f)) {
            speed(picked)
            play(1_000)
            assertPlaysAt(picked)
        }
        assertEquals(listOf("pcm"), outputs)
        assertEquals(emptyList<String>(), lines)
    }

    /**
     * `M27.22`: the picture's seek after Home, and any other, takes a Hi-Res
     * sound anywhere in its last 3 s, where a frame can be larger than the
     * decoder's own 32 KB. Media3 lost its place at the first of them, and
     * failed as in `M17.5`: the size `M19.16` gives the decoder is what lets
     * the seek there.
     */
    @Test
    fun aSeekIntoAHiResSoundsLastSecondsPlaysToTheEnd() {
        val length = 20_000_000L
        packet = { ByteArray(if (it >= length - 2_000_000 && it / PACKET_US % 9 == 0L) 34_000 else 30_000) }
        for (alone in listOf(true, false)) {
            var failed = 0
            for (left in 0L..3_000 step 20) {
                make(alone)
                endUs = length
                positionUs = length - 6_000_000
                open(flac)
                play(700)
                renderer.stop()
                val to = length - left * 1_000
                for (seek in listOf(to + 1_000, to)) {
                    positionUs = seek
                    stream.nextUs = seek / PACKET_US * PACKET_US
                    renderer.resetPosition(seek, true)
                    renderer.setCurrentStreamFinal()
                }
                try {
                    play(200)
                    renderer.start()
                    play(3_500)
                    assertTrue("$left ms left", renderer.isEnded)
                } catch (_: IllegalArgumentException) {
                    failed++
                }
            }
            if (alone) assertTrue("$failed", failed > 0) else assertEquals(0, failed)
        }
    }

    /** What a device check greps for. */
    @Test
    fun theLogSaysWhenTheSoundMovesAndWhy() {
        make()
        open(atmos)
        play(1_000)
        speed(1.5f)
        play(1_000)
        speed(1f)
        play(1_000)
        decodable = false
        speed(2f)
        assertEquals(
            listOf(
                "m2017 sound is passthrough at speed 1.0, audio/eac3-joc",
                "m2017 sound to pcm for speed 1.5, audio/eac3-joc",
                "m2017 sound is pcm at speed 1.5, audio/eac3-joc",
                "m2017 sound to passthrough for speed 1.0, audio/eac3-joc",
                "m2017 sound is passthrough at speed 1.0, audio/eac3-joc",
                "m2017 speed 2.0 refused: no decoder, audio/eac3-joc",
            ),
            lines.filter { "m2017" in it },
        )
    }

    // ---- The player around it ----

    /** Neither works without Android, as in [TvExoDecoderRateTest]. */
    @Before
    fun withoutAndroid() {
        MediaLibraryInfo.setEnableWorkarounds(false)
        Log.setLogger(proxy { _, _ -> })
    }

    @After
    fun media3AsItWas() {
        MediaLibraryInfo.setEnableWorkarounds(true)
        Log.setLogger(Log.Logger.DEFAULT)
    }

    private fun speed(speed: Float) = renderer.setPlaybackParameters(PlaybackParameters(speed))

    private fun speed(): Float = renderer.playbackParameters.speed

    /** Opens [format] over what plays, as Media3 does: the clock hands the speed over. */
    private fun open(format: Format) {
        val left = renderer.playbackParameters
        close()
        stream = Stream(format)
        renderer.enable(
            RendererConfiguration.DEFAULT, arrayOf(format), stream, positionUs,
            false, true, positionUs, 0, MediaSource.MediaPeriodId(Any()),
        )
        renderer.setCurrentStreamFinal()
        clock?.enabled() ?: renderer.setPlaybackParameters(left)
        renderer.start()
        step()
    }

    private fun close() {
        if (renderer.state == Renderer.STATE_STARTED) renderer.stop()
        if (renderer.state == Renderer.STATE_ENABLED) {
            clock?.disabled()
            renderer.disable()
        }
    }

    private fun step() {
        pace?.let { ready = minOf(ready + it * STEP_US / PACKET_US, 4.0) }
        renderer.render(positionUs, 0)
        nowMs += STEP_US / 1_000
        silentMs = if (output?.pass(STEP_US) == true) 0 else silentMs + 10
        positionUs = clock?.positionUs() ?: renderer.positionUs
    }

    /** Plays for [ms], and returns the longest time the position stood still. */
    private fun play(ms: Int): Int {
        var longest = 0
        var still = 0
        repeat(ms / 10) {
            val before = positionUs
            step()
            still = if (positionUs == before) still + 10 else 0
            longest = maxOf(longest, still)
        }
        return longest
    }

    /** Plays for [ms], and returns the longest time without any sound. */
    private fun silence(ms: Int): Int {
        var longest = 0
        repeat(ms / 10) {
            step()
            longest = maxOf(longest, silentMs)
        }
        return longest
    }

    private fun assertPlaysAt(speed: Float) {
        val from = positionUs
        play(1_000)
        assertEquals(speed.toDouble(), (positionUs - from) / 1e6, 0.05)
    }

    /** `DefaultMediaClock`, which only Media3's player can make. */
    private inner class PlayerClock(changed: (Float) -> Unit) {
        private val type = Class.forName("androidx.media3.exoplayer.DefaultMediaClock")
        private val listener = Class.forName("${type.name}\$PlaybackParametersListener")
        private val time: Clock = proxy { _, _ -> nowMs }
        private val clock = type.getDeclaredConstructor(listener, Clock::class.java).apply { isAccessible = true }
            .newInstance(
                Proxy.newProxyInstance(javaClass.classLoader, arrayOf(listener)) { _, _, args ->
                    changed((args[0] as PlaybackParameters).speed)
                },
                time,
            ) as MediaClock

        private fun call(name: String, parameter: Class<*>, value: Any?): Any? =
            type.getDeclaredMethod(name, parameter).apply { isAccessible = true }.invoke(clock, value)

        fun enabled() {
            call("resetPosition", Long::class.java, this@TvExoSpeedSinkTest.positionUs)
            call("onRendererEnabled", Renderer::class.java, renderer)
            type.getDeclaredMethod("start").apply { isAccessible = true }.invoke(clock)
        }

        fun disabled() {
            call("onRendererDisabled", Renderer::class.java, renderer)
        }

        fun positionUs() = call("syncAndGetPositionUs", Boolean::class.java, false) as Long

        /** Asks for [speed], and says which one plays. */
        fun ask(speed: Float): Float {
            clock.playbackParameters = PlaybackParameters(speed)
            return clock.playbackParameters.speed
        }
    }

    /**
     * [TvExoSpeedPick] over Media3's player, as far as the speed goes. The
     * main thread has the speed asked for last, and drops the same one asked
     * for again. The playback thread says which one plays, which counts on the
     * main thread once no other is on its way. Each thread runs when told to.
     */
    private inner class App {
        private val toPlayback = ArrayDeque<() -> Unit>()
        private val toMain = ArrayDeque<() -> Unit>()
        private var asks = 0
        private var open = 0

        /** The player's speed, as the main thread has it. */
        var speed = 1f
            private set

        /** What Dart was told. */
        val told = ArrayList<String>()
        private val pick = TvExoSpeedPick { asked, speed -> told += "$asked to $speed in open $open" }

        private val player: ExoPlayer = proxy { method, args ->
            when (method) {
                "setPlaybackSpeed" -> ask(args[0] as Float)
                "createMessage" -> PlayerMessage(
                    { message -> toPlayback += { message.target.handleMessage(message.type, message.payload) } },
                    args[0] as PlayerMessage.Target, Timeline.EMPTY, 0, Clock.DEFAULT, Looper.getMainLooper(),
                )
                else -> error(method)
            }
        }

        init {
            clock = PlayerClock { plays(it) }
            onRefused = { open, speed -> toMain += { pick.onRefused(player, open, speed) } }
        }

        private fun ask(speed: Float) {
            if (speed == this.speed) return
            this.speed = speed
            asks++
            toPlayback += { plays(clock!!.ask(speed), asked = true) }
            pick.onChanged(speed)
        }

        private fun plays(speed: Float, asked: Boolean = false) {
            toMain += {
                if (asked) asks--
                if (asks == 0 && speed != this.speed) {
                    this.speed = speed
                    pick.onChanged(speed)
                }
            }
        }

        fun pick(speed: Float) = pick.ask(player, speed)

        /** As [TvExoEngine.open]: the media, which ends the last sound, 倍速, then the new sound. */
        fun open(format: Format, open: Int, speed: Float) {
            this.open = open
            toPlayback += { close() }
            pick.onOpen(player, speedSink, open, speed)
            toPlayback += { open(format) }
        }

        fun playbackThread() {
            while (toPlayback.isNotEmpty()) toPlayback.removeFirst()()
        }

        fun mainThread() {
            while (toMain.isNotEmpty()) toMain.removeFirst()()
        }

        fun play(ms: Int) = repeat(ms / 10) {
            playbackThread()
            step()
            mainThread()
        }
    }

    /** How far the sound is behind the clock, in seconds. */
    private fun behind(): Double = (positionUs - output!!.heardUs()) / 1e6

    private fun format(mime: String) =
        Format.Builder().setSampleMimeType(mime).setChannelCount(2).setSampleRate(RATE).build()

    /** A sound up to [endUs], one packet of 32 ms at a time. */
    private inner class Stream(private val format: Format) : SampleStream {
        var nextUs = positionUs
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
            if (readFlags and SampleStream.FLAG_OMIT_SAMPLE_DATA != 0) {
                // Media3 skips a packet the decoder has no room for.
                if (readFlags and SampleStream.FLAG_PEEK != 0 || nextUs >= endUs) return C.RESULT_NOTHING_READ
                nextUs += PACKET_US
                return C.RESULT_BUFFER_READ
            }
            if (nextUs >= endUs) {
                buffer.setFlags(C.BUFFER_FLAG_END_OF_STREAM)
                return C.RESULT_BUFFER_READ
            }
            buffer.setFlags(C.BUFFER_FLAG_KEY_FRAME)
            buffer.timeUs = nextUs
            val bytes = packet(nextUs)
            buffer.ensureSpaceForWrite(bytes.size)
            buffer.data!!.put(bytes)
            nextUs += PACKET_US
            return C.RESULT_BUFFER_READ
        }
    }

    /** What the sink writes into, which plays it as time passes. */
    private inner class Output(private val pcm: Boolean) : AudioOutput {
        private var playing = false
        private var writtenUs = 0L
        private var playedUs = 0L

        /** What it holds before it plays anything, and whether it has got there. */
        var startUs = if (fills) HELD_US else 0L
        private var started = false
        private var stopped = false

        /** The app's log and Media3's own sink, which both hear of it. */
        private val listeners = ArrayList<AudioOutput.Listener>()

        /** Where in this output each packet begins, and where in the video. */
        private val packets = ArrayList<Pair<Long, Long>>()

        /** Plays for [us], and says whether there was any sound. */
        fun pass(us: Long): Boolean {
            if (!playing || !started && !stopped && writtenUs < startUs) return false
            if (!started && writtenUs > 0) {
                started = true
                // By the real clock, which isn't this test's: now, at the latest.
                listeners.forEach { it.onPositionAdvancing(Long.MAX_VALUE) }
            }
            if (started && !stopped && playedUs + us > writtenUs) dry++
            val before = playedUs
            playedUs = minOf(playedUs + us, writtenUs)
            return playedUs > before
        }

        fun leftUs() = writtenUs - playedUs

        fun heardUs(): Long = packets.last { it.first <= playedUs }.let { it.second + playedUs - it.first }

        override fun write(buffer: ByteBuffer, encodedAccessUnitCount: Int, presentationTimeUs: Long): Boolean {
            if (writtenUs - playedUs >= HELD_US) return false
            packets += writtenUs to presentationTimeUs
            writtenUs += if (pcm) buffer.remaining() / FRAME * 1_000_000L / RATE else PACKET_US
            buffer.position(buffer.limit())
            return true
        }

        override fun play() { playing = true }
        override fun pause() { playing = false }
        override fun flush() {}
        override fun stop() { stopped = true }
        override fun release() {}
        override fun setVolume(volume: Float) {}
        override fun isOffloadedPlayback() = false
        override fun getAudioSessionId() = 1
        override fun getSampleRate() = RATE
        override fun getBufferSizeInFrames() = HELD_US * RATE / 1_000_000
        override fun getPositionUs() = playedUs
        override fun getPlaybackParameters(): PlaybackParameters = PlaybackParameters.DEFAULT
        override fun isStalled() = false
        override fun addListener(listener: AudioOutput.Listener) { listeners += listener }
        override fun removeListener(listener: AudioOutput.Listener) { listeners -= listener }
        override fun setPlaybackParameters(playbackParameters: PlaybackParameters) {}
        override fun setOffloadDelayPadding(delayInFrames: Int, paddingInFrames: Int) {}
        override fun setOffloadEndOfStream() {}
        override fun attachAuxEffect(effectId: Int) {}
        override fun setAuxEffectSendLevel(level: Float) {}
        override fun setPreferredDevice(preferredDevice: AudioDeviceInfo?) {}
        override fun canReuseAudioOutput(
            current: AudioOutputProvider.OutputConfig,
            format: AudioOutputProvider.FormatConfig,
            next: AudioOutputProvider.OutputConfig,
        ) = current == next
    }

    private inner class Outputs : AudioOutputProvider {
        private fun pcm(config: AudioOutputProvider.FormatConfig) = config.format.sampleMimeType == MimeTypes.AUDIO_RAW

        override fun getFormatSupport(config: AudioOutputProvider.FormatConfig): AudioOutputProvider.FormatSupport =
            AudioOutputProvider.FormatSupport.Builder().setFormatSupportLevel(
                if (pcm(config) || config.format.sampleMimeType == MimeTypes.AUDIO_E_AC3_JOC) {
                    AudioOutputProvider.FORMAT_SUPPORTED_DIRECTLY
                } else {
                    AudioOutputProvider.FORMAT_UNSUPPORTED
                },
            ).build()

        override fun getOutputConfig(config: AudioOutputProvider.FormatConfig): AudioOutputProvider.OutputConfig =
            AudioOutputProvider.OutputConfig.Builder()
                .setEncoding(if (pcm(config)) C.ENCODING_PCM_16BIT else C.ENCODING_E_AC3_JOC)
                .setSampleRate(RATE).setChannelMask(12)
                .setBufferSize((HELD_US * RATE / 1_000_000).toInt() * FRAME).build()

        override fun getAudioOutput(config: AudioOutputProvider.OutputConfig): AudioOutput {
            val pcm = config.encoding == C.ENCODING_PCM_16BIT
            outputs += if (pcm) "pcm" else "joc"
            return Output(pcm).also { output = it }
        }

        override fun addListener(listener: AudioOutputProvider.Listener) {}
        override fun removeListener(listener: AudioOutputProvider.Listener) {}
        override fun release() {}
    }

    /** A decoder that gives a packet of PCM for each it's fed. */
    private fun decoder(mime: String): MediaCodecAdapter {
        decoders++
        val fed = ArrayDeque<Pair<Long, Int>>()
        var formatDue = true
        var ended = false
        return proxy { method, args ->
            // Media3 knows a decoder's error by where it was thrown.
            if (failing && mime != MimeTypes.AUDIO_AAC && method.startsWith("dequeue")) {
                throw IllegalStateException().apply {
                    stackTrace = arrayOf(StackTraceElement("android.media.MediaCodec", "native", null, -2))
                }
            }
            when (method) {
                "useBuffer" -> (args[0] as ThrowingRunnable<*>).run()
                "dequeueInputBufferIndex" -> if (fed.size < held) 0 else -1
                "getInputBuffer" -> ByteBuffer.allocate((inputSize.get(renderer) as Int).takeIf { it > 0 } ?: 32_768)
                "getOutputBuffer" -> ByteBuffer.allocate(PCM_BYTES).order(ByteOrder.LITTLE_ENDIAN)
                "queueInputBuffer" -> {
                    check(!ended) { "fed past its end" }
                    ended = args[4] as Int and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                    fed.addLast(args[3] as Long to args[4] as Int)
                }
                "dequeueOutputBufferIndex" -> when {
                    fed.isEmpty() || pace != null && ready < 1 -> MediaCodec.INFO_TRY_AGAIN_LATER
                    formatDue -> MediaCodec.INFO_OUTPUT_FORMAT_CHANGED.also { formatDue = false }
                    else -> 0.also {
                        ready -= 1
                        val (timeUs, flags) = fed.removeFirst()
                        (args[0] as MediaCodec.BufferInfo).apply {
                            presentationTimeUs = timeUs
                            this.flags = flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            size = if (this.flags != 0) 0 else PCM_BYTES
                        }
                    }
                }
                "getOutputFormat" -> MediaFormat()
                "flush" -> fed.clear().also { ended = false }
                "registerOnBufferAvailableListener", "needsReconfiguration" -> false
                else -> null
            }
        }
    }

    private inline fun <reified T> proxy(crossinline answer: (String, Array<Any?>) -> Any?): T =
        Proxy.newProxyInstance(javaClass.classLoader, arrayOf(T::class.java)) { _, method, args ->
            answer(method.name, args ?: emptyArray())
        } as T

    private fun make(alone: Boolean = false) {
        positionUs = 0
        clock = null
        val context = object : ContextWrapper(null) {
            override fun getPackageName() = "test"
            override fun getApplicationContext(): Context = this
        }
        val selector = MediaCodecSelector { mime, _, _ ->
            if (mime == MimeTypes.AUDIO_AAC || decodable) {
                listOf(MediaCodecInfo.newInstance("c2.test.$mime", mime, mime, null, false, true, false, false, false))
            } else {
                emptyList()
            }
        }
        val notes = TvExoNotes(on = true) { lines += it }
        val outputs = TvExoOutputs(Outputs(), notes, { nowMs }) { made, frames ->
            early += frames
            (made as Output).startUs = frames * 1_000_000L / RATE
            frames
        }
        val chain = if (alone) DefaultAudioSink.DefaultAudioProcessorChain() else TvExoSpeedChain()
        // Android's `MediaFormat` says nothing here, so the PCM is described
        // on its way into the sink.
        val media3 = object : ForwardingAudioSink(
            DefaultAudioSink.Builder(context).setAudioProcessorChain(chain).setAudioOutputProvider(outputs).build(),
        ) {
            override fun configure(config: AudioSink.AudioSinkConfig) = super.configure(
                if (config.format.sampleMimeType != MimeTypes.AUDIO_RAW) {
                    config
                } else {
                    AudioSink.AudioSinkConfig.Builder(
                        config.format.buildUpon().setChannelCount(2).setSampleRate(RATE).build(),
                    ).build()
                },
            )
        }
        val adapters = MediaCodecAdapter.Factory { decoder(it.codecInfo.mimeType) }
        val listener = object : AudioRendererEventListener {}
        renderer = if (alone) {
            MediaCodecAudioRenderer(context, adapters, selector, false, Handler(), listener, media3)
        } else {
            val refused = { open: Int, speed: Float -> onRefused(open, speed) }
            val sink = TvExoSpeedSink(media3, chain as TvExoSpeedChain, outputs, notes, refused) { decodable }
            speedSink = sink
            TvExoAudioRenderer(context, adapters, selector, false, Handler(), listener, sink, notes)
        }
        renderer.init(0, PlayerId.UNSET, Clock.DEFAULT)
    }

    private companion object {
        const val RATE = 48_000
        const val STEP_US = 10_000L
        const val HELD_US = 400_000L

        /** 1536 frames, stereo at 16 bits once decoded. */
        const val PACKET_US = 32_000L
        const val FRAME = 4
        const val PCM_BYTES = 1536 * FRAME

        /** The size the decoder is asked for, or none: then it has Android's own. */
        val inputSize = MediaCodecAudioRenderer::class.java.getDeclaredField("codecMaxInputSize").apply { isAccessible = true }

        /** As much of an E-AC-3 packet as Media3 reads: its kind and length. */
        val PACKET = ByteArray(64).also {
            it[4] = 0x30
            it[5] = 0x80.toByte()
        }
    }
}
