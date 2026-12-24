package com.example.piliplus.tv.exo

/**
 * What [TvExoEngine] knows of the surface it draws into (split out in
 * `M20.10`): the surface, and what a lost one leaves for the next. It holds
 * flags only; the engine makes the player's calls and hands in the player's
 * state as it reads it after them. [S] is `Surface`, or anything in a test.
 *
 * All of it is the main thread's but [detached].
 */
class TvExoSurfaceState<S : Any> {
    /** What a new surface finds: see [onBound]. */
    data class Return(
        /** Something was open when the last surface went. */
        val afterLoss: Boolean,
        /** The engine should seek to where the video plays. */
        val seek: Boolean,
    )

    /**
     * The surface the player draws into, from [TvExoSurfaceHost]. The engine
     * sets it before the player takes a surface, and clears it after the
     * player let one go ([onLost] does so for a lost one).
     */
    var bound: S? = null

    /**
     * Whether the video renderer's codec keeps running on a detached surface,
     * as it answered at the codec's start. Many phones' decoders can't
     * (`feature-detached-surface` 0 on `<phone>`, `M20.8`), and then the
     * decoder goes with the surface as on the TV. Written on the playback
     * thread.
     */
    @Volatile
    var detached = false

    /**
     * A video's surface went while its decoder couldn't stay, so the next
     * bind seeks to where it plays ([TvExoEngine.bind], `M20.8`).
     */
    private var surfaceLost = false
    private var lostWhileOpen = false

    /**
     * A new media opens. It decodes from its own start's keyframe: no seek on
     * the next bind (`M20.8`).
     */
    fun onOpen() {
        lostWhileOpen = false
        surfaceLost = false
    }

    /** The open ended: a stop or a release. */
    fun onClosed() {
        lostWhileOpen = false
    }

    /**
     * The player has the new [bound] surface; [playerState] is its state, null
     * with no player. A phone's video whose decoder went with the last surface
     * asks for a seek ([TvExoRules.seekOnRebind]), once.
     */
    fun onBound(keepDecoder: Boolean, live: Boolean, playerState: Int?): Return {
        val afterLoss = lostWhileOpen
        lostWhileOpen = false
        val seek = surfaceLost && TvExoRules.seekOnRebind(keepDecoder, detached, live, playerState)
        surfaceLost = false
        return Return(afterLoss, seek)
    }

    /**
     * The player let the [bound] surface go, since it's going away; [others]
     * says whether another is left to take over, and then nothing was lost.
     */
    fun onLost(others: Boolean, keepDecoder: Boolean, live: Boolean, playerState: Int?) {
        bound = null
        surfaceLost = !others && TvExoRules.seekOnRebind(keepDecoder, detached, live, playerState)
        if (!others && loaded(playerState)) lostWhileOpen = true
    }

    /** The activity is going, and its layer with it ([TvExoSurfaceSink.drop]). */
    fun onDrop(playerState: Int?) {
        if (loaded(playerState)) lostWhileOpen = true
    }

    private fun loaded(playerState: Int?) = playerState != null && playerState != TvExoRules.STATE_IDLE
}
