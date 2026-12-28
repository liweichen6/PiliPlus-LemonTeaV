package com.example.piliplus.tv.exo

import android.content.Context
import android.media.MediaFormat
import android.net.Uri
import android.os.Handler
import android.os.SystemClock
import android.util.Log
import android.view.Surface
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.common.Tracks
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.datasource.HttpDataSource
import androidx.media3.datasource.TransferListener
import androidx.media3.exoplayer.DecoderCounters
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlaybackException
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.RendererCapabilities
import androidx.media3.exoplayer.Renderer
import androidx.media3.exoplayer.analytics.AnalyticsListener
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.AudioTrackAudioOutputProvider
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.hls.playlist.DefaultHlsPlaylistParserFactory
import androidx.media3.exoplayer.hls.playlist.HlsMediaPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsMultivariantPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsPlaylistParserFactory
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.MergingMediaSource
import androidx.media3.exoplayer.source.ProgressiveMediaSource
import androidx.media3.exoplayer.upstream.ParsingLoadable
import androidx.media3.exoplayer.video.MediaCodecVideoRenderer
import androidx.media3.exoplayer.video.VideoRendererEventListener
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.ExtractorsFactory
import com.example.piliplus.tv.TvBridge
import com.example.piliplus.tv.ripper.TvRipperBridge

/**
 * The Media3 player behind [TvExoPlayer] (split out in `M21.3`, `S5`): the
 * player, its renderers, its data sources and loading, and the events it
 * sends to Dart through [send], which adds the open's generation. It draws
 * into the surfaces [TvExoSurfaceHost] hands it, as its [TvExoSurfaceSink],
 * and asks [probe] what the decoders declare.
 *
 * The settings are M17.2's (docs/tv/archive/M17_MEDIA3_STUDY.md): Media3's default
 * codec selector; no decoder fallback; no placeholder or detached surface on
 * the TV, so the decoder is released with the surface (`M17.6` decision 3),
 * while phones and tablets may keep it alive (`M20.5`, `M20.25`); audio focus
 * and the wake lock left with Dart; no frame-rate request; no tunneling.
 */
@OptIn(UnstableApi::class)
class TvExoEngine(
    private val context: Context,
    private val main: Handler,
    private val probe: TvExoCodecProbe,
    private val send: (String, Map<String, Any?>) -> Unit,
) : TvExoSurfaceSink {
    /**
     * What Dart sends with an open: `video` and an optional `audio` for a
     * video's two tracks, or a live room's single URL; Dart's resolved buffer
     * caps for this kind of media; whether 听视频 has the picture off, for a
     * retry of the same media (`M27.9`); Dart's 倍速 (`M27.21`); and the open's
     * generation.
     */
    data class Open(
        val video: String,
        val audio: String?,
        val live: Boolean,
        val hls: Boolean,
        val maxPixels: Int,
        val tryAnyway: Boolean,
        val bufferBytes: Long,
        val bufferMs: Long,
        val headers: Map<String, String>,
        val startMs: Long,
        val play: Boolean,
        val videoOff: Boolean,
        val rate: Float,
        val gen: Int,
    )

    /** The log of `M20.10`, `M20.11`, `M20.12`, `M20.17` and `M27.18`, in a dev build only. */
    private val notes = TvExoNotes(TvBridge.isDevPackage(context.packageName))

    private var player: ExoPlayer? = null
    private var loadControl: TvExoLoadControl? = null
    // Each player gets its own (`create`): a release that times out leaves
    // the old playback thread running its processors, which would otherwise
    // be reset under the next player (`V25`, M19.8).
    private var loudness = TvExoLoudnessProcessor()
    private var dynamic = TvExoDynamicNormalizer()

    private var live = false
    private var usingRipper = false
    @Volatile
    private var lastSeekAt = 0L
    private var openedAt = 0L
    private var videoDecoder: String? = null
    private var audioDecoder: String? = null
    private var dropped = 0
    private var lastPosition = longArrayOf(-1, -1, -1)
    private var rateAt = 0L
    private var rateFrames = -1

    /** Logs a picture that stands still while the video plays (`M19.4`). */
    private val frameWatch = TvExoFrameWatch()

    /** While [asOne] runs. */
    private var inOne = false
    private var rateSpeed = 1f

    /** 倍速, between Dart and [player], whose sound is [speedSink]'s. */
    private val speedPick = TvExoSpeedPick { asked, speed ->
        Log.i(TAG, "speed $asked refused, playing at $speed")
        send("rateRefused", mapOf("asked" to asked.toDouble(), "rate" to speed.toDouble()))
    }
    private var speedSink: TvExoSpeedSink? = null

    /** Pixels a video may have; 0 for no limit. Read on the playback thread. */
    @Volatile
    private var maxPixels = 0

    /**
     * 仍要尝试 (M17.10): for this open only, a stream that Media3 finds past
     * its decoder's declared capabilities is tried once instead of refused.
     * Never for Dolby Vision, and never for a stream with no decoder at all.
     */
    @Volatile
    private var tryAnyway = false

    /**
     * Phones and tablets (`M20.5`, `M20.25`, the review's `S7`): a lost
     * surface keeps the decoder on Media3's detached surface where the codec
     * can (API 35 and up), or else on Media3's `PlaceholderSurface` where
     * allowed, so playing returns keep audio continuous and the picture is
     * back at once after Home or split screen. Off on the TV, where a lost
     * surface releases the decoder (`M17.6` decision 3). Set by Dart with
     * each `create`.
     */
    @Volatile
    private var keepDecoder = false

    /** The surface the player draws into, and what a lost one left. */
    private val surfaceState = TvExoSurfaceState<Surface>()
    private val bound: Surface?
        get() = surfaceState.bound

    /** The last frame drawn's light, for [shown]. Written on the playback thread. */
    @Volatile
    private var drawnLight: TvExoShot.Light? = null

    /** Its time in the video, for a clip that starts with it (`M20.16`), or -1. */
    @Volatile
    private var drawnUs = -1L

    private val ticker = object : Runnable {
        override fun run() {
            sendPosition()
            measureFrameRate()
            watchFrames()
            main.postDelayed(this, POSITION_MS)
        }
    }

    // ---- The player ----

    fun create(keepDecoder: Boolean) {
        this.keepDecoder = keepDecoder
        release()
        speedPick.ask(null, 1f)
        val l = TvExoLoudnessProcessor().also { it.current = loudness.current }
        val d = TvExoDynamicNormalizer().also { it.current = dynamic.current }
        l.notes = notes
        d.notes = notes
        loudness = l
        dynamic = d
        val renderers = object : DefaultRenderersFactory(context) {
            override fun buildVideoRenderers(
                context: Context,
                extensionRendererMode: Int,
                mediaCodecSelector: MediaCodecSelector,
                enableDecoderFallback: Boolean,
                eventHandler: Handler,
                eventListener: VideoRendererEventListener,
                allowedVideoJoiningTimeMs: Long,
                out: ArrayList<Renderer>,
            ) {
                out.add(
                    PlaneVideoRenderer(
                        MediaCodecVideoRenderer.Builder(context)
                            .setMediaCodecSelector(mediaCodecSelector)
                            .setAllowedJoiningTimeMs(allowedVideoJoiningTimeMs)
                            .setEnableDecoderFallback(enableDecoderFallback)
                            .setEventHandler(eventHandler)
                            .setEventListener(eventListener)
                            .setMaxDroppedFramesToNotify(MAX_DROPPED_TO_NOTIFY),
                    ),
                )
            }

            // Media3's own audio renderer but for 倍速 with 直通 and FLAC's
            // input size; the extension renderers are off below, so it is
            // the only one.
            override fun buildAudioRenderers(
                context: Context,
                extensionRendererMode: Int,
                mediaCodecSelector: MediaCodecSelector,
                enableDecoderFallback: Boolean,
                audioSink: AudioSink,
                eventHandler: Handler,
                eventListener: AudioRendererEventListener,
                out: ArrayList<Renderer>,
            ) {
                out.add(
                    TvExoAudioRenderer(
                        context,
                        getCodecAdapterFactory(),
                        mediaCodecSelector,
                        enableDecoderFallback,
                        eventHandler,
                        eventListener,
                        audioSink as TvExoSpeedSink,
                        notes,
                    ),
                )
            }

            override fun buildAudioSink(
                context: Context,
                enableFloatOutput: Boolean,
                enableAudioOutputPlaybackParameters: Boolean,
            ): AudioSink {
                val chain = TvExoSpeedChain(l, d)
                val outputs = TvExoOutputs(AudioTrackAudioOutputProvider.Builder(context).build(), notes)
                val sink = DefaultAudioSink.Builder(context)
                    .setEnableFloatOutput(enableFloatOutput)
                    .setEnableAudioOutputPlaybackParameters(enableAudioOutputPlaybackParameters)
                    .setAudioProcessorChain(chain)
                    .setAudioOutputProvider(outputs)
                    .build()
                val refused = { open: Int, speed: Float ->
                    main.post { speedPick.onRefused(player, open, speed) }
                    Unit
                }
                return TvExoSpeedSink(sink, chain, outputs, notes, refused, probe::decodes).also { speedSink = it }
            }
        }
            .setEnableDecoderFallback(false)
            .setExtensionRendererMode(DefaultRenderersFactory.EXTENSION_RENDERER_MODE_OFF)

        val load = TvExoLoadControl()
        // Phones keep the frames back to the last keyframe, so a seek on a new
        // surface decodes from memory (`M20.8`, [bind]).
        load.keepKeyframe = keepDecoder
        loadControl = load
        val p = ExoPlayer.Builder(context, renderers)
            .setLoadControl(load)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(C.USAGE_MEDIA)
                    .setContentType(C.AUDIO_CONTENT_TYPE_MOVIE)
                    .build(),
                /* handleAudioFocus= */ false,
            )
            .setVideoChangeFrameRateStrategy(C.VIDEO_CHANGE_FRAME_RATE_STRATEGY_OFF)
            .build()
        p.addListener(listener)
        p.addAnalyticsListener(analytics)
        player = p
        bound?.let { p.setVideoSurface(it) }
        main.post(ticker)
        Log.i(TAG, "created surface=${bound != null}")
    }

    /**
     * Opens [o]: a video's two tracks merged, or a live room's single URL as
     * FLV (progressive) or HLS. [begin] runs once the media is built and
     * before the player takes it: from there on, events are [o]'s.
     */
    fun open(o: Open, begin: () -> Unit) {
        val p = player ?: throw IllegalStateException("no player")
        val video = o.video
        val audio = o.audio
        notes.note(TvExoNotes.SEEKS) { "open gen=${o.gen} to=${o.startMs} play=${o.play} live=${o.live} over ${where(p)}" }
        live = o.live
        usingRipper = !live && (video.startsWith("http://127.0.0.1:") || audio?.startsWith("http://127.0.0.1:") == true)
        lastSeekAt = 0L
        surfaceState.onOpen()
        val hls = o.hls
        maxPixels = o.maxPixels
        tryAnyway = o.tryAnyway
        loadControl?.configure(o.bufferBytes, o.bufferMs)

        val headers = HashMap(o.headers)
        val http = DefaultHttpDataSource.Factory().setAllowCrossProtocolRedirects(true)
        headers.remove("User-Agent")?.let { http.setUserAgent(it) }
        http.setDefaultRequestProperties(headers)
        val isLive = live
        val upstream = DataSource.Factory {
            RangeZeroDataSource(http.createDataSource(), isLive, notes)
        }
        val data = DefaultDataSource.Factory(context, upstream)

        val source: MediaSource = if (hls) {
            HlsMediaSource.Factory(data)
                .apply { if (live) setPlaylistParserFactory(LiveEdgePlaylistParserFactory()) }
                .createMediaSource(MediaItem.fromUri(video))
        } else {
            val progressive = progressive(data, live)
            val videoSource = progressive.createMediaSource(MediaItem.fromUri(video))
            if (audio == null) {
                videoSource
            } else {
                MergingMediaSource(videoSource, progressive.createMediaSource(MediaItem.fromUri(audio)))
            }
        }

        begin()
        openedAt = SystemClock.elapsedRealtime()
        // The decoder names stay: Media3 may keep both codecs for this open,
        // and then no decoder-initialized event names them (`R39`, `V22`).
        // A release clears its own name.
        dropped = 0
        lastPosition = longArrayOf(-1, -1, -1)
        rateFrames = -1
        drawnUs = -1
        frameWatch.reset()
        // 听视频's switch lasts until the page's next open, which Dart tells
        // from a retry of what was open.
        setVideoEnabled(!o.videoOff)
        // The first state, from the new media, still carries the last one's
        // playWhenReady, which Dart read as a moment of playing (`M19.16`,
        // lead 10).
        asOne {
            if (live) {
                // A live room starts at its live edge.
                p.setMediaSource(source)
            } else {
                p.setMediaSource(source, o.startMs)
            }
            speedPick.onOpen(p, speedSink, o.gen, o.rate)
            p.repeatMode = Player.REPEAT_MODE_OFF
            p.playWhenReady = o.play
            p.prepare()
        }
        if (live) TvRipperBridge.livePlaying(o.play)
        // The speed outlives an open, and so may the decoder, which then
        // starts no other (`V22`).
        notes.note(TvExoNotes.DECODERS) { "open gen=${o.gen} speed=${p.playbackParameters.speed} decoder=$videoDecoder" }
        Log.i(TAG, "open gen=${o.gen} live=$live hls=$hls audio=${audio != null} maxPixels=$maxPixels tryAnyway=$tryAnyway liveAccel=${live && video.startsWith("http://127.0.0.1:")}")
    }

    fun play() {
        surfaceState.playsOnReturn = false
        player?.play()
    }

    /** The next pause is the app's own ([TvExoSurfaceState.playsOnReturn]). */
    fun playsOnReturn() {
        surfaceState.playsOnReturn = true
    }

    fun pause() {
        player?.pause()
    }

    fun seek(ms: Long) {
        player?.let { p -> notes.note(TvExoNotes.SEEKS) { "seek by=dart to=$ms from ${where(p)}" } }
        if (!live && usingRipper) {
            lastSeekAt = System.nanoTime()
            TvRipperBridge.nudgeForSeek()
        }
        player?.seekTo(ms)
    }

    fun setRate(rate: Float) {
        player?.let { p ->
            notes.note(TvExoNotes.DECODERS) { "setRate from=${p.playbackParameters.speed} to=$rate ${where(p)}" }
        }
        speedPick.ask(player, rate)
    }

    fun setVolume(volume: Float) {
        player?.volume = volume
    }

    fun stop() {
        usingRipper = false
        lastSeekAt = 0L
        surfaceState.onClosed()
        player?.stop()
        player?.clearMediaItems()
    }

    /**
     * 听视频 during a video: the video track off (audio only) or back on. A
     * video track left out this way isn't a refusal (see onTracksChanged).
     */
    fun setVideoEnabled(on: Boolean) {
        val p = player ?: return
        p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
            .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, !on)
            .build()
    }

    /** Whether 听视频 has the video track off. */
    private val videoOff: Boolean
        get() = player?.trackSelectionParameters?.disabledTrackTypes?.contains(C.TRACK_TYPE_VIDEO) == true

    /**
     * Loudness normalization with [loudness]'s settings, dynamic with
     * [dynamic]'s, or neither. The one going off goes first, so the two
     * never run together.
     */
    fun normalize(
        loudness: TvExoLoudnessProcessor.Settings? = null,
        dynamic: TvExoDynamicNormalizer.Settings? = null,
    ) {
        if (loudness == null) this.loudness.current = null
        if (dynamic == null) this.dynamic.current = null
        if (loudness != null) this.loudness.current = loudness
        if (dynamic != null) this.dynamic.current = dynamic
    }

    fun release() {
        main.removeCallbacks(ticker)
        frameWatch.reset()
        usingRipper = false
        lastSeekAt = 0L
        surfaceState.onClosed()
        player?.let {
            it.removeListener(listener)
            it.removeAnalyticsListener(analytics)
            var timedOut = false
            it.addListener(
                object : Player.Listener {
                    override fun onPlayerError(error: PlaybackException) {
                        if (error.errorCode == PlaybackException.ERROR_CODE_TIMEOUT) {
                            timedOut = true
                        }
                    }
                },
            )
            val startedAt = SystemClock.elapsedRealtime()
            it.release()
            val (warn, message) = TvExoRules.releaseLogLine(SystemClock.elapsedRealtime() - startedAt, timedOut)
            if (warn) Log.w(TAG, message) else Log.i(TAG, message)
        }
        player = null
        loadControl = null
        // The decoders go with the player, and their released events don't
        // reach the listener taken off above. A name kept here would be the
        // next player's until it starts a decoder of that kind, so a track it
        // passes through read as the last video's AAC decoder (`V22`, M19.14).
        videoDecoder = null
        audioDecoder = null
    }

    /**
     * A direct video request from byte 0 asks for `bytes=0-` (see
     * [TvExoRules.needsRangeZero]); everything else goes out as Media3 makes it.
     */
    private class RangeZeroDataSource(
        private val inner: HttpDataSource,
        private val live: Boolean,
        private val notes: TvExoNotes,
    ) : DataSource {
        override fun addTransferListener(transferListener: TransferListener) =
            inner.addTransferListener(transferListener)

        override fun open(dataSpec: DataSpec): Long {
            // A video's two tracks have a source each, which keeps its mark
            // through every seek and retry.
            if (!live) {
                notes.note(TvExoNotes.LOADS) {
                    "open source=#${Integer.toHexString(System.identityHashCode(this))} " +
                        "position=${dataSpec.position} loopback=${dataSpec.uri.host == TvExoRules.LOOPBACK}"
                }
            }
            if (TvExoRules.needsRangeZero(dataSpec.uri.host, live, dataSpec.position, dataSpec.length)) {
                inner.setRequestProperty("Range", "bytes=0-")
            } else {
                inner.clearRequestProperty("Range")
            }
            return inner.open(dataSpec)
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int =
            inner.read(buffer, offset, length)

        override fun getUri(): Uri? = inner.uri

        override fun getResponseHeaders(): Map<String, List<String>> = inner.responseHeaders

        override fun close() = inner.close()
    }

    /**
     * A live room's playlists without `#EXT-X-START` (see
     * [TvExoRules.withoutStartTag]), so playback starts near the live edge.
     */
    private class LiveEdgePlaylistParserFactory : HlsPlaylistParserFactory {
        private val inner = DefaultHlsPlaylistParserFactory()

        override fun createPlaylistParser(): ParsingLoadable.Parser<HlsPlaylist> =
            wrap(inner.createPlaylistParser())

        override fun createPlaylistParser(
            multivariantPlaylist: HlsMultivariantPlaylist,
            previousMediaPlaylist: HlsMediaPlaylist?,
        ): ParsingLoadable.Parser<HlsPlaylist> =
            wrap(inner.createPlaylistParser(multivariantPlaylist, previousMediaPlaylist))

        private fun wrap(parser: ParsingLoadable.Parser<HlsPlaylist>) =
            ParsingLoadable.Parser<HlsPlaylist> { uri, stream ->
                val text = stream.readBytes().toString(Charsets.UTF_8)
                parser.parse(uri, TvExoRules.withoutStartTag(text).byteInputStream(Charsets.UTF_8))
            }
    }

    // ---- Events ----

    private val listener = object : Player.Listener {
        override fun onPlaybackStateChanged(state: Int) {
            loadControl?.buffering = state == Player.STATE_BUFFERING
            // How far behind the end of its window a live room plays (M17.12).
            // Bilibili's playlists carry no program date-time, so Media3's
            // own live offset is unset. FLV has no window.
            val p = player
            if (live && state == Player.STATE_READY && p != null && p.duration != C.TIME_UNSET) {
                Log.i(TAG, "live behind=${p.duration - p.currentPosition}ms window=${p.duration}ms")
            }
            sendState()
        }

        // A paused room's playlist goes on refreshing, and 直播加速 would fetch
        // every segment it announces (`M27.6`).
        override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
            if (live) TvRipperBridge.livePlaying(playWhenReady)
            sendState()
        }

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            // The decoder's state at each start and stop (`M19.4`).
            val p = player
            if (p != null) {
                val c = p.videoDecoderCounters?.also { it.ensureUpdated() }
                Log.i(TAG, "isPlaying=$isPlaying at ${p.currentPosition}ms ${TvExoRules.counters(c)}")
            }
            sendState()
        }

        // Dart's "caught up" signal for the thread ripper reads `loading`.
        override fun onIsLoadingChanged(isLoading: Boolean) = sendState()

        override fun onPlaybackParametersChanged(playbackParameters: PlaybackParameters) =
            speedPick.onChanged(playbackParameters.speed)

        override fun onPositionDiscontinuity(
            oldPosition: Player.PositionInfo,
            newPosition: Player.PositionInfo,
            reason: Int,
        ) {
            // Every seek reports one, also a seek Media3 then drops for being
            // where the player already is. A "decoder reset" right after the
            // "seek by=" tells that it ran. On its own it tells nothing:
            // Media3 also resets the video renderer each time it's enabled
            // (an open, 听视频 turned off again).
            notes.note(TvExoNotes.SEEKS) {
                "jump reason=${TvExoNotes.jumpName(reason)} from=${oldPosition.positionMs} to=${newPosition.positionMs}"
            }
            if (reason != Player.DISCONTINUITY_REASON_SEEK) return
            val seekAt = lastSeekAt
            lastSeekAt = 0L
            val p = player
            if (seekAt > 0L && p != null &&
                TvExoRules.shouldAbortStaleLoad(
                    live, usingRipper, p.playbackState, p.totalBufferedDuration,
                    !p.currentTracks.isEmpty, oldPosition.positionMs, newPosition.positionMs,
                )
            ) {
                // On TV (keepDecoder == false), backward out-of-buffer seeks cancel both tracks;
                // on forward seeks or phones (keepKeyframe), audio may still hit its buffer.
                val videoOnly = keepDecoder || newPosition.positionMs >= oldPosition.positionMs
                notes.note(TvExoNotes.LOADS) {
                    "abort old=${oldPosition.positionMs} new=${newPosition.positionMs} videoOnly=$videoOnly"
                }
                TvRipperBridge.abortStaleLoad(seekAt, videoOnly)
            }
        }

        override fun onVideoSizeChanged(size: VideoSize) {
            send(
                "videoSize",
                mapOf(
                    "w" to size.width,
                    "h" to size.height,
                    // Pixels that aren't square (`M19.1`): Dart fits w × par.
                    "par" to size.pixelWidthHeightRatio.toDouble(),
                ),
            )
        }

        override fun onRenderedFirstFrame() {
            val ms = (SystemClock.elapsedRealtime() - openedAt).toInt()
            Log.i(TAG, "firstFrame ${ms}ms")
            // `skippedIn` grows when a new decoder passes over samples to
            // the next keyframe: the picture is then later than the position.
            player?.let { p ->
                notes.note(TvExoNotes.SEEKS) { "firstFrame skippedIn=${skippedIn(p)} ${where(p)}" }
            }
            send("firstFrame", mapOf("ms" to ms))
        }

        override fun onTracksChanged(tracks: Tracks) {
            var videoGroups = 0
            var videoSelected = false
            var refused: Format? = null
            var audioTracks = 0
            var audioSelected = 0
            for (group in tracks.groups) {
                when (group.type) {
                    C.TRACK_TYPE_VIDEO -> {
                        videoGroups++
                        if (group.isSelected) videoSelected = true else refused = refused ?: group.getTrackFormat(0)
                    }
                    C.TRACK_TYPE_AUDIO -> for (i in 0 until group.length) {
                        audioTracks++
                        if (group.isTrackSelected(i)) audioSelected++
                    }
                }
            }
            send(
                "tracks",
                mapOf(
                    "videoTracks" to videoGroups,
                    "videoSelected" to videoSelected,
                    "audioTracks" to audioTracks,
                    "audioSelected" to audioSelected,
                ),
            )
            // Refused during track selection: no decoder has started.
            val f = refused
            if (f != null && !videoSelected && !videoOff) {
                val dv = f.sampleMimeType == MimeTypes.VIDEO_DOLBY_VISION
                val reason = probe.refusal(f, fits(f))
                Log.w(TAG, "refused ${f.sampleMimeType} ${f.codecs} ${f.width}x${f.height} $reason")
                player?.stop()
                send(
                    "error",
                    mapOf(
                        "kind" to "unsupported",
                        "recoverable" to false,
                        "dolbyVision" to dv,
                        "profile" to TvExoRules.dolbyVisionProfile(f.codecs),
                        "codecs" to f.codecs,
                        "width" to f.width,
                        "height" to f.height,
                        "frameRate" to f.frameRate.toDouble(),
                        "reason" to reason,
                        "message" to "no decoder takes ${f.codecs ?: f.sampleMimeType} ${f.width}x${f.height}",
                    ),
                )
            }
        }

        override fun onPlayerError(error: PlaybackException) {
            val kind = TvExoRules.errorKind(error.errorCode)
            val causes = generateSequence<Throwable>(error) { it.cause }
            val http = causes.filterIsInstance<HttpDataSource.InvalidResponseCodeException>()
                .firstOrNull()
            val status = http?.responseCode
            // The host the link names, as the play API gave it: Dart puts a
            // host that refuses a fresh link last in the next one (M19.4).
            val host = http?.let { it.dataSpec.uri.host }
            val chain = causes.joinToString(" <- ") { "${it.javaClass.simpleName}: ${redact(it.message ?: "")}" }
            Log.e(TAG, "error kind=$kind code=${error.errorCodeName} status=$status host=$host $chain")
            if (kind == "decoder") {
                notes.note(TvExoNotes.DECODERS) {
                    val p = player
                    "error code=${error.errorCodeName}(${error.errorCode}) speed=${p?.playbackParameters?.speed} " +
                        "at=${p?.currentPosition} decoder=$videoDecoder ${TvExoNotes.chain(error)}"
                }
            }
            send(
                "error",
                mapOf(
                    "kind" to kind,
                    "recoverable" to TvExoRules.isRecoverable(kind),
                    "code" to error.errorCodeName,
                    "status" to status,
                    "host" to host,
                    "renderer" to (error as? ExoPlaybackException)
                        ?.takeIf { it.type == ExoPlaybackException.TYPE_RENDERER }?.rendererName,
                    "message" to chain,
                ),
            )
            sendState()
        }
    }

    private val analytics = object : AnalyticsListener {
        override fun onVideoDecoderInitialized(
            eventTime: AnalyticsListener.EventTime,
            decoderName: String,
            initializedTimestampMs: Long,
            initializationDurationMs: Long,
        ) {
            Log.i(TAG, "videoDecoder start $decoderName in ${initializationDurationMs}ms surface=${TvExoRules.surfaceId(bound)}")
            videoDecoder = decoderName
            sendVideoFormat()
        }

        override fun onVideoInputFormatChanged(
            eventTime: AnalyticsListener.EventTime,
            format: Format,
            decoderReuseEvaluation: androidx.media3.exoplayer.DecoderReuseEvaluation?,
        ) = sendVideoFormat()

        override fun onAudioDecoderInitialized(
            eventTime: AnalyticsListener.EventTime,
            decoderName: String,
            initializedTimestampMs: Long,
            initializationDurationMs: Long,
        ) {
            Log.i(TAG, "audioDecoder start $decoderName in ${initializationDurationMs}ms")
            audioDecoder = decoderName
            sendAudioFormat()
        }

        override fun onVideoDecoderReleased(eventTime: AnalyticsListener.EventTime, decoderName: String) {
            videoDecoder = TvExoRules.afterRelease(videoDecoder, decoderName)
            sendVideoFormat()
            val c = player?.videoDecoderCounters
            c?.ensureUpdated()
            Log.i(TAG, "videoDecoder release $decoderName ${TvExoRules.counters(c)}")
        }

        override fun onAudioDecoderReleased(eventTime: AnalyticsListener.EventTime, decoderName: String) {
            Log.i(TAG, "audioDecoder release $decoderName")
            // A switch to passthrough releases the codec and starts none.
            audioDecoder = TvExoRules.afterRelease(audioDecoder, decoderName)
            sendAudioFormat()
        }

        // The rest only log, for a picture that stands still (`M19.4`).

        override fun onVideoEnabled(eventTime: AnalyticsListener.EventTime, counters: DecoderCounters) {
            Log.i(TAG, "video enabled surface=${TvExoRules.surfaceId(bound)}")
        }

        override fun onVideoDisabled(eventTime: AnalyticsListener.EventTime, counters: DecoderCounters) {
            Log.i(TAG, "video disabled ${TvExoRules.counters(counters)}")
        }

        override fun onRenderedFirstFrame(
            eventTime: AnalyticsListener.EventTime,
            output: Any,
            renderTimeMs: Long,
        ) {
            Log.i(TAG, "renderedFirstFrame surface=${TvExoRules.surfaceId(output)} bound=${TvExoRules.surfaceId(bound)}")
        }

        override fun onAudioPositionAdvancing(
            eventTime: AnalyticsListener.EventTime,
            playoutStartSystemTimeMs: Long,
        ) {
            Log.i(TAG, "audioPlayout started ${SystemClock.elapsedRealtime() - openedAt}ms after the open")
            // With no decoder the audio goes out as it came, past both
            // processors, and what they last got is an earlier track's.
            notes.note(TvExoNotes.LOUDNESS) {
                "playing decoder=$audioDecoder ${loudness.describe()}; ${dynamic.describe()}"
            }
        }

        override fun onAudioUnderrun(
            eventTime: AnalyticsListener.EventTime,
            bufferSize: Int,
            bufferSizeMs: Long,
            elapsedSinceLastFeedMs: Long,
        ) {
            Log.w(TAG, "audioUnderrun buffer=${bufferSizeMs}ms sinceFeed=${elapsedSinceLastFeedMs}ms")
        }

        override fun onVideoCodecError(eventTime: AnalyticsListener.EventTime, videoCodecError: Exception) {
            Log.w(TAG, "videoCodecError ${videoCodecError.javaClass.simpleName}: ${redact(videoCodecError.message ?: "")}")
            notes.note(TvExoNotes.DECODERS) { "codecError ${TvExoNotes.chain(videoCodecError)}" }
        }

        override fun onAudioCodecError(eventTime: AnalyticsListener.EventTime, audioCodecError: Exception) {
            Log.w(TAG, "audioCodecError ${audioCodecError.javaClass.simpleName}: ${redact(audioCodecError.message ?: "")}")
        }

        override fun onAudioSinkError(eventTime: AnalyticsListener.EventTime, audioSinkError: Exception) {
            Log.w(TAG, "audioSinkError ${audioSinkError.javaClass.simpleName}: ${redact(audioSinkError.message ?: "")}")
        }

        override fun onAudioTrackInitialized(
            eventTime: AnalyticsListener.EventTime,
            audioTrackConfig: AudioSink.AudioTrackConfig,
        ) = notes.note(TvExoNotes.LOUDNESS) {
            "track ${TvExoNotes.encoding(audioTrackConfig.encoding)}/${audioTrackConfig.sampleRate}Hz " +
                "offload=${audioTrackConfig.offload}"
        }

        override fun onAudioInputFormatChanged(
            eventTime: AnalyticsListener.EventTime,
            format: Format,
            decoderReuseEvaluation: androidx.media3.exoplayer.DecoderReuseEvaluation?,
        ) = sendAudioFormat()

        override fun onDroppedVideoFrames(
            eventTime: AnalyticsListener.EventTime,
            droppedFrames: Int,
            elapsedMs: Long,
        ) {
            dropped += droppedFrames
            Log.i(TAG, "dropped +$droppedFrames in ${elapsedMs}ms, $dropped since the open")
            send("dropped", mapOf("count" to dropped))
        }

        override fun onLoadError(
            eventTime: AnalyticsListener.EventTime,
            loadEventInfo: androidx.media3.exoplayer.source.LoadEventInfo,
            mediaLoadData: androidx.media3.exoplayer.source.MediaLoadData,
            error: java.io.IOException,
            wasCanceled: Boolean,
        ) {
            // Media3 retries these itself; a lasting one ends in onPlayerError.
            val status = (error as? HttpDataSource.InvalidResponseCodeException)?.responseCode
            Log.w(
                TAG,
                "loadError host=${loadEventInfo.uri.host} status=$status " +
                    "${error.javaClass.simpleName}: ${redact(error.message ?: "")}",
            )
        }
    }

    private fun sendVideoFormat() {
        val f = player?.videoFormat ?: return
        val dvDecoder = videoDecoder?.let { name -> probe.dolbyVisionDecoders().any { it.name == name } } ?: false
        val hdr = TvExoRules.hdrType(f.sampleMimeType, f.colorInfo?.colorTransfer ?: Format.NO_VALUE, dvDecoder)
        Log.i(TAG, "videoFormat ${f.sampleMimeType} ${f.codecs} ${f.width}x${f.height}@${f.frameRate} hdr=$hdr decoder=$videoDecoder")
        send(
            "videoFormat",
            mapOf(
                "mime" to f.sampleMimeType,
                "codecs" to f.codecs,
                "width" to f.width,
                "height" to f.height,
                "frameRate" to f.frameRate.toDouble(),
                "hdr" to hdr,
                "profile" to TvExoRules.dolbyVisionProfile(f.codecs),
                "decoder" to videoDecoder,
            ),
        )
    }

    private fun sendAudioFormat() {
        val f = player?.audioFormat ?: return
        send(
            "audioFormat",
            mapOf(
                "mime" to f.sampleMimeType,
                "codecs" to f.codecs,
                "sampleRate" to f.sampleRate,
                "channels" to f.channelCount,
                "decoder" to audioDecoder,
            ),
        )
    }

    /**
     * Frames per second of the video, measured from the decoder's output
     * every 2 s while playing at one speed. Live FLV and fMP4 carry no frame
     * rate, so the format says -1.
     */
    private fun measureFrameRate() {
        val p = player ?: return
        val c = p.videoDecoderCounters ?: return
        c.ensureUpdated()
        val frames = c.renderedOutputBufferCount + c.droppedBufferCount + c.skippedOutputBufferCount
        val now = SystemClock.elapsedRealtime()
        val speed = p.playbackParameters.speed
        if (rateFrames < 0 || frames < rateFrames || !p.isPlaying || speed != rateSpeed) {
            rateAt = now
            rateFrames = frames
            rateSpeed = speed
            return
        }
        if (now - rateAt < RATE_WINDOW_MS) return
        send("frameRate", mapOf("fps" to TvExoRules.contentFps(frames - rateFrames, now - rateAt, speed)))
        rateAt = now
        rateFrames = frames
    }

    /**
     * A picture that stands still while the video plays, in the log only
     * (`M19.4`): the decoder's counters, surface and buffer when it's noticed,
     * every 10 s while it lasts, and when frames come again. With no surface
     * (the app behind the home screen) no frame is expected.
     */
    private fun watchFrames() {
        val p = player ?: return
        val c = p.videoDecoderCounters?.takeIf { bound != null }?.also { it.ensureUpdated() }
        val now = SystemClock.elapsedRealtime()
        when (val e = frameWatch.sample(now, p.isPlaying, p.currentPosition, c?.renderedOutputBufferCount)) {
            is TvExoFrameWatch.Stalled -> Log.w(
                TAG,
                "noFrame for ${e.playingMs}ms of playing, position +${e.positionMs}ms at ${p.currentPosition}ms " +
                    "buffered=${p.totalBufferedDuration}ms decoder=$videoDecoder " +
                    "surface=${TvExoRules.surfaceId(bound)} ${TvExoRules.counters(c)}",
            )
            is TvExoFrameWatch.Moving -> Log.i(
                TAG,
                "frames again after ${e.playingMs}ms of playing ${TvExoRules.counters(c)}",
            )
            null -> {}
        }
    }

    /** Where [p] is, for a note: `at=131450 ready play=false`. */
    private fun where(p: Player): String =
        "at=${p.currentPosition} ${TvExoNotes.stateName(p.playbackState)} play=${p.playWhenReady}"

    /** Samples no decoder took, since the video track was last turned on. */
    private fun skippedIn(p: ExoPlayer): Int? =
        p.videoDecoderCounters?.also { it.ensureUpdated() }?.skippedInputBufferCount

    /**
     * Several [calls] on the player as one for Dart: Media3 reports each step
     * at once, and Dart gets one state after the last.
     */
    private inline fun asOne(calls: () -> Unit) {
        inOne = true
        try {
            calls()
        } finally {
            inOne = false
        }
        sendState()
    }

    private fun sendState() {
        val p = player ?: return
        if (inOne) return
        send(
            "state",
            mapOf(
                "state" to p.playbackState,
                "playWhenReady" to p.playWhenReady,
                "playing" to p.isPlaying,
                "loading" to p.isLoading,
            ),
        )
        sendPosition()
    }

    private fun sendPosition() {
        val p = player ?: return
        if (p.playbackState == Player.STATE_IDLE) return
        val now = longArrayOf(
            p.currentPosition,
            p.bufferedPosition,
            p.duration.let { if (it == C.TIME_UNSET) 0 else it },
        )
        if (now.contentEquals(lastPosition)) return
        lastPosition = now
        send("position", mapOf("pos" to now[0], "buf" to now[1], "dur" to now[2], "live" to p.isCurrentMediaItemLive))
    }

    /** What the player's buffer holds of the Java heap. */
    val bufferBytes: Int get() = loadControl?.totalBytesAllocated ?: 0

    /** What 截图 copies ([TvExoShot]). */
    fun shown(): TvExoShot.Shown<Surface> {
        val size = player?.videoSize ?: VideoSize.UNKNOWN
        return TvExoShot.Shown(
            bound?.takeIf { player != null && !videoOff && it.isValid },
            size.width,
            size.height,
            size.pixelWidthHeightRatio,
            TvExoShot.shownLight(player?.videoFormat?.let { lightOf(it, null) }, drawnLight),
        )
    }

    /**
     * The time of the frame on the screen, in whole milliseconds, for
     * `TvClip` (`M20.16`): the position runs on between two frames, and past
     * the last one. Null when nothing was drawn.
     */
    fun shownMs(): Long? = drawnUs.takeIf { player != null && it >= 0 }?.div(1000)

    /** For 播放信息 and the device runs. */
    fun stats(): Map<String, Any?> {
        val p = player ?: return mapOf("player" to false)
        val counters = p.videoDecoderCounters?.also { it.ensureUpdated() }
        val runtime = Runtime.getRuntime()
        return mapOf(
            "player" to true,
            "state" to p.playbackState,
            "pos" to p.currentPosition,
            "bufferedMs" to p.totalBufferedDuration,
            "videoDecoder" to videoDecoder,
            "audioDecoder" to audioDecoder,
            "rendered" to counters?.renderedOutputBufferCount,
            "dropped" to counters?.droppedBufferCount,
            "decoderInits" to counters?.decoderInitCount,
            "bound" to (bound != null),
            "allocatedBytes" to loadControl?.totalBytesAllocated,
            "heapUsedBytes" to runtime.totalMemory() - runtime.freeMemory(),
            "heapLimitBytes" to runtime.maxMemory(),
            "liveAccel" to if (live) TvRipperBridge.liveStats() else null,
            "liveAccelHosts" to if (live) TvRipperBridge.liveHosts() else null,
        )
    }

    // ---- Renderers ----

    /** The light in [format]'s stream, or in what the decoder says of its frames. */
    private fun lightOf(format: Format, output: MediaFormat?): TvExoShot.Light = TvExoShot.lightOf(
        format.sampleMimeType == MimeTypes.VIDEO_DOLBY_VISION,
        output?.takeIf { it.containsKey(MediaFormat.KEY_COLOR_TRANSFER) }?.getInteger(MediaFormat.KEY_COLOR_TRANSFER),
        format.colorInfo?.colorTransfer,
    )

    private fun fits(format: Format): Boolean {
        val limit = maxPixels
        return limit <= 0 || format.width <= 0 || format.height <= 0 ||
            format.width.toLong() * format.height <= limit
    }

    /**
     * The video renderer: no placeholder or detached surface on the TV
     * (`M17.6` decision 3), phones and tablets may keep the decoder alive
     * (`M20.5`, `M20.25`), and [TvExoRules.videoFormatSupport] decides during
     * track selection.
     */
    private inner class PlaneVideoRenderer(
        builder: MediaCodecVideoRenderer.Builder,
    ) : MediaCodecVideoRenderer(builder) {
        override fun shouldUsePlaceholderSurface(codecInfo: MediaCodecInfo): Boolean =
            (keepDecoder && super.shouldUsePlaceholderSurface(codecInfo))
                .also { surfaceState.placeholder = it }

        // On the playback thread, as the rest here.
        override fun onStarted() {
            super.onStarted()
            surfaceState.drawnStill = false
            pictureAfter = "play"
        }

        override fun renderOutputBufferV21(
            codec: MediaCodecAdapter,
            index: Int,
            presentationTimeUs: Long,
            releaseTimeNs: Long,
        ) {
            super.renderOutputBufferV21(codec, index, presentationTimeUs, releaseTimeNs)
            if (state != Renderer.STATE_STARTED) surfaceState.drawnStill = true
            drawnLight = light
            drawnUs = presentationTimeUs
            val after = pictureAfter ?: return
            pictureAfter = null
            notes.note(TvExoNotes.SEEKS) { "picture=${presentationTimeUs / 1000} after=$after" }
        }

        /** The light in the frames the decoder gives out now. */
        private var light = TvExoShot.Light.SDR

        // An open or a seek Media3 runs moves the renderers; a seek it drops
        // doesn't. The decoder has drawn nothing since, of what plays from here.
        override fun onPositionReset(positionUs: Long, joining: Boolean, sampleStreamIsResetToKeyFrame: Boolean) {
            super.onPositionReset(positionUs, joining, sampleStreamIsResetToKeyFrame)
            surfaceState.drawnStill = false
            pictureAfter = "reset"
            notes.note(TvExoNotes.SEEKS) { "decoder reset to=${(positionUs - streamOffsetUs) / 1000}" }
        }

        // The rest only log, in a dev build.

        /**
         * What the next frame drawn is the first after, for its own time in
         * the log: a surface, a reset, or Play. Null once it's noted.
         */
        private var pictureAfter: String? = null

        /** The rate last asked of this decoder, so each is noted once. */
        private var notedRate = Float.NaN

        override fun handleMessage(messageType: Int, message: Any?) {
            super.handleMessage(messageType, message)
            if (messageType == Renderer.MSG_SET_VIDEO_OUTPUT && message != null) pictureAfter = "surface"
        }

        // [fps] is none only for a player's first decoder and after a
        // failure; `rateSent` is what this one was made with: the fps times
        // the speed, up to its cap.
        override fun onCodecInitialized(
            name: String,
            configuration: MediaCodecAdapter.Configuration,
            initializedTimestampMs: Long,
            initializationDurationMs: Long,
        ) {
            super.onCodecInitialized(name, configuration, initializedTimestampMs, initializationDurationMs)
            decoding = configuration.format
            measured = false
            notedRate = Float.NaN
            notes.note(TvExoNotes.DECODERS) {
                "decoder start $name speed=$playbackSpeed fps=${TvExoNotes.rate(fps)} " +
                    "rateSent=${TvExoNotes.rate(codecOperatingRate)}"
            }
        }

        /**
         * The stream the decoder is at, for its size: the one it was made
         * for, then the one whose frames it gives out. A switch that keeps
         * the decoder asks for the next stream's rate before it gets there.
         */
        private var decoding: Format? = null

        /**
         * Whether the frame rate Media3 measures is [decoding]'s own. Until
         * the first frame comes out, it's still the last stream's.
         */
        private var measured = false

        /**
         * The last frame rate Media3 knew. Bilibili's media names none, so
         * Media3 measures it, and has none while it makes a decoder or for
         * 16 frames after a start or a seek. It asks again only when its
         * measure changes: at the same speed and frame rate, a new decoder
         * was never told (`M20.12`: another app, the next video), and a speed
         * picked in those frames was lost.
         */
        private var fps = Format.NO_VALUE.toFloat()

        /**
         * After a failure the next decoder is told no rate, as Media3 has it.
         * If a decoder ever refuses what it's made with, 重试 gets out, and
         * doesn't ask for the same again.
         */
        override fun onCodecError(codecError: Exception) {
            fps = Format.NO_VALUE.toFloat()
            super.onCodecError(codecError)
        }

        /**
         * Not only for the log, unlike the hooks above: Media3's rate, the
         * frame rate times the speed, up to what the decoder declares
         * ([TvExoCodecProbe.rateCap]). A request for more ends the decoder on
         * `<physical-tv>` (`M20.12`).
         *
         * The cap is for the speed. A video's own frame rate, once measured,
         * is asked for as Media3 does, over the cap too. On that TV this is
         * what ends 仍要尝试 on a 4K120 stream, which may stutter on without.
         *
         * Asked when a decoder is made, and when the speed, the format or
         * the measured frame rate changes. Media3 then tells the running
         * decoder a rate it doesn't have yet. -1, for no frame rate, stays.
         */
        override fun getCodecOperatingRateV23(
            targetPlaybackSpeed: Float,
            format: Format,
            streamFormats: Array<Format>,
        ): Float {
            val known = super.getCodecOperatingRateV23(1f, format, streamFormats)
            if (known > 0) fps = known
            val wanted = if (fps > 0) fps * targetPlaybackSpeed else known
            val own = if (measured && format == decoding) known else 0f
            val sizes = listOfNotNull(format, decoding.takeIf { codec != null })
            val cap = maxOf(own, sizes.minOf { probe.rateCap(codecInfo, it) })
            val rate = minOf(wanted, cap)
            val sends = rate > 0 && rate != codecOperatingRate
            if (notes.on && codec != null && (sends || wanted != notedRate)) {
                notedRate = wanted
                notes.note(TvExoNotes.DECODERS) {
                    "rate wanted=${TvExoNotes.rate(wanted)} cap=${TvExoNotes.rate(cap)} " +
                        "sent=${if (sends) TvExoNotes.rate(rate) else "no"} speed=$targetPlaybackSpeed " +
                        "had=${TvExoNotes.rate(codecOperatingRate)} size=${format.width}x${format.height}"
                }
            }
            return rate
        }

        override fun onOutputFormatChanged(format: Format, mediaFormat: MediaFormat?) {
            val resized = decoding?.let { it.width != format.width || it.height != format.height } == true
            decoding = format
            light = lightOf(format, mediaFormat)
            measured = false
            // The new size's cap holds from here on. Asked first, since
            // Media3 drops its measured frame rate below.
            if (resized) updateCodecOperatingRate()
            super.onOutputFormatChanged(format, mediaFormat)
            measured = true
        }

        // On the TV a lost surface releases the decoder (`M17.6` decision 3).
        // On API 35 and up, Media3 would keep it running on a detached surface
        // instead (`V27`, M19.8), which phones and tablets take (`M20.5`).
        override fun shouldUseDetachedSurface(codecInfo: MediaCodecInfo): Boolean =
            (keepDecoder && super.shouldUseDetachedSurface(codecInfo))
                .also { surfaceState.detached = it }
                .also { if (it) surfaceState.placeholder = false }

        override fun supportsFormat(mediaCodecSelector: MediaCodecSelector, format: Format): Int {
            val support = super.supportsFormat(mediaCodecSelector, format)
            val media3 = RendererCapabilities.getFormatSupport(support)
            val dv = format.sampleMimeType == MimeTypes.VIDEO_DOLBY_VISION
            val declared = dv && probe.dolbyVisionDeclared(format)
            val decided = TvExoRules.videoFormatSupport(
                media3,
                dv,
                TvExoRules.dolbyVisionProfile(format.codecs),
                declared,
                fits(format),
                withinDeclared = media3 == C.FORMAT_EXCEEDS_CAPABILITIES && !dv &&
                    probe.withinDeclared(format),
                tryAnyway = tryAnyway,
            )
            if (decided != media3) {
                Log.i(TAG, "track ${format.codecs} ${format.width}x${format.height}: media3=$media3 decided=$decided")
            }
            return if (decided == media3) {
                support
            } else {
                RendererCapabilities.create(
                    decided,
                    RendererCapabilities.getAdaptiveSupport(support),
                    RendererCapabilities.getTunnelingSupport(support),
                    RendererCapabilities.getHardwareAccelerationSupport(support),
                    RendererCapabilities.getDecoderSupport(support),
                )
            }
        }
    }

    // ---- The surface, from TvExoSurfaceHost ----

    override val hasPlayer: Boolean
        get() = player != null

    override fun bind(surface: Surface) {
        surfaceState.bound = surface
        val p = player
        val (afterLoss, seek) =
            surfaceState.onBound(keepDecoder, picture = !live && !videoOff, p?.playbackState, paused = p?.playWhenReady != true)
        if (p != null) {
            notes.note(TvExoNotes.SEEKS) {
                "surface ${if (afterLoss) "rebound" else "bound"} seek=$seek detached=${surfaceState.detached} " +
                    "placeholder=${surfaceState.placeholder} drawnStill=${surfaceState.drawnStill} " +
                    "playsOn=${surfaceState.playsOnReturn} skippedIn=${skippedIn(p)} ${where(p)}"
            }
        }
        if (p != null && seek) seekToPicture(p) { p.setVideoSurface(surface) } else p?.setVideoSurface(surface)
        Log.i(
            TAG,
            "surfaceBound player=${p != null} seek=$seek afterLoss=$afterLoss " +
                "detached=${surfaceState.detached} placeholder=${surfaceState.placeholder} " +
                "surface=${TvExoRules.surfaceId(surface)}",
        )
        if (p != null) send("surfaceBound", mapOf("afterLoss" to afterLoss))
    }

    /**
     * The decoder starts again from the keyframe before where the video is,
     * so the first picture on the new surface is the one that belongs there:
     * at once after Home on a phone, where it took up to 4.2 s (`M20.8`), and
     * the paused one after a pause (`M20.10`). [setSurface] comes after the
     * seeks, or the decoder could draw or skip on from where it had read to.
     */
    private inline fun seekToPicture(p: ExoPlayer, setSurface: () -> Unit) {
        val moving = p.isPlaying
        val seeks = TvExoRules.rebindSeeks(p.currentPosition)
        notes.note(TvExoNotes.SEEKS) { "seek by=rebind to=${seeks.last()} seeks=${seeks.size} from ${where(p)}" }
        // The TV keeps no keyframe in the buffer, so a paused video's seek
        // loads again, once Media3 has ended the load it has open (`M18.3`).
        if (!moving && usingRipper) TvRipperBridge.nudgeForSeek()
        asOne {
            seeks.forEach(p::seekTo)
            setSurface()
        }
    }

    override fun lose(surface: Surface, others: Boolean): Boolean {
        if (bound !== surface) return false
        // The decoder goes with the surface; the player stays.
        player?.clearVideoSurface(surface)
        surfaceState.onLost(others, player?.playbackState)
        player?.let { p ->
            notes.note(TvExoNotes.SEEKS) {
                "surface lost others=$others detached=${surfaceState.detached} " +
                    "placeholder=${surfaceState.placeholder} ${where(p)}"
            }
        }
        return true
    }

    override fun drop() {
        val p = player
        surfaceState.onDrop(p?.playbackState)
        bound?.let { p?.clearVideoSurface(it) }
        surfaceState.bound = null
        if (p != null) notes.note(TvExoNotes.SEEKS) { "surface dropped ${where(p)}" }
    }

    companion object {
        // One tag for the whole bridge, which the log tools read.
        private const val TAG = "TvExoPlayer"
        // Positions while they change: subtitles change on these, so at most
        // this late (M19.10; it was 250 ms). The danmaku buckets a tick steps
        // over are fed in Dart (`TvExoPlayer.danmakuSkipped`).
        private const val POSITION_MS = 100L
        private const val RATE_WINDOW_MS = 2000L
        private const val MAX_DROPPED_TO_NOTIFY = 50

        /**
         * Media3's loading of a video's tracks, with [TvExoSeekRetry]'s
         * retry, or of a live room's FLV, which keeps Media3's own.
         */
        internal fun progressive(
            data: DataSource.Factory,
            live: Boolean,
            extractors: ExtractorsFactory = DefaultExtractorsFactory(),
        ): ProgressiveMediaSource.Factory = if (live) {
            ProgressiveMediaSource.Factory(data, extractors)
        } else {
            TvExoSeekRetry(data, extractors).let { ProgressiveMediaSource.Factory(it, it) }
        }

        private fun redact(text: String): String = TvExoNotes.redact(text)
    }
}
