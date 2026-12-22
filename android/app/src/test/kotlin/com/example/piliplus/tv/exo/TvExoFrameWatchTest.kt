package com.example.piliplus.tv.exo

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * The still-picture log's watch (`M19.4`), on the JVM:
 * `./gradlew :app:testDebugUnitTest` in `android/`.
 */
class TvExoFrameWatchTest {
    private val watch = TvExoFrameWatch(stallMs = 3000, repeatMs = 10_000)

    /** Samples every 100 ms from [from] to [to], as the bridge's ticker does. */
    private fun run(
        from: Long,
        to: Long,
        playing: Boolean = true,
        rendered: (Long) -> Int?,
    ): List<Pair<Long, TvExoFrameWatch.Event>> {
        val events = ArrayList<Pair<Long, TvExoFrameWatch.Event>>()
        var t = from
        while (t <= to) {
            watch.sample(t, playing, position = t, rendered = rendered(t))?.let { events.add(t to it) }
            t += 100
        }
        return events
    }

    @Test
    fun framesThatKeepComingReportNothing() {
        // 10 fps for a minute.
        assertEquals(emptyList<Any>(), run(0, 60_000) { (it / 100).toInt() })
    }

    @Test
    fun aPictureThatStandsStillWhilePlayingIsReportedAndRepeated() {
        // Frames to 5 s, then none while the position runs on (run B, 2026-12-03).
        val events = run(0, 30_000) { minOf(it, 5000).toInt() / 100 }
        assertEquals(
            listOf(
                8000L to TvExoFrameWatch.Stalled(playingMs = 3000, positionMs = 3000),
                18_000L to TvExoFrameWatch.Stalled(playingMs = 13_000, positionMs = 13_000),
                28_000L to TvExoFrameWatch.Stalled(playingMs = 23_000, positionMs = 23_000),
            ),
            events,
        )
    }

    @Test
    fun framesAgainAfterAStallAreReported() {
        run(0, 9000) { minOf(it, 5000).toInt() / 100 }
        assertEquals(TvExoFrameWatch.Moving(playingMs = 4000), watch.sample(9100, true, 9100, 51))
        // A new stall counts from the new frame.
        assertNull(watch.sample(11_000, true, 11_000, 51))
    }

    @Test
    fun aPauseOrARebufferIsNotAStall() {
        run(0, 2000) { 20 }
        // Not playing for a minute: paused, or waiting for data.
        assertEquals(emptyList<Any>(), run(2100, 62_000, playing = false) { 20 })
        // Playing again: only the time spent playing counts, 2 s before, 1 s after.
        assertEquals(emptyList<Any>(), run(62_100, 63_000) { 20 })
        assertEquals(
            TvExoFrameWatch.Stalled(playingMs = 3000, positionMs = 63_100),
            watch.sample(63_100, true, 63_100, 20),
        )
    }

    @Test
    fun noVideoDecoderOrNoSurfaceIsNotAStall() {
        // 听视频, or the app behind the home screen: no count.
        assertEquals(emptyList<Any>(), run(0, 60_000) { null })
        // A count after a gap starts fresh.
        assertNull(watch.sample(60_100, true, 60_100, 0))
        assertNull(watch.sample(62_000, true, 62_000, 0))
    }

    @Test
    fun aNewDecoderStartsFresh() {
        run(0, 2000) { 40 }
        // A new decoder's counters start again from 0: a change, not a stall.
        assertNull(watch.sample(2100, true, 2100, 0))
        // An open resets the watch; the stall counts from there.
        watch.reset()
        assertNull(watch.sample(2200, true, 2200, 0))
        assertNull(watch.sample(5100, true, 5100, 0))
        assertEquals(
            TvExoFrameWatch.Stalled(playingMs = 3000, positionMs = 3000),
            watch.sample(5200, true, 5200, 0),
        )
    }
}
