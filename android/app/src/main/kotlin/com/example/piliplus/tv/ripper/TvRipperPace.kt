package com.example.piliplus.tv.ripper

import java.util.concurrent.atomic.AtomicLong
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/*
 * A gentler fill for the Kotlin thread ripper (docs/tv/PLAN.md, M18.5, the
 * user's pick on 2026-12-12). With its own connection pool the ripper filled
 * Media3's buffer at 45-70 Mbit/s on `<physical-tv>`, and the fill, about a
 * minute and a half at 4K, is where the ripper's CPU, UI p90 and 4K's D-pad
 * missed the bar. Once the player holds [from] seconds, a video track's
 * pieces are requested at [factor] times the rate the player takes the
 * video, so the buffer still grows, slowly; below it, at full speed, as
 * before. Audio follows the video in Media3's loader and isn't paced.
 *
 * The rate is the video's bytes per second of media at the buffer's end,
 * read from the player's signals: the bytes passed to the player, over the
 * time that passed while it played plus what its buffer gained. It needs no
 * bitrate from the play API, and at another speed the buffer's own signal
 * corrects it: a pace below what the player takes runs the buffer down to
 * [from], where the fill goes back to full speed.
 *
 * No turn is longer than [longest] after the last piece was asked for
 * (M27.5): the player takes 8 s without a byte for a dead connection, and
 * fetches again what the ripper already holds. A piece of 1 MiB passed that
 * under about 0.8 Mbit/s. So a paced piece holds [longest]'s worth at most
 * ([most]): the pieces of a very low bitrate are smaller, at the same pace.
 *
 * Pure JVM, on the ripper's loop thread, but for [delivered] and [holds],
 * which the responses' writers call on their own threads (M18.3).
 */
class TvRipperPace(
    private val from: Double = FROM_SECONDS,
    private val factor: Double = FACTOR,
    internal val now: () -> Long = TvRipperClock::millis,
    private val longest: Long = LONGEST_WAIT_MS,
) {
    private class Sample(val at: Long, val delivered: Long, val ahead: Double)

    private val samples = ArrayDeque<Sample>()
    @Volatile private var ahead = 0.0
    private val delivered = AtomicLong()
    private var pacing = false
    private var tokens = 0.0
    private var tokensAt = 0L
    private var takenAt = 0L
    private var restartedAt = Long.MIN_VALUE / 4

    /** The video's bytes per second of media; 0 until measured. */
    var rate = 0.0
        private set

    /** Whether the next pieces wait for their turn. */
    val paced: Boolean get() = rate > 0 && ahead >= from

    /** Whether the player said it holds [seconds] since its last seek. */
    fun holds(seconds: Double) = ahead >= seconds

    /** The player's buffer ahead of its position, in seconds. */
    fun buffer(ahead: Double, playing: Boolean) {
        // A signal the player sent before its new request can come after
        // it, and would make a seek's start look held: bigger pieces, no
        // move past silent copies, gathered writes (M18's code review,
        // 2026-12-16). The player sends ten a second at most.
        if (now() - restartedAt < SETTLE_MS) return
        this.ahead = ahead
        if (!playing) {
            samples.clear()
            return
        }
        val at = now()
        // A gap in the signals is a pause or a stall, not playing time.
        if (samples.isNotEmpty() && at - samples.last().at > GAP_MS) samples.clear()
        samples.addLast(Sample(at, delivered.get(), ahead))
        while (at - samples.first().at > WINDOW_MS) samples.removeFirst()
        val first = samples.first()
        val seconds = (at - first.at) / 1000.0
        if (seconds < MIN_SECONDS) return
        val media = seconds + ahead - first.ahead
        val bytes = samples.last().delivered - first.delivered
        if (media >= 1 && bytes > 0) rate = bytes / media
    }

    /** Video bytes passed to the player. */
    fun delivered(bytes: Long) {
        delivered.addAndGet(bytes)
    }

    /**
     * The player asked for video bytes again (a seek or a reopen): its
     * buffer is unknown until it says, so the fill runs at full speed. The
     * rate stays, as the video's is the same. Its signals count again
     * [SETTLE_MS] later.
     */
    fun restart() {
        ahead = 0.0
        samples.clear()
        restartedAt = now()
    }

    /** Milliseconds until the next piece may be requested; 0 for now. */
    fun waitMs(): Long {
        val at = now()
        if (!paced) {
            pacing = false
            return 0
        }
        val perMs = rate * factor / 1000
        if (!pacing) {
            // Turns start from none, so the switch isn't a burst.
            pacing = true
            tokens = 0.0
        } else {
            // At most a second's worth saved up, so a pause in requests
            // doesn't turn into a burst either.
            tokens = min(max(perMs * 1000, MIN_BURST.toDouble()), tokens + (at - tokensAt) * perMs)
        }
        tokensAt = at
        if (tokens >= 0) return 0
        val left = takenAt + longest - at
        if (left <= 0) {
            // The rate fell after the last piece was asked for, as where a
            // still picture begins: what is left of its turn is let go.
            tokens = 0.0
            return 0
        }
        return min(left, ceil(-tokens / perMs).toLong())
    }

    /** The most bytes the next piece may hold: [longest]'s worth at the pace. */
    fun most(): Long =
        if (paced) max(MIN_PIECE, (rate * factor * longest / 1000).toLong()) else Long.MAX_VALUE

    /** A video piece of [bytes] was requested. */
    fun take(bytes: Long) {
        if (!pacing) return
        tokens -= bytes
        takenAt = now()
    }

    companion object {
        const val FROM_SECONDS = 20.0
        const val FACTOR = 1.25
        private const val WINDOW_MS = 12_000L
        private const val MIN_SECONDS = 4.0
        private const val GAP_MS = 1500L
        private const val MIN_BURST = 256 * 1024L

        /**
         * The longest wait between two pieces: half of the player's 8 s
         * (`DefaultHttpDataSource`'s read timeout), so that the next piece's
         * first bytes have as long to come.
         */
        const val LONGEST_WAIT_MS = 4_000L
        private const val MIN_PIECE = 64 * 1024L
        const val SETTLE_MS = 500L
    }
}
