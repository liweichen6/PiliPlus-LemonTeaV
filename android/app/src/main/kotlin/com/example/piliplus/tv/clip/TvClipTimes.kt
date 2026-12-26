package com.example.piliplus.tv.clip

/**
 * What becomes of each frame and packet of the video in a clip from [startMs]
 * to [endMs] (`M20.16`).
 *
 * The clip's first frame is at 0, and each one after it keeps its distance,
 * so a video of any frame rate, a changing one too, keeps it. Dart has times
 * in whole milliseconds, cut off, so the frame that the player shows at
 * [startMs] is in that millisecond, and it's the clip's first; the one at
 * [endMs] isn't in the clip, so 5 s at 60 fps are 300 frames.
 *
 * The sound is copied in Bilibili's own packets of 21 ms (23 ms at 44.1 kHz,
 * twice that in 64K's HE-AAC), so it can't start just anywhere. It starts at 0
 * with the packet that sounds as the first frame comes, which is up to one
 * packet too early, and that much longer the first frame stays: from the
 * second on, sound and picture are together to the microsecond. Both tracks
 * start at 0, so the file needs no edit list, which a gallery was seen to
 * ignore (`PLAN.md`, `M20.16`). The nearest packet instead would be off by
 * half as much, but half the time it starts after the frame, and only an
 * edit list can say so.
 */
class TvClipTimes(startMs: Long, endMs: Long) {
    /** The video's time from which frames are in the clip, and where it ends. */
    val fromUs = maxOf(0, startMs * 1000 - SLACK_US)
    val toUs = endMs * 1000 - SLACK_US

    enum class Frame { BEFORE, IN, PAST }

    fun frame(us: Long): Frame = when {
        us < fromUs -> Frame.BEFORE
        us < toUs -> Frame.IN
        else -> Frame.PAST
    }

    private var firstUs = 0L

    /** How long the sound is ahead of the first frame, in µs. */
    var leadUs = 0L
        private set
    private var last = -1L

    /** The first frame, and the packet that sounds then, if one does. */
    fun begin(frameUs: Long, soundUs: Long?) {
        firstUs = frameUs
        leadUs = if (soundUs == null) 0 else maxOf(0, frameUs - soundUs)
    }

    /** A frame's time in the clip. They grow, whatever the video's do. */
    fun picture(us: Long): Long {
        val at = if (us <= firstUs) 0 else us - firstUs + leadUs
        last = maxOf(at, last + 1)
        return last
    }

    /** A packet's time in the clip. */
    fun sound(us: Long): Long = maxOf(0, us - firstUs + leadUs)

    /** Whether the packet at [us] is in the clip. */
    fun sounds(us: Long): Boolean = us < toUs

    /** How much of the clip is done with the frame at [at], from 0 to 1. */
    fun done(at: Long): Double = (at.toDouble() / maxOf(1, toUs - fromUs)).coerceIn(0.0, 1.0)

    companion object {
        /**
         * The 画质 of one video count time in units of their own, so the same
         * frame can be some µs earlier in one of them.
         */
        const val SLACK_US = 1_000L

        /**
         * A packet that started longer before the first frame than this isn't
         * sounding any more: there's a hole in the sound, or its end.
         */
        const val SOUNDING_US = 100_000L

        /** Whether a packet at [soundUs] sounds at [frameUs], with the next one at [nextUs]. */
        fun sounding(soundUs: Long, nextUs: Long?, frameUs: Long): Boolean =
            soundUs <= frameUs && (nextUs == null || nextUs > frameUs) && frameUs - soundUs < SOUNDING_US
    }
}
