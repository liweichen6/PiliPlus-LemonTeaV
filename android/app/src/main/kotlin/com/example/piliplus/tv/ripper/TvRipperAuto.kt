package com.example.piliplus.tv.ripper

import kotlin.math.max
import kotlin.math.min

/*
 * The thread ripper's automatic concurrency, in Kotlin (docs/tv/PLAN.md,
 * M18.5): a port of `lib/services/thread_ripper/auto_concurrency.dart`,
 * which is MrTangLuyao/Bilibili-thread-ripper 2026.10.7.1's
 * `createAutoConcurrency`, MIT (docs/licenses/bilibili-thread-ripper.txt).
 * Its levels are upstream's, unchanged (the user, 2026-12-09).
 * `TvRipperAutoTest` replays test/fixtures/ripper_auto.json, recorded from
 * upstream's JavaScript.
 *
 * Pure JVM. Not thread-safe: the ripper service calls it from one thread,
 * except [activity], which its download threads call for every chunk.
 */

/** One controller per player; learned limits survive a change of video. */
open class TvRipperAuto(private val now: () -> Long = TvRipperClock::millis) {
    companion object {
        val LADDER = intArrayOf(8, 12, 16, 24, 32, 48, 64)
    }

    private class Rest(val until: Long, val hard: Boolean)
    private class Bucket(val at: Long, val bytes: Long)
    private class Span(val from: Long, val to: Long)
    private class Ahead(val at: Long, val seconds: Double)
    private class Trial(val from: Int, val level: Int, val at: Long, val baseline: Double) {
        var stalled = false
    }

    // A start above the player's own level, which it returns to once ahead.
    private class Startup(val base: Int, val until: Long)

    /** Called when the level changes, so the engine can start more pieces. */
    var onChanged: (() -> Unit)? = null
    private var level = 0
    private var changedAt = 0L
    @Volatile private var activityAt = -1_000_000L
    private var pressureSince = 0L
    private var saturated = false
    private var saturatedSince = 0L
    private val rests = HashMap<Int, Rest>()
    private val buckets = ArrayList<Bucket>()
    private val spans = ArrayList<Span>()
    private val aheads = ArrayList<Ahead>()
    private var trial: Trial? = null
    private var startup: Startup? = null

    val threads: Int get() = LADDER[level]

    private fun throughput(at: Long): Double {
        buckets.removeAll { at - it.at > 5000 }
        if (buckets.isEmpty()) return 0.0
        val bytes = buckets.sumOf { it.bytes }
        return (bytes * 1000).toDouble() / max(1000L, buckets.last().at - buckets.first().at + 250)
    }

    private fun saturation(at: Long): Double {
        val from = at - 5000
        spans.removeAll { it.to <= from }
        var busy = spans.sumOf { max(0L, it.to - max(it.from, from)) }
        if (saturated) busy += max(0L, at - max(saturatedSince, from))
        return min(1.0, busy / 5000.0)
    }

    private fun setLevel(level: Int, trial: Trial?) {
        this.level = level
        changedAt = now()
        pressureSince = 0
        this.trial = trial
        onChanged?.invoke()
    }

    private fun dropEndedRests(at: Long) {
        rests.entries.removeAll { it.value.until <= at }
    }

    private fun stepUp(strong: Boolean): Boolean {
        val at = now()
        dropEndedRests(at)
        if (at - changedAt < 2500 || rests[level]?.hard == true) return false
        var next = level + 1
        while (next < LADDER.size && rests.containsKey(next)) {
            if (rests.getValue(next).hard || !strong) return false
            next++
        }
        if (next >= LADDER.size) return false
        setLevel(next, Trial(level, next, at, throughput(at)))
        startup = null
        return true
    }

    // Up to 16 threads, never onto or past a level the server refused.
    private fun startupLevel(at: Long): Int {
        dropEndedRests(at)
        if (rests[level]?.hard == true) return level
        var level = this.level
        while (level < 2 && rests[level + 1]?.hard != true) level++
        return level
    }

    fun delivered(bytes: Long) {
        val at = now()
        val last = buckets.lastOrNull()
        if (last != null && at - last.at < 250) {
            buckets[buckets.size - 1] = Bucket(last.at, last.bytes + bytes)
        } else {
            buckets.add(Bucket(at, bytes))
        }
        buckets.removeAll { at - it.at > 5000 }
        val trial = trial
        if (trial == null || at - trial.at < 10000) return
        this.trial = null
        if (trial.stalled || saturation(at) < .6 || trial.baseline <= 0) return
        if (throughput(at) < trial.baseline) {
            rests[trial.level] = Rest(at + 90000, false)
            setLevel(trial.from, null)
        }
    }

    /** Bytes arrived; safe from any thread. */
    fun activity() {
        activityAt = now()
    }

    fun demand(active: Int, limit: Int, queued: Int) {
        val saturated = active >= limit && queued > 0
        if (this.saturated == saturated) return
        val at = now()
        if (this.saturated) spans.add(Span(saturatedSince, at))
        this.saturated = saturated
        saturatedSince = at
        saturation(at)
    }

    fun stall(): Boolean {
        trial?.stalled = true
        return stepUp(true)
    }

    /** [cacheFull]: mpv's cache holds all it may, a limit that can sit below 15 s. */
    fun buffer(ahead: Double, playing: Boolean, cacheFull: (() -> Boolean)? = null): Boolean {
        val at = now()
        aheads.add(Ahead(at, ahead))
        aheads.removeAll { at - it.at > 1250 }
        val start = startup
        if (start != null && at >= start.until) {
            startup = null
        } else if (start != null &&
            at - changedAt >= 2500 &&
            (ahead >= 15 || cacheFull?.invoke() == true)
        ) {
            if (level > start.base) setLevel(level - 1, null)
            if (level <= start.base) startup = null
        }
        val earlier = aheads.firstOrNull { at - it.at >= 1000 }
        val pressed = playing &&
            at - activityAt < 1500 &&
            ahead < 6 &&
            earlier != null &&
            ahead <= earlier.seconds + .05
        if (!pressed) {
            pressureSince = 0
            return false
        }
        if (pressureSince == 0L) {
            pressureSince = at
            return false
        }
        if (at - pressureSince < 1000) return false
        pressureSince = 0
        return stepUp(false)
    }

    fun slow(): Boolean = saturation(now()) >= .6 && stepUp(false)

    fun pushback() {
        rests[level] = Rest(now() + 180000, true)
        if (level > 0) setLevel(level - 1, null)
    }

    open fun newSession() {
        val at = now()
        aheads.clear()
        pressureSince = 0
        trial = null
        buckets.clear()
        spans.clear()
        if (saturated) saturatedSince = at
        val base = startup?.base ?: level
        val target = startupLevel(at)
        if (target > level) setLevel(target, null)
        startup = if (level > base) Startup(base, at + 30000) else null
    }
}
