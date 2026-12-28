package com.example.piliplus.tv.exo

/**
 * What [TvExoEngine] knows of the surface it draws into (split out in
 * `M20.10`): the surface, and what a lost one leaves for the next. It holds
 * flags only; the engine makes the player's calls and hands in the player's
 * state as it reads it after them. [S] is `Surface`, or anything in a test.
 *
 * All of it is the main thread's but [detached], [placeholder], and [drawnStill].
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
     * decoder falls back to [placeholder] where allowed (`M20.25`) or goes
     * with the surface as on the TV. Written on the playback thread.
     */
    @Volatile
    var detached = false

    /**
     * Whether the video renderer's codec keeps running on Media3's
     * `PlaceholderSurface` when [detached] isn't used (`M20.25`, phones and
     * tablets only). Always false on the TV (`M17.6` decision 3). Written on
     * the playback thread.
     */
    @Volatile
    var placeholder = false

    /** Whether the decoder stayed alive across a lost surface. */
    val keptSurface: Boolean
        get() = detached || placeholder

    /**
     * Whether the decoder has drawn a frame since the video last played,
     * opened or was sought. Then its next one is past the picture that belongs
     * there, and each new surface shows the next one at once (`M20.10`).
     * Written on the playback thread.
     */
    @Volatile
    var drawnStill = false

    /**
     * The video is paused only while the app is away (后台播放 off), and the
     * app plays it on when it's back. That play comes before the new surface
     * or about 20 ms after it, so [onBound] takes the video as playing either
     * way: a paused one's seek would have the TV load again all it has
     * buffered (`M20.10`). Set before that pause, and over at the play.
     */
    var playsOnReturn = false

    /** The last surface went with no other to take over. */
    private var surfaceLost = false
    private var lostWhileOpen = false

    /** The open media has had a surface, so its decoder has read on from the start. */
    private var hadSurface = false

    /**
     * A new media opens. It decodes from its own start's keyframe: no seek on
     * its first surface (`M20.8`).
     */
    fun onOpen() {
        lostWhileOpen = false
        surfaceLost = false
        playsOnReturn = false
        hadSurface = bound != null
    }

    /** The open ended: a stop or a release. */
    fun onClosed() {
        lostWhileOpen = false
        detached = false
        placeholder = false
    }

    /**
     * The player gets the new [bound] surface; [playerState] is its state,
     * null with no player. A video that plays on asks for a seek only when
     * the last surface was lost, a [paused] one on any surface after its
     * first ([TvExoRules.seekOnRebind]). One that [playsOnReturn] plays on.
     */
    fun onBound(keepDecoder: Boolean, picture: Boolean, playerState: Int?, paused: Boolean): Return {
        val afterLoss = lostWhileOpen
        lostWhileOpen = false
        val still = paused && !playsOnReturn
        val seek = hadSurface && (surfaceLost || still) &&
            TvExoRules.seekOnRebind(keepDecoder, keptSurface, picture, playerState, still, drawnStill)
        surfaceLost = false
        hadSurface = true
        return Return(afterLoss, seek)
    }

    /**
     * The player let the [bound] surface go, since it's going away; [others]
     * says whether another is left to take over, and then nothing was lost.
     */
    fun onLost(others: Boolean, playerState: Int?) {
        bound = null
        surfaceLost = !others
        if (!others && loaded(playerState)) lostWhileOpen = true
    }

    /** The activity is going, and its layer with it ([TvExoSurfaceSink.drop]). */
    fun onDrop(playerState: Int?) {
        if (loaded(playerState)) lostWhileOpen = true
    }

    private fun loaded(playerState: Int?) = playerState != null && playerState != TvExoRules.STATE_IDLE
}
