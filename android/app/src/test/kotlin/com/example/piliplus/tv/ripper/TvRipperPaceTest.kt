package com.example.piliplus.tv.ripper

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The Kotlin ripper's gentler fill (docs/tv/PLAN.md, M18.5): the video's
 * rate read from the player's signals, and pieces at 1.25 times it once the
 * player holds 20 s.
 */
class TvRipperPaceTest {
    private var clock = 0L
    private val pace = TvRipperPace(now = { clock })

    // The player takes [bps] bytes a second of media at 1x, and is [ahead]
    // seconds ahead; every 100 ms for [seconds] the ripper passes it enough
    // to gain [gain] seconds of buffer a second.
    private fun play(bps: Double, ahead: Double, seconds: Double, gain: Double): Double {
        var buffer = ahead
        val steps = (seconds * 10).toInt()
        repeat(steps) {
            clock += 100
            pace.delivered((bps * (1 + gain) / 10).toLong())
            buffer += gain / 10
            pace.buffer(buffer, playing = true)
        }
        return buffer
    }

    @Test
    fun theRateIsTheVideosBytesPerSecondOfMedia() {
        val ahead = play(2_000_000.0, 2.0, 6.0, gain = 2.0)
        assertEquals(2_000_000.0, pace.rate, 20_000.0)
        // A full buffer: the player takes only what it plays.
        play(2_000_000.0, ahead, 13.0, gain = 0.0)
        assertEquals(2_000_000.0, pace.rate, 20_000.0)
    }

    @Test
    fun fullSpeedUntilThePlayerHoldsTwentySeconds() {
        val ahead = play(1_000_000.0, 2.0, 6.0, gain = 2.0)
        assertTrue(ahead < 20)
        assertFalse(pace.paced)
        repeat(50) {
            assertEquals(0, pace.waitMs())
            pace.take(1 shl 20)
        }
        play(1_000_000.0, 20.0, 1.0, gain = 0.0)
        assertTrue(pace.paced)
    }

    @Test
    fun pacedPiecesComeAtAQuarterAboveTheRate() {
        play(1_000_000.0, 25.0, 6.0, gain = 0.0)
        assertTrue(pace.paced)
        // Ask for 256 KiB pieces as fast as the pace allows, for 20 s.
        val start = clock
        var taken = 0L
        while (clock - start < 20_000) {
            val wait = pace.waitMs()
            if (wait > 0) {
                clock += wait
                continue
            }
            pace.take(256 * 1024)
            taken += 256 * 1024
        }
        val bps = taken * 1000.0 / (clock - start)
        assertEquals(1_250_000.0, bps, 60_000.0)
    }

    @Test
    fun aPauseIsNotCountedAsPlayingTime() {
        play(1_000_000.0, 25.0, 6.0, gain = 0.0)
        // 5 s paused, with no signals, then 5 s more: counted as playing
        // time, the pause would halve the rate.
        clock += 5_000
        play(1_000_000.0, 25.0, 5.0, gain = 0.0)
        assertEquals(1_000_000.0, pace.rate, 20_000.0)
    }

    @Test
    fun aSeekIsAtFullSpeedUntilThePlayerSaysItHoldsEnough() {
        play(1_000_000.0, 25.0, 6.0, gain = 0.0)
        assertTrue(pace.paced)
        pace.restart()
        assertFalse(pace.paced)
        assertEquals(0, pace.waitMs())
        clock += TvRipperPace.SETTLE_MS
        pace.buffer(3.0, playing = false)
        assertFalse(pace.paced)
        pace.buffer(21.0, playing = true)
        // The video's rate is the same after a seek.
        assertTrue(pace.paced)
    }

    @Test
    fun aSignalSentBeforeASeekDoesNotMakeItLookHeld() {
        play(1_000_000.0, 25.0, 6.0, gain = 0.0)
        pace.restart()
        // The last signal before the seek lands after its request.
        clock += 80
        pace.buffer(25.0, playing = true)
        assertFalse(pace.holds(10.0))
        assertFalse(pace.paced)
        clock += TvRipperPace.SETTLE_MS
        pace.buffer(0.4, playing = false)
        assertFalse(pace.holds(10.0))
    }

    @Test
    fun savedTurnsAreCappedAtASecond() {
        play(1_000_000.0, 25.0, 6.0, gain = 0.0)
        pace.waitMs()
        clock += 60_000
        var burst = 0L
        while (pace.waitMs() == 0L) {
            pace.take(64 * 1024)
            burst += 64 * 1024
        }
        assertTrue("$burst bytes at once", burst <= 1_250_000 + 64 * 1024)
    }
}
