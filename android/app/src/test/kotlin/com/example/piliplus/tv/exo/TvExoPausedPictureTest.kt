package com.example.piliplus.tv.exo

import android.content.Context
import android.content.ContextWrapper
import android.graphics.SurfaceTexture
import android.os.Handler
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionParameters
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.analytics.PlayerId
import androidx.media3.exoplayer.source.SampleQueue
import androidx.media3.exoplayer.upstream.DefaultAllocator
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.lang.reflect.Proxy

/**
 * `M20.10`: a paused video comes back from another app on its own picture,
 * and stays where it is. Here the app's own engine takes surfaces away and
 * back, with a player that drops the seeks Media3 1.11.1 drops
 * (`ExoPlayerImplInternal.seekToInternal`). What's in the buffer is asked of
 * Media3's own sample queue.
 */
class TvExoPausedPictureTest {
    private val surface = Surface(null as SurfaceTexture?)

    /** What the player was asked, a seek it dropped left out, and what Dart got. */
    private val calls = ArrayList<String>()
    private val sent = ArrayList<Pair<Any?, Any?>>()

    /** Where the player is, in µs as Media3 keeps it, and how it stands. */
    private var positionUs = 4_587_400L
    private var state = Player.STATE_READY
    private var play = false
    private var tracks = TrackSelectionParameters.DEFAULT

    @Test
    fun everyPausedReturnStartsTheDecoderAgainAndKeepsThePosition() {
        for (phone in listOf(true, false)) {
            positionUs = 4_587_400
            val engine = engine(phone)
            repeat(10) {
                assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(engine))
                assertEquals(4_587_000L, positionUs)
            }
        }
    }

    @Test
    fun aVideoPausedAtItsStartReturnsToIt() {
        positionUs = 0
        assertEquals(listOf("seek 1", "seek 0", "surface"), returned(engine(phone = true)))
    }

    @Test
    fun dartHearsOfNoStepOnTheWay() {
        val engine = engine(phone = true)
        sent.clear()
        returned(engine)
        assertEquals(listOf<Pair<Any?, Any?>>("state" to Player.STATE_BUFFERING, "position" to 4587L), sent)
    }

    /**
     * A phone whose decoder went with the surface, with the sound playing on
     * (后台播放). The app reads the player's own position, which only moves
     * every 10 ms, so a single seek there found the player still at it.
     */
    @Test
    fun aVideoThatPlaysOnReturnsToItsPictureToo() {
        play = true
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(engine(phone = true)))
        // The TV keeps its wait for a keyframe (`M17.6` decision 3).
        state = Player.STATE_READY
        assertEquals(listOf("surface"), returned(engine(phone = false)))
    }

    /**
     * `M20.25`: a phone whose decoder stays alive on `PlaceholderSurface`
     * skips the rebind seek while playing (so audio never stops), and keeps
     * `M20.10`'s exact paused-return seek behavior.
     */
    @Test
    fun aPhoneOnPlaceholderSurfaceSkipsPlayingSeekAndKeepsPausedRules() {
        play = true
        val engine = engine(phone = true)
        val surfaces = field(engine, "surfaceState") as TvExoSurfaceState<*>
        surfaces.detached = false
        surfaces.placeholder = true
        assertEquals(listOf("surface"), returned(engine))

        // Paused with no frame drawn yet: next frame is the paused one.
        play = false
        surfaces.drawnStill = false
        assertEquals(listOf("surface"), returned(engine))

        // Paused after a frame was drawn: exact M20.10 rebind seek.
        surfaces.drawnStill = true
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(engine))

        // Fallback when both detached and placeholder are false: playing seeks on phone.
        play = true
        surfaces.placeholder = false
        state = Player.STATE_READY
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(engine))
    }

    /**
     * `M17.6` decision 3: on the TV (`keepDecoder == false`), both
     * `shouldUsePlaceholderSurface` and `shouldUseDetachedSurface` stay false.
     */
    @Test
    fun tvNeverUsesPlaceholderOrDetachedSurface() {
        val engine = engine(phone = false)
        val surfaces = field(engine, "surfaceState") as TvExoSurfaceState<*>
        surfaces.placeholder = true
        surfaces.detached = true
        val rendererClass = engine.javaClass.declaredClasses.first { it.simpleName == "PlaneVideoRenderer" }
        val builder = androidx.media3.exoplayer.video.MediaCodecVideoRenderer.Builder(
            object : ContextWrapper(null) {
                override fun getPackageName() = "test"
                override fun getApplicationContext(): Context = this
            },
        )
            // Its forecaster needs a `Range`, which does nothing here (same as TvExoDecoderRateTest).
            .experimentalSetLateThresholdToDropDecoderInputUs(C.TIME_UNSET)
        val renderer = rendererClass.getDeclaredConstructor(
            TvExoEngine::class.java,
            androidx.media3.exoplayer.video.MediaCodecVideoRenderer.Builder::class.java,
        ).apply { isAccessible = true }.newInstance(engine, builder)
        val codecInfo = androidx.media3.exoplayer.mediacodec.MediaCodecInfo.newInstance(
            "c2.android.avc.decoder",
            MimeTypes.VIDEO_H264,
            MimeTypes.VIDEO_H264,
            null,
            false,
            false,
            false,
            false,
            false,
        )
        val usePlaceholder = rendererClass.getDeclaredMethod(
            "shouldUsePlaceholderSurface",
            androidx.media3.exoplayer.mediacodec.MediaCodecInfo::class.java,
        ).apply { isAccessible = true }
        val useDetached = rendererClass.getDeclaredMethod(
            "shouldUseDetachedSurface",
            androidx.media3.exoplayer.mediacodec.MediaCodecInfo::class.java,
        ).apply { isAccessible = true }

        assertFalse(usePlaceholder.invoke(renderer, codecInfo) as Boolean)
        assertFalse(surfaces.placeholder)
        assertFalse(useDetached.invoke(renderer, codecInfo) as Boolean)
        assertFalse(surfaces.detached)
    }

    /**
     * The player moves on between the app's reading and the seek, by a step of
     * 10 ms, or more just after a play, which the app's reading waits for.
     */
    @Test
    fun wherePlaybackHasGotToTheSeekStillRuns() {
        play = true
        for (ms in 0L..30L) {
            state = Player.STATE_READY
            positionUs = 4_587_400
            val asked = returned(engine(phone = true), behindMs = ms)
            assertTrue("$ms ms on: $asked", asked.any { it.startsWith("seek") })
            assertEquals("$ms ms on", 4_587 - ms, positionUs / 1000)
        }
    }

    /**
     * 后台播放 off: the app pauses the video as it goes, and its play can
     * come just after the new surface. The TV must not seek there: it would
     * load again all it has buffered.
     */
    @Test
    fun theAppsOwnPauseReturnsAsAVideoThatPlays() {
        val tv = engine(phone = false)
        repeat(3) {
            tv.play()
            tv.playsOnReturn()
            tv.pause()
            assertEquals(listOf("surface"), returned(tv))
        }
        // The play is over by the next pause, which is the user's.
        tv.play()
        tv.pause()
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(tv))
    }

    // It stands still until the play, so a phone's seek takes the step.
    @Test
    fun aPhoneSeeksAfterTheAppsOwnPauseToo() {
        val phone = engine(phone = true)
        phone.playsOnReturn()
        phone.pause()
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(phone))
    }

    // It plays, but stands still: its seek was dropped like a paused one's.
    @Test
    fun aVideoThatWaitsForDataStepsToo() {
        play = true
        state = Player.STATE_BUFFERING
        assertEquals(listOf("seek 4588", "seek 4587", "surface"), returned(engine(phone = true)))
    }

    @Test
    fun audioOnlyAndAnEndedVideoAreLeftAlone() {
        state = Player.STATE_ENDED
        assertEquals(listOf("surface"), returned(engine(phone = true)))
        state = Player.STATE_READY
        tracks = tracks.buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, true).build()
        assertEquals(listOf("surface"), returned(engine(phone = true)))
    }

    /** A step that finds its place in the buffer needs no download. */
    @Test
    fun theStepFindsItsSoundInTheBuffer() {
        assertEquals(emptyList<Long>(), missedAt(TvExoLoadControl().getBackBufferDurationUs(PlayerId.UNSET)))
        // With nothing kept, as before, it doesn't always.
        assertTrue(missedAt(keptUs = 0).isNotEmpty())
    }

    /**
     * A video that plays goes on by a step of 10 ms, 30 at 3x, if one falls
     * between the app's reading and the seek.
     */
    @Test
    fun theStepOfAVideoThatPlaysFindsItsSoundToo() {
        val kept = TvExoLoadControl().getBackBufferDurationUs(PlayerId.UNSET)
        for (ms in 0L..30L) assertEquals("$ms ms on", emptyList<Long>(), missedAt(kept, ms * 1000))
    }

    @Test
    fun theStepFindsAVideoPausedOnItsKeyframe() {
        // After a seek to 1:00, where the video's index has a keyframe.
        val video = queue(MimeTypes.VIDEO_H264, List(200) { 60_000_000L + it * 40_000 }) { it % 125 == 0 }
        val kept = TvExoLoadControl().getBackBufferDurationUs(PlayerId.UNSET)
        assertTrue(steps(video, atUs = 60_000_000, keptUs = kept))
        // A step back would have downloaded all of it again.
        assertFalse(video.seekTo(59_999_000, false))
    }

    /**
     * How far into one of the sound's frames, in µs, a video's step misses the
     * buffer. It has played [onUs] further since the app read where it was.
     */
    private fun missedAt(keptUs: Long, onUs: Long = 0): List<Long> = (0L until AAC_FRAME_US step 100).filter { into ->
        val sound = queue(MimeTypes.AUDIO_AAC, List(100) { it * AAC_FRAME_US }) { true }
        !steps(sound, 50 * AAC_FRAME_US + into, keptUs, onUs)
    }

    /** Whether [atUs]'s way back to its picture stays in [queue], as Media3 goes about it. */
    private fun steps(queue: SampleQueue, atUs: Long, keptUs: Long, onUs: Long = 0): Boolean {
        // Played up to there, on a phone.
        queue.seekTo(atUs + onUs, false)
        queue.discardTo(atUs + onUs - keptUs, /* toKeyframe= */ true, /* stopAtReadPosition= */ true)
        return TvExoRules.rebindSeeks(atUs / 1000).all { ms ->
            val found = queue.seekTo(ms * 1000, false)
            queue.discardTo(ms * 1000 - keptUs, true, true)
            found
        }
    }

    private fun queue(mime: String, timesUs: List<Long>, isKeyframe: (Int) -> Boolean) =
        SampleQueue.createWithoutDrm(DefaultAllocator(true, 1024)).apply {
            format(Format.Builder().setSampleMimeType(mime).build())
            timesUs.forEachIndexed { i, at ->
                sampleData({ _, _, length -> length }, 1, false)
                sampleMetadata(at, if (isKeyframe(i)) C.BUFFER_FLAG_KEY_FRAME else 0, 1, 0, null)
            }
        }

    /** Home and back: what the player was asked for the new surface. */
    private fun returned(engine: TvExoEngine, behindMs: Long = 0): List<String> {
        engine.lose(surface, others = false)
        calls.clear()
        this.behindMs = behindMs
        engine.bind(surface)
        return calls.toList()
    }

    /**
     * How far the position the app reads is behind the player's own. Never
     * ahead: Media3 doesn't reckon on from the last one (`getCurrentPosition`).
     */
    private var behindMs = 0L

    /** The app's engine with a video open on a surface. */
    private fun engine(phone: Boolean): TvExoEngine {
        val context = object : ContextWrapper(null) {
            override fun getPackageName() = "test"
            override fun getApplicationContext(): Context = this
        }
        val main = Handler()
        val engine = TvExoEngine(context, main, TvExoCodecProbe(context, main)) { event, args ->
            when (event) {
                "state" -> sent.add(event to args["state"])
                "position" -> sent.add(event to args["pos"])
            }
        }
        val listener = field(engine, "listener") as Player.Listener
        val player = Proxy.newProxyInstance(javaClass.classLoader, arrayOf(ExoPlayer::class.java)) { _, method, args ->
            when (method.name) {
                "getPlaybackState" -> state
                "getPlayWhenReady" -> play
                "isPlaying" -> play && state == Player.STATE_READY
                "play", "pause" -> run { play = method.name == "play" }
                "getCurrentPosition" -> positionUs / 1000 - behindMs
                "getBufferedPosition", "getDuration" -> 200_000L
                "isLoading", "isCurrentMediaItemLive" -> false
                "getTrackSelectionParameters" -> tracks
                "getVideoDecoderCounters" -> null
                "seekTo" -> {
                    val to = args[0] as Long
                    if (to != positionUs / 1000 || state == Player.STATE_ENDED) {
                        calls.add("seek $to")
                        positionUs = to * 1000
                    }
                    if (state == Player.STATE_READY) {
                        state = Player.STATE_BUFFERING
                        listener.onPlaybackStateChanged(state)
                    }
                }
                "setVideoSurface" -> calls.add("surface").let { }
                // By the next Home, a paused return has loaded.
                "clearVideoSurface" -> if (state == Player.STATE_BUFFERING && !play) state = Player.STATE_READY
                else -> error("the engine asked the player for ${method.name}")
            }
        }
        setField(engine, "player", player)
        val surfaces = field(engine, "surfaceState") as TvExoSurfaceState<*>
        setField(engine, "keepDecoder", phone)
        engine.bind(surface)
        surfaces.onOpen()
        return engine
    }

    private fun field(target: Any, name: String): Any? =
        target.javaClass.getDeclaredField(name).apply { isAccessible = true }.get(target)

    private fun setField(target: Any, name: String, value: Any?) =
        target.javaClass.getDeclaredField(name).apply { isAccessible = true }.set(target, value)

    private companion object {
        /** 1,024 samples at 48 kHz. */
        const val AAC_FRAME_US = 21_333L
    }
}
