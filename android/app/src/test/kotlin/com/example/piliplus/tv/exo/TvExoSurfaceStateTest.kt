package com.example.piliplus.tv.exo

import androidx.media3.common.Player
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

/**
 * The surface's flags in [TvExoSurfaceState] (`M20.10`), driven in the order
 * [TvExoEngine]'s `bind`, `lose` and `drop` call them. A plain object stands
 * for the surface, and the player's state is what the engine would read.
 */
class TvExoSurfaceStateTest {
    private val state = TvExoSurfaceState<Any>()
    private val first = Any()
    private val second = Any()

    private val idle = Player.STATE_IDLE
    private val buffering = Player.STATE_BUFFERING
    private val ready = Player.STATE_READY
    private val ended = Player.STATE_ENDED

    private fun bind(surface: Any, player: Int?, phone: Boolean = true, live: Boolean = false) =
        state.run {
            bound = surface
            onBound(phone, live, player)
        }

    private fun lose(player: Int?, others: Boolean = false, phone: Boolean = true, live: Boolean = false) =
        state.onLost(others, phone, live, player)

    private fun drop(player: Int?) = state.run {
        onDrop(player)
        bound = null
    }

    private fun back(afterLoss: Boolean, seek: Boolean) = TvExoSurfaceState.Return(afterLoss, seek)

    /** A phone playing a video on its first surface. */
    private fun opened() {
        assertEquals(back(afterLoss = false, seek = false), bind(first, idle))
        state.onOpen()
    }

    @Test
    fun theStateConstantsAreMedia3s() {
        assertEquals(idle, TvExoRules.STATE_IDLE)
        assertEquals(buffering, TvExoRules.STATE_BUFFERING)
        assertEquals(ready, TvExoRules.STATE_READY)
    }

    @Test
    fun homeAndBackSeeksOncePlayingOrPaused() {
        // The flags don't know whether the video plays: a playing and a
        // paused one are both ready, so both ask for the seek. Media3 then
        // drops the paused one's (`M20.10`), which no flag here shows.
        opened()
        lose(ready)
        assertNull(state.bound)
        assertEquals(back(afterLoss = true, seek = true), bind(second, ready))
        assertSame(second, state.bound)
        // Used up: the next surface with no loss before it does nothing.
        assertEquals(back(afterLoss = false, seek = false), bind(first, ready))
        // A video that waits for data when Home is pressed is the same.
        lose(buffering)
        assertEquals(back(afterLoss = true, seek = true), bind(second, ready))
    }

    @Test
    fun aDecoderOnADetachedSurfaceNeedsNoSeek() {
        opened()
        state.detached = true
        lose(ready)
        // Dart still hears of the loss, for a link past its deadline.
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready))
    }

    @Test
    fun aDecoderThatDetachesOnlyMeanwhileIsReadAtTheBindToo() {
        opened()
        lose(ready)
        state.detached = true
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready))
    }

    @Test
    fun aSecondSurfaceTakesOverWithNoLoss() {
        // A route change: two for a moment, and the older one goes last.
        opened()
        assertEquals(back(afterLoss = false, seek = false), bind(second, ready))
        assertSame(second, state.bound)
        // The one in use goes with the other left: that one is bound at once.
        lose(ready, others = true)
        assertNull(state.bound)
        assertEquals(back(afterLoss = false, seek = false), bind(first, ready))
    }

    @Test
    fun anOpenInTheBackgroundStartsAfresh() {
        // The next video of a list while the app is behind another one: it
        // starts from its own keyframe, and nothing of it was lost.
        opened()
        lose(ready)
        state.onOpen()
        assertEquals(back(afterLoss = false, seek = false), bind(second, buffering))
    }

    @Test
    fun aStopInTheBackgroundLosesNothing() {
        opened()
        lose(ready)
        state.onClosed()
        assertEquals(back(afterLoss = false, seek = false), bind(second, idle))
    }

    @Test
    fun nothingLoadedLosesNothing() {
        bind(first, null)
        lose(null)
        assertEquals(back(afterLoss = false, seek = false), bind(second, null))
        lose(idle)
        assertEquals(back(afterLoss = false, seek = false), bind(first, idle))
    }

    @Test
    fun aLiveRoomTheTvAndAnEndedVideoLoseTheSurfaceButDontSeek() {
        opened()
        lose(ready, live = true)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready, live = true))
        lose(ready, phone = false)
        assertEquals(back(afterLoss = true, seek = false), bind(first, ready, phone = false))
        lose(ended)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ended))
    }

    @Test
    fun aDroppedLayerIsALossWithNoSeek() {
        // The activity is re-created with its surface still there.
        opened()
        drop(ready)
        assertNull(state.bound)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready))
        // Its surface went first, as Home does: the seek stands.
        lose(ready)
        drop(ready)
        assertEquals(back(afterLoss = true, seek = true), bind(first, ready))
        // With nothing loaded, nothing is lost.
        drop(idle)
        drop(null)
        assertEquals(back(afterLoss = false, seek = false), bind(second, idle))
    }
}
