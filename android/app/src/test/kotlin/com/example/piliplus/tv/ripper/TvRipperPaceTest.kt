package com.example.piliplus.tv.ripper

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.max
import kotlin.math.min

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
    private fun play(
        bps: Double,
        ahead: Double,
        seconds: Double,
        gain: Double,
        pace: TvRipperPace = this.pace,
    ): Double {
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

    /** The pace before M27.5: a piece waits as long as its bytes take, however long. */
    private fun uncapped() = TvRipperPace(now = { clock }, longest = NEVER)

    /**
     * When each piece is asked for over [seconds] at one rate, in ms, and its
     * bytes, as the proxy asks: 1 MiB at most, and the wait looked at again
     * every 250 ms.
     */
    private fun asks(pace: TvRipperPace, bps: Double, seconds: Int): List<Pair<Long, Long>> {
        play(bps, 25.0, 6.0, gain = 0.0, pace = pace)
        val start = clock
        val asks = ArrayList<Pair<Long, Long>>()
        while (clock - start < seconds * 1000L) {
            val wait = pace.waitMs()
            if (wait > 0) {
                clock += min(wait, 250L)
                continue
            }
            val bytes = min(PIECE, pace.most())
            pace.take(bytes)
            asks += clock - start to bytes
        }
        return asks
    }

    private fun longestWait(asks: List<Pair<Long, Long>>) = asks.zipWithNext { a, b -> b.first - a.first }.max()

    @Test
    fun aVeryLowBitrateWaitsFourSecondsAtMostAndKeepsItsPace() {
        for (mbit in listOf(0.12, 0.2, 0.4, 0.8, 1.2, 1.6)) {
            val bps = mbit * 1_000_000 / 8
            val before = asks(uncapped(), bps, 300)
            val asks = asks(TvRipperPace(now = { clock }), bps, 300)
            val waits = "$mbit Mbit/s: ${longestWait(before)} ms between two pieces before, ${longestWait(asks)} ms now"
            assertTrue(waits, longestWait(before) > 4_000)
            assertTrue(waits, longestWait(asks) <= 4_000)
            // Smaller pieces, not a faster fill: 1.25 times the rate over
            // five minutes, give or take the piece just asked for.
            val pace = asks.sumOf { it.second } / 300.0 / bps
            assertTrue("$waits, at $pace times the rate", pace in 1.2..1.3)
        }
    }

    @Test
    fun anOrdinaryBitrateIsPacedAsItWas() {
        // From 1.68 Mbit/s on, 1 MiB is under four seconds' worth: every
        // piece is asked for at the same moment, with the same bytes.
        for (mbit in listOf(1.7, 2.0, 3.0, 6.0, 12.0, 25.0, 40.0)) {
            val bps = mbit * 1_000_000 / 8
            val before = asks(uncapped(), bps, 300)
            assertTrue("$mbit Mbit/s waits", longestWait(before) in 1..4_000)
            assertEquals("$mbit Mbit/s", before, asks(TvRipperPace(now = { clock }), bps, 300))
        }
    }

    @Test
    fun aRateThatFallsDoesNotStretchTheLastPiecesTurn() {
        // 1 MiB taken at 2.4 Mbit/s is made up for in 2.8 s. A second later
        // the player says those bytes were 100 s of a still picture.
        play(300_000.0, 25.0, 6.0, gain = 0.0)
        assertEquals(0, pace.waitMs())
        pace.take(PIECE)
        val taken = clock
        clock += 1_000
        pace.buffer(125.0, playing = true)
        assertTrue("${pace.rate} B/s", pace.rate < 30_000)
        var wait = pace.waitMs()
        while (wait > 0) {
            clock += min(wait, 250L)
            wait = pace.waitMs()
        }
        assertEquals(4_000L, clock - taken)
        // What was left of that turn isn't owed: the next is a turn of its
        // own at the new rate, not a burst.
        pace.take(pace.most())
        assertTrue("${pace.waitMs()} ms", pace.waitMs() in 3_500..4_000)
    }

    /**
     * What the player of a video sees from the ripper over [seconds], held by
     * [pace]: the longest wait between two pieces' bytes once it is paced,
     * and the bytes asked for. [bpsAt] is the video's bytes per second at each
     * second of it. One piece is on its way at a time, for half a second.
     */
    private fun watch(pace: TvRipperPace, seconds: Int, bpsAt: (Int) -> Double): Pair<Long, Long> {
        // Where in the file each tenth of a second of the video ends.
        val ends = DoubleArray(seconds * 40)
        var file = 0.0
        for (i in ends.indices) {
            file += bpsAt(i / 10) / 10
            ends[i] = file
        }
        // The piece on its way: when it comes, and its bytes.
        var coming: Pair<Long, Long>? = null
        var asked = 0L
        var came = 0L
        var tenth = 0
        var last = -1L
        var silence = 0L
        val start = clock
        while (clock - start < seconds * 1000L) {
            clock += 50
            coming?.takeIf { it.first <= clock }?.let { (_, bytes) ->
                coming = null
                came += bytes
                pace.delivered(bytes)
                if (pace.paced && last >= 0) silence = max(silence, clock - last)
                last = clock
            }
            while (tenth < ends.size && ends[tenth] <= came) tenth++
            if ((clock - start) % 100 == 0L) pace.buffer(tenth / 10.0 - (clock - start) / 1000.0, playing = true)
            if (coming == null && pace.waitMs() == 0L) {
                val bytes = min(PIECE, pace.most())
                pace.take(bytes)
                asked += bytes
                coming = clock + 500 to bytes
            }
        }
        return silence to asked
    }

    @Test
    fun aStillStretchInAnOrdinaryVideoKeepsBytesComing() {
        // As `BV1fiHN6zEfx` on `<physical-tv>` (2026-12-23): 2 Mbit/s with
        // two minutes at 0.1. The player gives up after 8 s without a byte.
        val still = { second: Int -> if (second in 90 until 210) 12_500.0 else 250_000.0 }
        val (before, _) = watch(uncapped(), 300, still)
        val (now, _) = watch(TvRipperPace(now = { clock }), 300, still)
        assertTrue("$before ms without a byte before, $now ms now", before > 8_000)
        assertTrue("$before ms without a byte before, $now ms now", now <= 4_100)
        // The same video without the still stretch: byte for byte as before.
        assertEquals(watch(uncapped(), 300) { 250_000.0 }, watch(TvRipperPace(now = { clock }), 300) { 250_000.0 })
    }

    private companion object {
        const val PIECE = 1024 * 1024L
        const val NEVER = Long.MAX_VALUE / 4
    }
}
