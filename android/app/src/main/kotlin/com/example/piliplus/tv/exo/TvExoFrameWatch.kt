package com.example.piliplus.tv.exo

/**
 * Notices a picture that stands still while the video plays (`M19.4`). Once,
 * after a long pause through the thread ripper, the decoder's frames stopped
 * reaching the screen while the sound and the position ran on (2026-12-03).
 * The watch only reports, so that a repeat leaves the decoder's state in the
 * log; the player does nothing about it (the user's pick, 2026-12-04).
 *
 * [sample] takes the clock, whether the player is playing, its position, and
 * the video decoder's count of frames sent to the screen (null with no video
 * decoder or no surface). Only time spent playing counts toward a stall, so
 * a pause or a rebuffer never looks like one.
 */
class TvExoFrameWatch(
    private val stallMs: Long = STALL_MS,
    private val repeatMs: Long = REPEAT_MS,
) {
    sealed interface Event

    /** No frame for [playingMs] of playing, while the position moved [positionMs]. */
    data class Stalled(val playingMs: Long, val positionMs: Long) : Event

    /** A frame again, after a reported stall of [playingMs] of playing. */
    data class Moving(val playingMs: Long) : Event

    private var frames: Int? = null
    private var framePosition = 0L
    private var playingMs = 0L

    /** The last sample's clock while playing; -1 after one that wasn't. */
    private var lastAt = -1L

    /** [playingMs] at the last report; 0 before the first. */
    private var reportedAt = 0L

    fun sample(now: Long, playing: Boolean, position: Long, rendered: Int?): Event? {
        if (rendered == null) {
            reset()
            return null
        }
        if (rendered != frames) {
            val event = if (reportedAt > 0) Moving(playingMs) else null
            frames = rendered
            framePosition = position
            playingMs = 0
            reportedAt = 0
            lastAt = if (playing) now else -1
            return event
        }
        if (!playing) {
            lastAt = -1
            return null
        }
        if (lastAt >= 0) playingMs += now - lastAt
        lastAt = now
        val due = if (reportedAt == 0L) stallMs else reportedAt + repeatMs
        if (playingMs < due) return null
        reportedAt = playingMs
        return Stalled(playingMs, position - framePosition)
    }

    fun reset() {
        frames = null
        playingMs = 0
        lastAt = -1
        reportedAt = 0
    }

    companion object {
        /** Dozens of frames at the frame rates videos play at. */
        const val STALL_MS = 3000L

        /** How often a stall that goes on is reported again. */
        const val REPEAT_MS = 10_000L
    }
}
