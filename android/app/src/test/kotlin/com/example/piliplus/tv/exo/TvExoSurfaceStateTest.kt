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

    private fun bind(
        surface: Any,
        player: Int?,
        phone: Boolean = true,
        picture: Boolean = true,
        paused: Boolean = false,
    ) = state.run {
        bound = surface
        onBound(phone, picture, player, paused)
    }

    private fun lose(player: Int?, others: Boolean = false) = state.onLost(others, player)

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
    fun homeAndBackSeeksOnceWhilePlaying() {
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
    fun everyPausedReturnSeeksOnThePhoneAndTheTv() {
        for (phone in listOf(true, false)) {
            opened()
            repeat(10) {
                lose(ready)
                assertEquals(back(afterLoss = true, seek = true), bind(second, ready, phone, paused = true))
            }
            // Played on meanwhile, from the media controls: the TV waits for
            // the next keyframe as before, a phone seeks.
            lose(ready)
            assertEquals(back(afterLoss = true, seek = phone), bind(first, ready, phone))
        }
    }

    @Test
    fun aVideoTheAppPausedWhileAwayReturnsAsOneThatPlays() {
        for (phone in listOf(true, false)) {
            opened()
            state.playsOnReturn = true
            lose(ready)
            assertEquals(back(afterLoss = true, seek = phone), bind(second, ready, phone, paused = true))
        }
        // Where the decoder stayed, not even once it has drawn a frame.
        opened()
        state.detached = true
        state.drawnStill = true
        state.playsOnReturn = true
        lose(ready)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready, paused = true))
        // Another video opens meanwhile: the pause was the last one's.
        state.onOpen()
        lose(ready)
        assertEquals(back(afterLoss = true, seek = true), bind(first, ready, paused = true))
    }

    @Test
    fun aPausedVideoSeeksOnASurfaceThatTookOverOrCameBackAfterADrop() {
        opened()
        lose(ready, others = true)
        assertEquals(back(afterLoss = false, seek = true), bind(second, ready, paused = true))
        // With the first still there, the decoder's next frame shows on it.
        assertEquals(back(afterLoss = false, seek = true), bind(first, ready, paused = true))
        drop(ready)
        assertEquals(back(afterLoss = true, seek = true), bind(second, ready, paused = true))
    }

    @Test
    fun aPausedVideoOpenedInTheBackgroundStartsAtItsOwnFrame() {
        opened()
        lose(ready)
        state.onOpen()
        assertEquals(back(afterLoss = false, seek = false), bind(second, ready, paused = true))
        lose(ready)
        assertEquals(back(afterLoss = true, seek = true), bind(second, ready, paused = true))
    }

    @Test
    fun aDecoderThatStayedSeeksOnlyOnceItHasDrawnAPausedFrame() {
        opened()
        state.detached = true
        // Paused, then Home: its next frame is the one that belongs there.
        lose(ready)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready, paused = true))
        // The renderer drew it, so from here on the next one is past it.
        state.drawnStill = true
        repeat(9) {
            lose(ready)
            assertEquals(back(afterLoss = true, seek = true), bind(second, ready, paused = true))
        }
        lose(ready)
        assertEquals(back(afterLoss = true, seek = false), bind(second, ready))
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
        for (paused in listOf(false, true)) {
            lose(ready)
            assertEquals(back(afterLoss = true, seek = false), bind(second, ready, picture = false, paused = paused))
            lose(ended)
            assertEquals(back(afterLoss = true, seek = false), bind(second, ended, paused = paused))
        }
        // The TV while it plays: `M17.6` decision 3.
        lose(ready)
        assertEquals(back(afterLoss = true, seek = false), bind(first, ready, phone = false))
    }

    @Test
    fun aDroppedLayerIsALossWithNoSeekWhilePlaying() {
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
