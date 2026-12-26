package com.example.piliplus.tv.ripper

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The thread ripper's automatic concurrency in Kotlin (docs/tv/PLAN.md,
 * M18.5): upstream's traces in test/fixtures/ripper_auto.json and the cases
 * ported from the Dart ripper tests removed in M18.7.
 */
class TvRipperAutoTest {
    @Test
    fun automaticConcurrencyMatchesUpstream() {
        for (scenario in TvRipperFixtures.read("ripper_auto.json").asList().map { it.asMap() }) {
            var now = 5000L
            val auto = TvRipperAuto { now }
            for (step in scenario["steps"].asList().map { it.asMap() }) {
                now = step["at"].asLong()
                val args = step["args"].asList()
                when (val op = step["op"] as String) {
                    "demand" -> auto.demand(args[0].asInt(), args[1].asInt(), args[2].asInt())
                    "activity" -> auto.activity()
                    "delivered" -> auto.delivered(args[0].asLong())
                    "stall" -> auto.stall()
                    "pushback" -> auto.pushback()
                    "newSession" -> auto.newSession()
                    "buffer" -> auto.buffer(args[0].asDouble(), args[1] as Boolean)
                    else -> error("unknown op $op")
                }
                assertEquals("${scenario["name"]}: ${step["op"]} at $now", step["threads"].asInt(), auto.threads)
            }
        }
    }

    @Test
    fun aFullMpvCacheBelow15SecondsAlsoEndsTheStart() {
        var now = 5000L
        var asked = 0
        val auto = TvRipperAuto { now }
        val full = {
            asked++
            true
        }
        auto.newSession()
        assertEquals(16, auto.threads)
        now += 2000
        auto.buffer(4.0, true, full)
        assertEquals(16 to 0, auto.threads to asked)
        now += 600
        auto.buffer(4.0, true) { false }
        assertEquals(16, auto.threads)
        auto.buffer(4.0, true, full)
        assertEquals(12 to 1, auto.threads to asked)
        now += 2500
        auto.buffer(4.0, true, full)
        assertEquals(8 to 2, auto.threads to asked)
        now += 2500
        auto.buffer(4.0, true, full)
        assertEquals(8 to 2, auto.threads to asked)
    }

    @Test
    fun aLevelChangeTellsTheEngine() {
        var now = 5000L
        var changes = 0
        val auto = TvRipperAuto { now }
        auto.onChanged = { changes++ }
        auto.newSession()
        assertEquals(1, changes)
        now += 3000
        auto.pushback()
        assertEquals(2, changes)
        assertEquals(12, auto.threads)
    }
}
