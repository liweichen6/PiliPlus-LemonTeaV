package com.example.piliplus.tv.clip

import com.example.piliplus.tv.clip.TvClipTimes.Frame
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Which frames and packets are in a clip, and when (`M20.16`). */
class TvClipTimesTest {
    /** Frame [n] of a video at 60 fps, in µs as Media3 gives it. */
    private fun at60(n: Int) = n * 1_000_000L / 60

    @Test
    fun `5 s at 60 fps are 300 frames, from any of them`() {
        for (first in listOf(0, 1, 2, 37, 600, 12_345)) {
            // What Dart has of the frame on the screen: whole milliseconds, cut off.
            val start = at60(first) / 1000
            val t = TvClipTimes(start, start + 5000)
            val drawn = (0..first + 400).filter { t.frame(at60(it)) == Frame.IN }
            assertEquals("from $first", first, drawn.first())
            assertEquals("from $first", 300, drawn.size)
            assertEquals(Frame.PAST, t.frame(at60(first + 300)))
            if (first > 0) assertEquals(Frame.BEFORE, t.frame(at60(first - 1)))
        }
    }

    @Test
    fun `at 120 fps too, a frame of 8 ms`() {
        val at = { n: Int -> n * 1_000_000L / 120 }
        for (first in 1..60) {
            val start = at(first) / 1000
            val t = TvClipTimes(start, start + 1000)
            assertEquals(first, (0..400).first { t.frame(at(it)) == Frame.IN })
            assertEquals(120, (0..400).count { t.frame(at(it)) == Frame.IN })
        }
    }

    @Test
    fun `times start at 0 and keep their distances, the uneven ones too`() {
        val t = TvClipTimes(1_000, 2_000)
        val frames = listOf(1_000_000L, 1_016_666, 1_050_000, 1_300_000)
        t.begin(frames.first(), null)
        assertEquals(listOf(0L, 16_666, 50_000, 300_000), frames.map(t::picture))
        assertEquals(0L, t.leadUs)
    }

    @Test
    fun `times grow even where the video's don't`() {
        val t = TvClipTimes(1_000, 2_000)
        t.begin(1_000_000, null)
        assertEquals(0L, t.picture(1_000_000))
        assertEquals(1L, t.picture(1_000_000))
        assertEquals(100L, t.picture(1_000_100))
        assertEquals(101L, t.picture(1_000_050))
    }

    @Test
    fun `the sound starts at 0, and from the second frame on it's together`() {
        val t = TvClipTimes(1_000, 2_000)
        // The packet that sounds as the frame comes started 12 ms before it.
        t.begin(1_000_000, 988_000)
        assertEquals(12_000L, t.leadUs)
        assertEquals(0L, t.sound(988_000))
        assertEquals(21_333L, t.sound(1_009_333))
        // The first frame stays 12 ms longer, and the next has the sound of its own time.
        assertEquals(0L, t.picture(1_000_000))
        assertEquals(28_666L, t.picture(1_016_666))
        assertEquals(t.sound(1_500_000), t.picture(1_500_000))
    }

    @Test
    fun `sound that starts later than the picture is at its place`() {
        val t = TvClipTimes(0, 2_000)
        t.begin(0, null)
        assertEquals(40_000L, t.sound(40_000))
        assertEquals(33_333L, t.picture(33_333))
    }

    @Test
    fun `the sound ends with the picture`() {
        val t = TvClipTimes(1_000, 2_000)
        assertTrue(t.sounds(1_998_000))
        assertFalse(t.sounds(2_000_000))
    }

    @Test
    fun `which packet sounds as a frame comes`() {
        assertTrue(TvClipTimes.sounding(1_000, 22_333, 1_000))
        assertTrue(TvClipTimes.sounding(1_000, 22_333, 22_332))
        assertFalse(TvClipTimes.sounding(1_000, 22_333, 22_333))
        assertFalse(TvClipTimes.sounding(2_000, 22_333, 1_000))
        // The last one of all, and one long past.
        assertTrue(TvClipTimes.sounding(1_000, null, 20_000))
        assertFalse(TvClipTimes.sounding(1_000, null, 200_000))
        assertFalse(TvClipTimes.sounding(1_000, 5_000_000, 2_000_000))
    }

    @Test
    fun `how far it is`() {
        val t = TvClipTimes(1_000, 3_000)
        assertEquals(0.0, t.done(0), 0.0)
        assertEquals(0.5, t.done(1_000_000), 0.001)
        assertEquals(1.0, t.done(9_000_000), 0.0)
        assertEquals(1.0, TvClipTimes(0, 0).done(5), 0.0)
    }
}
