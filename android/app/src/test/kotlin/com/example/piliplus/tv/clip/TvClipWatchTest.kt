package com.example.piliplus.tv.clip

import com.example.piliplus.tv.clip.TvClipWatch.Says
import org.junit.Assert.assertEquals
import org.junit.Test

/** The watch on a clip's codecs (`M20.16`). */
class TvClipWatchTest {
    private var beat = 0
    private var waiting = false
    private val watch = TvClipWatch({ beat }, { waiting })

    private fun ticks(n: Int) = List(n) { watch.tick() }

    @Test
    fun `codecs that work are left alone, slow ones too`() {
        repeat(20) {
            beat++
            assertEquals(List(9) { Says.GO_ON }, ticks(9))
        }
    }

    @Test
    fun `10 s without a move is the end, and 3 more give it up`() {
        beat = 5
        assertEquals(List(10) { Says.GO_ON }, ticks(10))
        assertEquals(Says.STOP, watch.tick())
        // It isn't asked again, whatever moves now.
        beat++
        assertEquals(listOf(Says.GO_ON, Says.GO_ON, Says.GIVE_UP, Says.GIVE_UP), ticks(4))
    }

    @Test
    fun `the network has time limits of its own`() {
        waiting = true
        assertEquals(List(60) { Says.GO_ON }, ticks(60))
        waiting = false
        assertEquals(List(9) { Says.GO_ON } + Says.STOP, ticks(10))
    }
}
