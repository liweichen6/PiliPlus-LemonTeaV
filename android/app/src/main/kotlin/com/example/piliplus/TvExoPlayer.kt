package com.example.piliplus

import android.app.Activity
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Surface
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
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
import androidx.media3.exoplayer.audio.AudioCapabilities
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.MediaCodecAudioRenderer
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.hls.playlist.DefaultHlsPlaylistParserFactory
import androidx.media3.exoplayer.hls.playlist.HlsMediaPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsMultivariantPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsPlaylist
import androidx.media3.exoplayer.hls.playlist.HlsPlaylistParserFactory
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import androidx.media3.exoplayer.mediacodec.MediaCodecUtil
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.MergingMediaSource
import androidx.media3.exoplayer.source.ProgressiveMediaSource
import androidx.media3.exoplayer.upstream.ParsingLoadable
import androidx.media3.exoplayer.video.MediaCodecVideoRenderer
import androidx.media3.exoplayer.video.VideoRendererEventListener
import io.flutter.embedding.android.FlutterSurfaceView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.InterruptedIOException
import java.util.WeakHashMap
import java.util.concurrent.Executors
import kotlin.math.floor

/**
 * The TV's player (docs/tv/PLAN.md, M17.7): Media3 1.11.1 drawing into a
 * `SurfaceView` under Flutter's view, so the decoder writes to the video plane
 * (`hwRender:1, gdec:0`). It plays every video and every live room on TV
 * (M17.6, decision 5), driven over a method channel by `lib/tv/`.
 *
 * The settings are M17.2's (docs/tv/M17_MEDIA3_STUDY.md): Media3's default
 * codec selector; no decoder fallback; no placeholder surface, so the decoder
 * is released with the surface and never runs on an EGL surface; audio focus
 * and the wake lock left with Dart; no frame-rate request; no tunneling.
 *
 * The surface route (M17.6, decision 7) follows Hunter-Clipper/OpenIPTV
 * (GPL-3.0, commit 73ee38a): a `SurfaceView` behind Flutter's view, placed at
 * the rect Dart sends, with Flutter's surface made see-through while a player
 * view is on screen. The player outlives a lost surface.
 *
 * Events to Dart carry the generation of the open they belong to.
 */
@OptIn(UnstableApi::class)
class TvExoPlayer private constructor(
    activity: Activity,
    private val channel: MethodChannel,
) : MethodChannel.MethodCallHandler {
    /**
     * The activity showing the engine. A re-created activity on the same
     * engine replaces it ([attach]), and this player carries on (`F6`, M19.6).
     */
    private var activity: Activity = activity
    private val context: Context = activity.applicationContext
    private val main = Handler(Looper.getMainLooper())

    private var player: ExoPlayer? = null
    private var loadControl: TvExoLoadControl? = null
    // Each player gets its own (`create`): a release that times out leaves
    // the old playback thread running its processors, which would otherwise
    // be reset under the next player (`V25`, M19.8).
    private var loudness = TvExoLoudnessProcessor()
    private var dynamic = TvExoDynamicNormalizer()

    private var gen = 0
    private var live = false

    /** A live room's segment fetcher (`M19.2`), for HLS fMP4 with 直播加速 on. */
    private var liveAccel: TvLiveAccel? = null
    private var openedAt = 0L
    private var videoDecoder: String? = null
    private var audioDecoder: String? = null
    private var dropped = 0
    private var lastPosition = longArrayOf(-1, -1, -1)
    private var rateAt = 0L
    private var rateFrames = -1

    /** Logs a picture that stands still while the video plays (`M19.4`). */
    private val frameWatch = TvExoFrameWatch()

    /**
     * While an open sets up its media: Media3 reports each step at once, and
     * the first state, from the new media, still carries the last one's
     * playWhenReady, which Dart read as a moment of playing (`M19.16`, lead
     * 10). The open sends one state when it's set up.
     */
    private var opening = false
    private var rateSpeed = 1f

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
     * Phones and tablets (`M20.5`, the review's `S7`): a lost surface keeps
     * the decoder on Media3's detached surface where the codec can (API 35
     * and up), so the picture is back at once after Home or split screen.
     * Off on the TV, where a lost surface releases the decoder (`M17.6`
     * decision 3). Set by Dart with each `create`.
     */
    @Volatile
    private var keepDecoder = false

    /**
     * Whether the video renderer's codec keeps running on a detached surface,
     * as it answered at the codec's start. Many phones' decoders can't
     * (`feature-detached-surface` 0 on `<phone>`, `M20.8`), and then the
     * decoder goes with the surface as on the TV.
     */
    @Volatile
    private var detachedSurface = false

    /**
     * A video's surface went while its decoder couldn't stay, so the next
     * bind seeks to where it plays ([bind], `M20.8`).
     */
    private var surfaceLost = false

    // Every live surface, newest last. Two exist for a moment on a route change.
    private val surfaces = ArrayList<Surface>()
    private var bound: Surface? = null
    private var layer: SurfaceView? = null

    /** The layer's last rect and whether Flutter should be see-through, for [attach]. */
    private var lastRect: Map<*, *>? = null
    private var transparent = false

    // Flutter's surface turns opaque only once the layer is gone: an opaque
    // Flutter surface drops off the top, and for the hide delay the layer
    // (black once its decoder is released) drew over the page Back returned
    // to, as a black rectangle where the video was.
    private var opaquePending = false
    private val hideLayer = Runnable {
        layer?.visibility = View.GONE
        if (opaquePending) {
            opaquePending = false
            applyTransparent(false)
        }
    }

    private val ticker = object : Runnable {
        override fun run() {
            sendPosition()
            measureFrameRate()
            watchFrames()
            main.postDelayed(this, POSITION_MS)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "create" -> {
                    keepDecoder = call.argument<Boolean>("keepDecoder") ?: false
                    create()
                    result.success(null)
                }
                "open" -> {
                    open(call)
                    result.success(null)
                }
                "play" -> {
                    player?.play()
                    result.success(null)
                }
                "pause" -> {
                    player?.pause()
                    result.success(null)
                }
                "seek" -> {
                    player?.seekTo(call.argument<Number>("ms")!!.toLong())
                    result.success(null)
                }
                "setRate" -> {
                    player?.setPlaybackSpeed(call.argument<Number>("rate")!!.toFloat())
                    result.success(null)
                }
                "setVolume" -> {
                    player?.volume = call.argument<Number>("volume")!!.toFloat()
                    result.success(null)
                }
                "setNormalization" -> {
                    setNormalization(call)
                    result.success(null)
                }
                "setVideoEnabled" -> {
                    setVideoEnabled(call.arguments as Boolean)
                    result.success(null)
                }
                "stop" -> {
                    player?.stop()
                    player?.clearMediaItems()
                    result.success(null)
                }
                "dispose" -> {
                    release()
                    result.success(null)
                }
                "stats" -> result.success(stats())
                "heapLimit" -> result.success(Runtime.getRuntime().maxMemory())
                "socMaker" -> result.success(socMaker())
                "decoders" -> offMain(call.method, result) { decoders() }
                "supports" -> {
                    val streams = call.arguments as List<*>
                    offMain(call.method, result) { supports(streams) }
                }
                "audioSupport" -> {
                    val codecs = call.arguments as List<*>
                    offMain(call.method, result) { audioSupport(codecs) }
                }
                "capabilities" -> {
                    // The display is read here; the decoders on the codec thread.
                    val display = displayCapabilities()
                    offMain(call.method, result) { capabilities() + display }
                }
                "displayHdr" -> result.success(displayHdrTypes())
                "layerRect" -> {
                    layerRect(call.arguments as? Map<*, *>)
                    result.success(null)
                }
                "setTransparent" -> result.success(setTransparent(call.arguments as Boolean))
                "testRequest" -> result.success(takeTestRequest())
                else -> result.notImplemented()
            }
        } catch (e: Throwable) {
            Log.e(TAG, "${call.method} failed", e)
            result.error("exo", e.toString(), null)
        }
    }

    // ---- The player ----

    private fun create() {
        release()
        val l = TvExoLoudnessProcessor().also { it.current = loudness.current }
        val d = TvExoDynamicNormalizer().also { it.current = dynamic.current }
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

            // Media3's own audio renderer but for FLAC's input size; the
            // extension renderers are off below, so it is the only one.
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
                    SizedAudioRenderer(
                        context,
                        getCodecAdapterFactory(),
                        mediaCodecSelector,
                        enableDecoderFallback,
                        eventHandler,
                        eventListener,
                        audioSink,
                    ),
                )
            }

            override fun buildAudioSink(
                context: Context,
                enableFloatOutput: Boolean,
                enableAudioOutputPlaybackParameters: Boolean,
            ): AudioSink = DefaultAudioSink.Builder(context)
                .setEnableFloatOutput(enableFloatOutput)
                .setEnableAudioOutputPlaybackParameters(enableAudioOutputPlaybackParameters)
                .setAudioProcessors(arrayOf(l, d))
                .build()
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
     * `video` and an optional `audio` for a video's two tracks, merged; a live
     * room's single URL as FLV (progressive) or HLS. The caps are Dart's
     * resolved buffer settings for this kind of media.
     */
    private fun open(call: MethodCall) {
        val p = player ?: throw IllegalStateException("no player")
        val video = call.argument<String>("video")!!
        val audio = call.argument<String>("audio")
        live = call.argument<Boolean>("live") ?: false
        // A new media decodes from its own start's keyframe: no seek on the
        // next bind (`M20.8`).
        surfaceLost = false
        val hls = call.argument<Boolean>("hls") ?: Uri.parse(video).path.orEmpty().endsWith(".m3u8")
        maxPixels = call.argument<Number>("maxPixels")?.toInt() ?: 0
        tryAnyway = call.argument<Boolean>("tryAnyway") ?: false
        loadControl?.configure(
            call.argument<Number>("bufferBytes")!!.toLong(),
            call.argument<Number>("bufferMs")!!.toLong(),
        )

        val headers = HashMap(call.argument<Map<String, String>>("headers") ?: emptyMap())
        val wantAccel = live && hls && call.argument<Boolean>("liveAccel") == true
        // A reopen of the same room keeps its accelerator, nodes and cache.
        val kept = liveAccel?.takeIf { wantAccel && it.serves(video) }
        if (kept == null) liveAccel?.close()
        val accel = kept ?: if (wantAccel) {
            TvLiveAccel(
                TvLiveHttp(HashMap(headers)) { SystemClock.elapsedRealtime() },
                call.argument<List<String>>("liveHosts") ?: emptyList(),
                now = { SystemClock.elapsedRealtime() },
                log = { Log.i(TAG, "liveAccel $it") },
            )
        } else {
            null
        }
        liveAccel = accel
        val http = DefaultHttpDataSource.Factory().setAllowCrossProtocolRedirects(true)
        headers.remove("User-Agent")?.let { http.setUserAgent(it) }
        http.setDefaultRequestProperties(headers)
        val isLive = live
        val upstream = DataSource.Factory {
            val direct = RangeZeroDataSource(http.createDataSource(), isLive)
            if (accel == null) direct else LiveAccelDataSource(direct, accel)
        }
        val data = DefaultDataSource.Factory(context, upstream)

        val source: MediaSource = if (hls) {
            HlsMediaSource.Factory(data)
                .apply { if (live) setPlaylistParserFactory(LiveEdgePlaylistParserFactory(accel)) }
                .createMediaSource(MediaItem.fromUri(video))
        } else {
            val progressive = ProgressiveMediaSource.Factory(data)
            val videoSource = progressive.createMediaSource(MediaItem.fromUri(video))
            if (audio == null) {
                videoSource
            } else {
                MergingMediaSource(videoSource, progressive.createMediaSource(MediaItem.fromUri(audio)))
            }
        }

        gen = call.argument<Int>("gen")!!
        openedAt = SystemClock.elapsedRealtime()
        // The decoder names stay: Media3 may keep both codecs for this open,
        // and then no decoder-initialized event names them (`R39`, `V22`).
        // A release clears its own name.
        dropped = 0
        lastPosition = longArrayOf(-1, -1, -1)
        rateFrames = -1
        frameWatch.reset()
        // 听视频's switch lasts until the next open.
        setVideoEnabled(true)
        opening = true
        try {
            if (live) {
                // A live room starts at its live edge.
                p.setMediaSource(source)
            } else {
                p.setMediaSource(source, call.argument<Number>("startMs")?.toLong() ?: 0L)
            }
            p.repeatMode = Player.REPEAT_MODE_OFF
            p.playWhenReady = call.argument<Boolean>("play") ?: true
            p.prepare()
        } finally {
            opening = false
        }
        sendState()
        Log.i(TAG, "open gen=$gen live=$live hls=$hls audio=${audio != null} maxPixels=$maxPixels tryAnyway=$tryAnyway liveAccel=${accel != null}")
    }

    /**
     * 听视频 during a video: the video track off (audio only) or back on. A
     * video track left out this way isn't a refusal (see onTracksChanged).
     */
    private fun setVideoEnabled(on: Boolean) {
        val p = player ?: return
        p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
            .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, !on)
            .build()
    }

    /** `mode` is `off`, `loudness` (gainDb, ceilingDb) or `dynamic`. */
    private fun setNormalization(call: MethodCall) {
        fun num(key: String) = call.argument<Number>(key)!!.toDouble()
        Log.i(TAG, "normalization ${call.arguments}")
        when (call.argument<String>("mode")) {
            "loudness" -> {
                dynamic.current = null
                loudness.current = TvExoLoudnessProcessor.Settings(num("gainDb"), num("ceilingDb"))
            }
            "dynamic" -> {
                loudness.current = null
                dynamic.current = TvExoDynamicNormalizer.Settings.of(
                    frameMs = num("frameMs"),
                    window = num("window"),
                    targetRms = num("targetRms"),
                    peak = num("peak"),
                    maxGain = num("maxGain"),
                )
            }
            else -> {
                loudness.current = null
                dynamic.current = null
            }
        }
    }

    private fun release() {
        main.removeCallbacks(ticker)
        frameWatch.reset()
        liveAccel?.close()
        liveAccel = null
        player?.let {
            it.removeListener(listener)
            it.removeAnalyticsListener(analytics)
            it.release()
            Log.i(TAG, "released")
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
    ) : DataSource {
        override fun addTransferListener(transferListener: TransferListener) =
            inner.addTransferListener(transferListener)

        override fun open(dataSpec: DataSpec): Long {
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
     * A live room's segments from [TvLiveAccel] (`M19.2`): a whole segment it
     * takes is served from memory; anything else, or a failure there, goes
     * to [inner] as Media3 made it.
     */
    private class LiveAccelDataSource(
        private val inner: DataSource,
        private val accel: TvLiveAccel,
    ) : DataSource {
        private var bytes: ByteArray? = null
        private var read = 0
        private var uri: Uri? = null

        override fun addTransferListener(transferListener: TransferListener) =
            inner.addTransferListener(transferListener)

        override fun open(dataSpec: DataSpec): Long {
            val url = dataSpec.uri.toString()
            if (dataSpec.position == 0L && dataSpec.length == C.LENGTH_UNSET.toLong() && accel.handles(url)) {
                val got = try {
                    accel.fetch(url)
                } catch (_: InterruptedException) {
                    // Media3 cancels a load by interrupting its thread.
                    Thread.currentThread().interrupt()
                    throw InterruptedIOException()
                }
                if (got != null) {
                    bytes = got
                    read = 0
                    uri = dataSpec.uri
                    return got.size.toLong()
                }
            }
            return inner.open(dataSpec)
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            val b = bytes ?: return inner.read(buffer, offset, length)
            if (length == 0) return 0
            if (read >= b.size) return C.RESULT_END_OF_INPUT
            val n = minOf(length, b.size - read)
            System.arraycopy(b, read, buffer, offset, n)
            read += n
            return n
        }

        override fun getUri(): Uri? = if (bytes != null) uri else inner.uri

        override fun getResponseHeaders(): Map<String, List<String>> =
            if (bytes != null) emptyMap() else inner.responseHeaders

        override fun close() {
            if (bytes != null) {
                bytes = null
                uri = null
            } else {
                inner.close()
            }
        }
    }

    /**
     * A live room's playlists without `#EXT-X-START` (see
     * [TvExoRules.withoutStartTag]), so playback starts near the live edge;
     * each one also goes to [accel], which fetches what it announces.
     */
    private class LiveEdgePlaylistParserFactory(
        private val accel: TvLiveAccel?,
    ) : HlsPlaylistParserFactory {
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
                accel?.onPlaylist(uri.toString(), text)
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

        override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) = sendState()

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
            val videoOff = player?.trackSelectionParameters
                ?.disabledTrackTypes?.contains(C.TRACK_TYPE_VIDEO) == true
            if (f != null && !videoSelected && !videoOff) {
                val dv = f.sampleMimeType == MimeTypes.VIDEO_DOLBY_VISION
                val reason = refusal(f, fits(f))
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
        }

        override fun onAudioCodecError(eventTime: AnalyticsListener.EventTime, audioCodecError: Exception) {
            Log.w(TAG, "audioCodecError ${audioCodecError.javaClass.simpleName}: ${redact(audioCodecError.message ?: "")}")
        }

        override fun onAudioSinkError(eventTime: AnalyticsListener.EventTime, audioSinkError: Exception) {
            Log.w(TAG, "audioSinkError ${audioSinkError.javaClass.simpleName}: ${redact(audioSinkError.message ?: "")}")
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
        val dvDecoder = videoDecoder?.let { name -> dolbyVisionDecoders().any { it.name == name } } ?: false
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

    private fun sendState() {
        val p = player ?: return
        if (opening) return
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

    private fun send(type: String, args: Map<String, Any?>) {
        channel.invokeMethod(type, args + ("gen" to gen))
    }

    /** For 播放信息 and the device runs. */
    private fun stats(): Map<String, Any?> {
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
            "liveAccel" to liveAccel?.stats(),
            "liveAccelHosts" to liveAccel?.hosts(),
        )
    }

    // ---- Decoders ----

    private fun dolbyVisionDecoders(): List<MediaCodecInfo> = try {
        MediaCodecUtil.getDecoderInfos(MimeTypes.VIDEO_DOLBY_VISION, false, false)
    } catch (_: MediaCodecUtil.DecoderQueryException) {
        emptyList()
    }

    /** Whether a Dolby Vision decoder declares [format]'s exact profile. */
    private fun dolbyVisionDeclared(format: Format): Boolean {
        val profile = MediaCodecUtil.getCodecProfileAndLevel(format)?.first ?: return false
        return dolbyVisionDecoders().any { d -> d.profileLevels.any { it.profile == profile } }
    }

    /**
     * Whether a hardware decoder declares [format]: the stream's profile with
     * a level at least the stream's, then the size and frame-rate ranges Android's capabilities
     * declare, without performance points (M17.9). The size is aligned up as
     * Media3 aligns it, so a 3996-wide stream isn't refused for alignment.
     */
    private fun withinDeclared(format: Format): Boolean {
        val mime = format.sampleMimeType ?: return false
        val w = format.width
        val h = format.height
        if (w <= 0 || h <= 0) return false
        val infos = try {
            MediaCodecUtil.getDecoderInfos(mime, false, false)
        } catch (_: MediaCodecUtil.DecoderQueryException) {
            return false
        }
        val pl = MediaCodecUtil.getCodecProfileAndLevel(format) ?: return false
        val profile = pl.first
        val level = pl.second
        val fps = format.frameRate
        val found = infos.firstOrNull { d ->
            val video = d.capabilities?.videoCapabilities
            val takes = d.profileLevels.any { it.profile == profile && it.level >= level }
            if (!d.hardwareAccelerated || video == null || !takes) {
                false
            } else {
                val wa = video.widthAlignment
                val ha = video.heightAlignment
                val aw = (w + wa - 1) / wa * wa
                val ah = (h + ha - 1) / ha * ha
                if (fps > 0) {
                    video.areSizeAndRateSupported(aw, ah, floor(fps.toDouble()))
                } else {
                    video.isSizeSupported(aw, ah)
                }
            }
        }
        if (found != null) {
            Log.i(TAG, "declared ${format.codecs} ${w}x$h@$fps by ${found.name}")
        }
        return found != null
    }

    /** The video decoders and what each declares, for Dart and 播放信息. */
    private fun decoders(): List<Map<String, Any?>> =
        VIDEO_MIMES.flatMap { mime ->
            val infos = try {
                MediaCodecUtil.getDecoderInfos(mime, false, false)
            } catch (_: MediaCodecUtil.DecoderQueryException) {
                emptyList()
            }
            infos.map { d ->
                val video = d.capabilities?.videoCapabilities
                mapOf(
                    "name" to d.name,
                    "mime" to mime,
                    "hardware" to d.hardwareAccelerated,
                    "maxWidth" to video?.supportedWidths?.upper,
                    "maxHeight" to video?.supportedHeights?.upper,
                    "profileLevels" to d.profileLevels.map { listOf(it.profile, it.level) },
                )
            }
        }

    /**
     * For each stream Dart may pick (`codecs`, `width`, `height`, `frameRate`):
     * `support`, which is `yes`, `dolbyVision`, `baseLayer` (Profile 8's HEVC
     * layer) or `no`, by the same rule the renderer applies, so the quality
     * list never offers a stream past what its decoder declares; `decoder`,
     * the decoder Media3 would start; and for `no`, `reason` ([refusal]), so
     * the quality list, 解码格式 and the failure screen say why (M17.10).
     */
    private fun supports(streams: List<*>): List<Map<String, Any?>> = streams.map { item ->
        val s = item as Map<*, *>
        val codecs = s["codecs"] as? String
        val mime = MimeTypes.getVideoMediaMimeType(codecs)
        if (mime == null) {
            mapOf("support" to "no", "reason" to mapOf("kind" to "noDecoder"))
        } else {
            val format = Format.Builder()
                .setSampleMimeType(mime)
                .setCodecs(codecs)
                .setWidth((s["width"] as? Number)?.toInt() ?: Format.NO_VALUE)
                .setHeight((s["height"] as? Number)?.toInt() ?: Format.NO_VALUE)
                .setFrameRate((s["frameRate"] as? Number)?.toFloat() ?: Format.NO_VALUE.toFloat())
                .build()
            val dv = mime == MimeTypes.VIDEO_DOLBY_VISION
            val declared = dv && dolbyVisionDeclared(format)
            val media3 = RendererCapabilities.getFormatSupport(
                MediaCodecVideoRenderer.supportsFormat(context, MediaCodecSelector.DEFAULT, format),
            )
            val support = TvExoRules.videoFormatSupport(
                media3,
                dv,
                TvExoRules.dolbyVisionProfile(codecs),
                declared,
                withinDeclared = media3 == C.FORMAT_EXCEEDS_CAPABILITIES && !dv &&
                    withinDeclared(format),
            )
            val name = TvExoRules.supportName(support, dv, declared)
            if (name == "no") {
                val reason = refusal(format, true) + ("tryable" to TvExoRules.tryable(media3, dv))
                Log.i(TAG, "supports $codecs ${format.width}x${format.height}@${format.frameRate}: no $reason")
                mapOf("support" to name, "reason" to reason)
            } else {
                mapOf("support" to name, "decoder" to decoderFor(format, name))
            }
        }
    }

    /** The decoder Media3 would start for a stream [supports] accepts. */
    private fun decoderFor(format: Format, support: String): String? {
        val mime = if (support == "baseLayer") MimeTypes.VIDEO_H265 else format.sampleMimeType ?: return null
        val infos = decoderInfos(mime)
        if (support == "dolbyVision") {
            val profile = MediaCodecUtil.getCodecProfileAndLevel(format)?.first
            return infos.firstOrNull { d -> d.profileLevels.any { it.profile == profile } }?.name
        }
        return try {
            MediaCodecUtil.getDecoderInfosSortedByFormatSupport(context, infos, format).firstOrNull()?.name
        } catch (_: Throwable) {
            infos.firstOrNull()?.name
        }
    }

    private fun decoderInfos(mime: String): List<MediaCodecInfo> = try {
        MediaCodecUtil.getDecoderInfos(mime, false, false)
    } catch (_: MediaCodecUtil.DecoderQueryException) {
        emptyList()
    }

    private fun fits(format: Format): Boolean {
        val limit = maxPixels
        return limit <= 0 || format.width <= 0 || format.height <= 0 ||
            format.width.toLong() * format.height <= limit
    }

    /**
     * Why [format] can't play here, from what the decoders declare (M17.10),
     * checked in the order a stream meets them: a decoder for the codec, the
     * profile, the level, the size (aligned, as Media3 aligns it), then the
     * frame rate at that size. Hardware decoders are asked when there are
     * any. `kind` is `limit` (the dev page's cap), `noDecoder`, `dvProfile`,
     * `profile`, `level`, `size`, `rate`, `software` (only software decoders,
     * which declare it, but [withinDeclared] takes only hardware ones past
     * Media3's check) or `unknown`; with the decoder's
     * name and what it declares (`maxLevel`, `maxWidth`, `maxHeight`,
     * `maxFps`) and the stream's own `profile` and `level`, as Android's
     * `CodecProfileLevel` numbers. Dart words it.
     */
    private fun refusal(format: Format, fits: Boolean): Map<String, Any?> {
        if (!fits) return mapOf("kind" to "limit")
        val mime = format.sampleMimeType ?: return mapOf("kind" to "noDecoder")
        if (mime == MimeTypes.VIDEO_DOLBY_VISION) {
            return mapOf(
                "kind" to "dvProfile",
                "dvProfile" to TvExoRules.dolbyVisionProfile(format.codecs),
                "dvDecoders" to dolbyVisionDecoders().size,
            )
        }
        val all = decoderInfos(mime)
        if (all.isEmpty()) return mapOf("kind" to "noDecoder")
        val infos = all.filter { it.hardwareAccelerated }.ifEmpty { all }
        val pl = MediaCodecUtil.getCodecProfileAndLevel(format)
            ?: return mapOf("kind" to "unknown", "decoder" to infos.first().name)
        val profile = pl.first
        val level = pl.second
        val base = mapOf("profile" to profile, "level" to level)
        val withProfile = infos.filter { d -> d.profileLevels.any { it.profile == profile } }
        if (withProfile.isEmpty()) {
            return base + mapOf("kind" to "profile", "decoder" to infos.first().name)
        }
        fun maxLevel(d: MediaCodecInfo) =
            d.profileLevels.filter { it.profile == profile }.maxOf { it.level }
        val withLevel = withProfile.filter { maxLevel(it) >= level }
        if (withLevel.isEmpty()) {
            val d = withProfile.maxBy(::maxLevel)
            return base + mapOf("kind" to "level", "decoder" to d.name, "maxLevel" to maxLevel(d))
        }
        val w = format.width
        val h = format.height
        val first = withLevel.first()
        val firstVideo = first.capabilities?.videoCapabilities
        if (w <= 0 || h <= 0) return base + mapOf("kind" to "unknown", "decoder" to first.name)
        fun aligned(d: MediaCodecInfo): Pair<Int, Int>? {
            val v = d.capabilities?.videoCapabilities ?: return null
            val wa = v.widthAlignment
            val ha = v.heightAlignment
            return Pair((w + wa - 1) / wa * wa, (h + ha - 1) / ha * ha)
        }
        val sized = withLevel.filter { d ->
            val a = aligned(d)
            a != null && d.capabilities?.videoCapabilities?.isSizeSupported(a.first, a.second) == true
        }
        if (sized.isEmpty()) {
            return base + mapOf(
                "kind" to "size",
                "decoder" to first.name,
                "maxWidth" to firstVideo?.supportedWidths?.upper,
                "maxHeight" to firstVideo?.supportedHeights?.upper,
            )
        }
        val fps = format.frameRate
        if (fps > 0) {
            val rated = sized.filter { d ->
                val a = aligned(d)!!
                d.capabilities?.videoCapabilities
                    ?.areSizeAndRateSupported(a.first, a.second, floor(fps.toDouble())) == true
            }
            if (rated.isEmpty()) {
                val d = sized.first()
                val a = aligned(d)!!
                val maxFps = try {
                    d.capabilities?.videoCapabilities?.getSupportedFrameRatesFor(a.first, a.second)?.upper
                } catch (_: Throwable) {
                    null
                }
                return base + mapOf("kind" to "rate", "decoder" to d.name, "maxFps" to maxFps)
            }
        }
        // Past every check: with no hardware decoder, that is why (`M19.16`,
        // lead 19).
        val kind = if (all.none { it.hardwareAccelerated }) "software" else "unknown"
        return base + mapOf("kind" to kind, "decoder" to sized.first().name)
    }

    /**
     * For each audio stream's `codecs` (音质, M17.10): `passthrough` when the
     * audio output takes it undecoded (杜比全景声 and E-AC-3 over eARC, so it
     * isn't normalized), `decode` when a decoder here takes it, `no` when
     * neither does.
     */
    private fun audioSupport(codecs: List<*>): List<String> {
        val attributes = AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MOVIE)
            .build()
        val capabilities = try {
            AudioCapabilities.getCapabilities(context, attributes, null)
        } catch (_: Throwable) {
            null
        }
        return codecs.map { item ->
            val c = item as? String
            val mime = MimeTypes.getAudioMediaMimeType(c)
            if (mime == null) {
                "no"
            } else {
                val encoded = MimeTypes.getEncoding(mime, c) != C.ENCODING_INVALID &&
                    mime != MimeTypes.AUDIO_AAC && mime != MimeTypes.AUDIO_FLAC
                val format = Format.Builder()
                    .setSampleMimeType(mime)
                    .setCodecs(c)
                    .setChannelCount(if (encoded) 6 else 2)
                    .setSampleRate(48000)
                    .build()
                when {
                    encoded && capabilities?.isPassthroughPlaybackSupported(format, attributes) == true -> "passthrough"
                    decoderInfos(mime).isNotEmpty() -> "decode"
                    else -> "no"
                }
            }
        }
    }

    /**
     * Everything this TV can decode and show, for the 解码能力 page in
     * settings (M17.10): each video decoder with its profiles (each at its
     * highest level, as Android's constants), its size range and the frame
     * rate it declares at 1080p, 4K and 8K; each audio decoder; which encoded
     * audio the output takes undecoded; and the display's mode and HDR types.
     */
    private fun capabilities(): Map<String, Any?> {
        val video = CAPABILITY_VIDEO_MIMES.flatMap { mime ->
            decoderInfos(mime).map { d ->
                val v = d.capabilities?.videoCapabilities
                fun rate(w: Int, h: Int): Double? = try {
                    if (v != null && v.isSizeSupported(w, h)) v.getSupportedFrameRatesFor(w, h).upper else null
                } catch (_: Throwable) {
                    null
                }
                mapOf(
                    "name" to d.name,
                    "mime" to mime,
                    "hardware" to d.hardwareAccelerated,
                    "software" to d.softwareOnly,
                    "vendor" to d.vendor,
                    "minWidth" to v?.supportedWidths?.lower,
                    "maxWidth" to v?.supportedWidths?.upper,
                    "maxHeight" to v?.supportedHeights?.upper,
                    "profiles" to d.profileLevels.groupBy { it.profile }
                        .map { (profile, levels) -> listOf(profile, levels.maxOf { it.level }) },
                    "fps1080" to rate(1920, 1080),
                    "fps2160" to rate(3840, 2160),
                    "fps4320" to rate(7680, 4320),
                )
            }
        }
        val audio = CAPABILITY_AUDIO_MIMES.flatMap { mime ->
            decoderInfos(mime).map { d ->
                val a = d.capabilities?.audioCapabilities
                mapOf(
                    "name" to d.name,
                    "mime" to mime,
                    "hardware" to d.hardwareAccelerated,
                    "maxChannels" to a?.maxInputChannelCount,
                    "maxSampleRate" to a?.supportedSampleRateRanges?.maxOfOrNull { it.upper },
                )
            }
        }
        val attributes = AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MOVIE)
            .build()
        val output = try {
            AudioCapabilities.getCapabilities(context, attributes, null)
        } catch (_: Throwable) {
            null
        }
        val passthrough = PASSTHROUGH_ENCODINGS.mapValues { (_, encoding) ->
            output?.supportsEncoding(encoding) ?: false
        }
        return mapOf(
            "video" to video,
            "audio" to audio,
            "passthrough" to passthrough,
            "maxChannels" to output?.maxChannelCount,
        )
    }

    /** The display's part of [capabilities], read on the main thread. */
    private fun displayCapabilities(): Map<String, Any?> {
        @Suppress("DEPRECATION")
        val mode = try {
            activity.windowManager.defaultDisplay.mode
        } catch (_: Throwable) {
            null
        }
        @Suppress("DEPRECATION")
        val modes = try {
            activity.windowManager.defaultDisplay.supportedModes.map {
                listOf(it.physicalWidth, it.physicalHeight, it.refreshRate.toDouble())
            }
        } catch (_: Throwable) {
            emptyList()
        }
        return mapOf(
            "displayHdr" to displayHdrTypes(),
            "display" to mode?.let { listOf(it.physicalWidth, it.physicalHeight, it.refreshRate.toDouble()) },
            "modes" to modes,
        )
    }

    /**
     * Runs a decoder query on [codecThread], off the main thread (M19.6).
     * Android builds its codec list through the TV's `media.player` service,
     * and when that service hangs the call never returns: on the main thread
     * the app froze until the ANR killed it (`R41`). A query that finds the
     * codec thread still waiting after [CODEC_STUCK_MS] answers
     * [MEDIA_SERVICE_HUNG] at once, and Dart gives up on its own after a
     * timeout of its own.
     */
    private fun offMain(method: String, result: MethodChannel.Result, query: () -> Any?) {
        val since = codecQuerySince
        if (since != 0L && SystemClock.elapsedRealtime() - since > CODEC_STUCK_MS) {
            Log.w(TAG, "$method: a decoder query has waited ${SystemClock.elapsedRealtime() - since} ms")
            result.error(MEDIA_SERVICE_HUNG, "media service not answering", null)
            return
        }
        codecThread.execute {
            codecQuerySince = SystemClock.elapsedRealtime()
            val answer = runCatching(query)
            codecQuerySince = 0L
            main.post {
                answer.fold(
                    { result.success(it) },
                    { e ->
                        Log.e(TAG, "$method failed", e)
                        result.error("exo", e.toString(), null)
                    },
                )
            }
        }
    }

    /**
     * The HDR types the display reports, as `Display.HdrCapabilities`
     * numbers (1 Dolby Vision, 2 HDR10, 3 HLG, 4 HDR10+), for the quality
     * list (M17.9). Empty when it reports none or can't be read.
     */
    @Suppress("DEPRECATION")
    private fun displayHdrTypes(): List<Int> = try {
        val display = activity.windowManager.defaultDisplay
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            display.mode.supportedHdrTypes.toList()
        } else {
            display.hdrCapabilities?.supportedHdrTypes?.toList() ?: emptyList()
        }
    } catch (_: Throwable) {
        emptyList()
    }

    /**
     * The audio renderer. A FLAC stream with no input size from its
     * container (DASH's fragmented MP4) gets one from its STREAMINFO
     * ([TvExoRules.flacMaxInputSize], `M19.16`). The decoder's default 32 KB
     * failed a Hi-Res video at its first larger frame.
     */
    private class SizedAudioRenderer(
        context: Context,
        factory: MediaCodecAdapter.Factory,
        selector: MediaCodecSelector,
        fallback: Boolean,
        handler: Handler,
        listener: AudioRendererEventListener,
        sink: AudioSink,
    ) : MediaCodecAudioRenderer(context, factory, selector, fallback, handler, listener, sink) {
        override fun getCodecMaxInputSize(
            codecInfo: MediaCodecInfo,
            format: Format,
            streamFormats: Array<Format>,
        ): Int {
            val size = super.getCodecMaxInputSize(codecInfo, format, streamFormats)
            if (size != Format.NO_VALUE || format.sampleMimeType != MimeTypes.AUDIO_FLAC) return size
            return TvExoRules.flacMaxInputSize(format.initializationData.firstOrNull()).also {
                Log.i(TAG, "flac maxInputSize=$it by ${codecInfo.name}")
            }
        }
    }

    /**
     * The video renderer: no placeholder surface (M17.2, decision 3), and
     * [TvExoRules.videoFormatSupport] decides during track selection.
     */
    private inner class PlaneVideoRenderer(
        builder: MediaCodecVideoRenderer.Builder,
    ) : MediaCodecVideoRenderer(builder) {
        override fun shouldUsePlaceholderSurface(codecInfo: MediaCodecInfo): Boolean = false

        // On the TV a lost surface releases the decoder (`M17.6` decision 3).
        // On API 35 and up, Media3 would keep it running on a detached surface
        // instead (`V27`, M19.8), which phones and tablets take (`M20.5`).
        override fun shouldUseDetachedSurface(codecInfo: MediaCodecInfo): Boolean =
            (keepDecoder && super.shouldUseDetachedSurface(codecInfo))
                .also { detachedSurface = it }

        override fun supportsFormat(mediaCodecSelector: MediaCodecSelector, format: Format): Int {
            val support = super.supportsFormat(mediaCodecSelector, format)
            val media3 = RendererCapabilities.getFormatSupport(support)
            val dv = format.sampleMimeType == MimeTypes.VIDEO_DOLBY_VISION
            val declared = dv && dolbyVisionDeclared(format)
            val decided = TvExoRules.videoFormatSupport(
                media3,
                dv,
                TvExoRules.dolbyVisionProfile(format.codecs),
                declared,
                fits(format),
                withinDeclared = media3 == C.FORMAT_EXCEEDS_CAPABILITIES && !dv &&
                    withinDeclared(format),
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

    // ---- The surface under Flutter's view ----

    private val surfaceCallback = object : SurfaceHolder.Callback {
        override fun surfaceCreated(holder: SurfaceHolder) {
            surfaces.add(holder.surface)
            bind(holder.surface)
        }

        override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {}

        override fun surfaceDestroyed(holder: SurfaceHolder) {
            val surface = holder.surface
            surfaces.remove(surface)
            if (bound === surface) {
                // The decoder goes with the surface; the player stays.
                player?.clearVideoSurface(surface)
                bound = null
                surfaceLost = surfaces.isEmpty() &&
                    TvExoRules.seekOnRebind(keepDecoder, detachedSurface, live, player?.playbackState)
                surfaces.lastOrNull()?.let(::bind)
            }
            Log.i(TAG, "surfaceDestroyed left=${surfaces.size} surface=${TvExoRules.surfaceId(surface)}")
        }
    }

    private fun bind(surface: Surface) {
        bound = surface
        val p = player
        p?.setVideoSurface(surface)
        // A phone whose decoder went with the surface (Home, split screen):
        // the new decoder would show nothing until the next keyframe, up to
        // 4.2 s on `<phone>` (`M20.8`). A seek to where it plays decodes from
        // the keyframe the buffer kept, so the picture is back at once. Off
        // on the TV, and where the decoder stayed on a detached surface.
        val seek = surfaceLost && p != null &&
            TvExoRules.seekOnRebind(keepDecoder, detachedSurface, live, p.playbackState)
        surfaceLost = false
        if (seek) p?.let { it.seekTo(it.currentPosition) }
        Log.i(TAG, "surfaceBound player=${p != null} seek=$seek surface=${TvExoRules.surfaceId(surface)}")
    }

    /**
     * Who made the SoC, for `M19.1`'s default in Dart: MediaTek's TV picture
     * logic draws a source it doesn't call wide in the middle 3/4 of the layer
     * on 图像比例 自动. `Build.HARDWARE` before Android 12 or when unknown.
     */
    private fun socMaker(): String {
        val maker = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Build.SOC_MANUFACTURER
        } else {
            Build.UNKNOWN
        }
        return if (maker.isNullOrBlank() || maker == Build.UNKNOWN) Build.HARDWARE else maker
    }

    /**
     * The `SurfaceView` under Flutter's view, at the rect in pixels; null lets
     * it go. `lw` and `lh`, when sent, are the hole's own size before a
     * transform such as a pinch zoom (`M20.7`): the view keeps that layout
     * size, so its surface isn't resized, and a scale and a translation put
     * it at the rect. A view's transform moves a `SurfaceView`'s surface in
     * step with the frame since Android 7, with no layout pass. A move alone
     * is a translation too, so a route's slide doesn't lay out each frame.
     */
    private fun layerRect(rect: Map<*, *>?) {
        main.removeCallbacks(hideLayer)
        lastRect = rect
        if (rect == null) {
            // A route change sends null and then a new rect, so wait a moment.
            main.postDelayed(hideLayer, HIDE_DELAY_MS)
            return
        }
        val content = activity.findViewById<ViewGroup>(android.R.id.content)
        val view = layer ?: SurfaceView(activity).also {
            // D-pad focus stays in Flutter.
            it.isFocusable = false
            it.isFocusableInTouchMode = false
            it.holder.addCallback(surfaceCallback)
            layer = it
            content.addView(it, 0, FrameLayout.LayoutParams(1, 1))
        }
        val left = (rect["l"] as Number).toInt()
        val top = (rect["t"] as Number).toInt()
        val width = (rect["w"] as Number).toInt()
        val height = (rect["h"] as Number).toInt()
        val layoutWidth = (rect["lw"] as? Number)?.toInt() ?: width
        val layoutHeight = (rect["lh"] as? Number)?.toInt() ?: height
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N || layoutWidth <= 0 || layoutHeight <= 0) {
            view.layoutParams = FrameLayout.LayoutParams(width, height).apply {
                leftMargin = left
                topMargin = top
            }
        } else {
            val params = view.layoutParams as? FrameLayout.LayoutParams
            if (params == null || params.width != layoutWidth || params.height != layoutHeight ||
                params.leftMargin != 0 || params.topMargin != 0
            ) {
                view.layoutParams = FrameLayout.LayoutParams(layoutWidth, layoutHeight)
            }
            view.pivotX = 0f
            view.pivotY = 0f
            view.translationX = left.toFloat()
            view.translationY = top.toFloat()
            view.scaleX = width.toFloat() / layoutWidth
            view.scaleY = height.toFloat() / layoutHeight
        }
        view.visibility = View.VISIBLE
    }

    /**
     * Makes Flutter's own surface see-through, or opaque again, while the app
     * runs. Opaque waits while the layer is still shown (its hide is delayed,
     * see [layerRect]), and a new player view in that time cancels it.
     */
    private fun setTransparent(on: Boolean): Boolean {
        transparent = on
        if (!on && layer?.visibility == View.VISIBLE) {
            opaquePending = true
            // Dart sends the null rect first; make sure the hide is coming.
            main.removeCallbacks(hideLayer)
            main.postDelayed(hideLayer, HIDE_DELAY_MS)
            return true
        }
        opaquePending = false
        return applyTransparent(on)
    }

    private fun applyTransparent(on: Boolean): Boolean {
        val content = activity.findViewById<ViewGroup>(android.R.id.content)
        val flutter = findFlutterSurface(content) ?: return false
        flutter.holder.setFormat(if (on) PixelFormat.TRANSPARENT else PixelFormat.OPAQUE)
        flutter.setZOrderOnTop(on)
        behindHole(content, on)
        return true
    }

    /** The content view's own background, kept while [behindHole] is black. */
    private var contentBackground: Drawable? = null
    private var blackBehind = false

    /**
     * Black behind Flutter's see-through surface while a player view is
     * mounted (`M20.8`). Where the hole is but the layer isn't yet, as when
     * a pinch zoom or a route's slide moves the hole a frame ahead of the
     * layer, the window shows through: the theme's background, white on a
     * phone in light mode (the user, 2026-12-06). Black there reads as the
     * video's own edge. Flutter's UI covers everything outside the hole, so
     * nothing else changes.
     */
    private fun behindHole(content: ViewGroup, on: Boolean) {
        if (on == blackBehind) return
        if (on) {
            contentBackground = content.background
            content.background = ColorDrawable(Color.BLACK)
        } else {
            content.background = contentBackground
            contentBackground = null
        }
        blackBehind = on
    }

    private fun findFlutterSurface(view: View): FlutterSurfaceView? {
        if (view is FlutterSurfaceView) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                findFlutterSurface(view.getChildAt(i))?.let { return it }
            }
        }
        return null
    }

    /**
     * A new activity on this engine (`F6`, M19.6). `MainActivity` runs on
     * audio_service's cached engine, so Dart and this player outlive a
     * re-created activity (a configuration change, or 不保留活动). The old
     * activity's layer went with it, and Dart, which already sent its rect,
     * won't send it again: the layer comes back at the last rect, and
     * Flutter's new surface is made see-through again, once the new
     * activity has its views.
     */
    private fun attach(newActivity: Activity) {
        if (newActivity === activity) return
        Log.i(TAG, "attach: activity re-created, player=${player != null} rect=${lastRect != null}")
        main.removeCallbacks(hideLayer)
        layer?.let { old ->
            old.holder.removeCallback(surfaceCallback)
            (old.parent as? ViewGroup)?.removeView(old)
        }
        layer = null
        bound?.let { player?.clearVideoSurface(it) }
        bound = null
        surfaces.clear()
        opaquePending = false
        // The new activity's content view has its own background.
        blackBehind = false
        contentBackground = null
        activity = newActivity
        main.post {
            if (activity !== newActivity) return@post
            lastRect?.let(::layerRect)
            if (transparent) applyTransparent(true)
        }
    }

    /** The dev build's test page, asked for with `--es tv_exo_test` at launch. */
    private fun takeTestRequest(): String? {
        if (!activity.packageName.endsWith(".dev")) return null
        val intent = activity.intent ?: return null
        return intent.getStringExtra(TEST_EXTRA).also { intent.removeExtra(TEST_EXTRA) }
    }

    companion object {
        private const val TAG = "TvExoPlayer"
        private const val CHANNEL = "com.example.piliplus/tv_exo"
        private const val TEST_EXTRA = "tv_exo_test"
        // Positions while they change: subtitles change on these, so at most
        // this late (M19.10; it was 250 ms). The danmaku buckets a tick steps
        // over are fed in Dart (`TvExoPlayer.danmakuSkipped`).
        private const val POSITION_MS = 100L
        private const val HIDE_DELAY_MS = 500L
        private const val RATE_WINDOW_MS = 2000L
        private const val MAX_DROPPED_TO_NOTIFY = 50

        private val CAPABILITY_VIDEO_MIMES = listOf(
            MimeTypes.VIDEO_H264,
            MimeTypes.VIDEO_H265,
            MimeTypes.VIDEO_AV1,
            MimeTypes.VIDEO_DOLBY_VISION,
            MimeTypes.VIDEO_VP9,
        )

        private val CAPABILITY_AUDIO_MIMES = listOf(
            MimeTypes.AUDIO_AAC,
            MimeTypes.AUDIO_FLAC,
            MimeTypes.AUDIO_E_AC3,
            MimeTypes.AUDIO_E_AC3_JOC,
            MimeTypes.AUDIO_AC3,
            MimeTypes.AUDIO_AC4,
            MimeTypes.AUDIO_OPUS,
            MimeTypes.AUDIO_MPEG,
            MimeTypes.AUDIO_DTS,
        )

        /** Encoded audio the output may take undecoded, by Dart's key. */
        private val PASSTHROUGH_ENCODINGS = linkedMapOf(
            "eac3joc" to C.ENCODING_E_AC3_JOC,
            "eac3" to C.ENCODING_E_AC3,
            "ac3" to C.ENCODING_AC3,
            "ac4" to C.ENCODING_AC4,
            "dts" to C.ENCODING_DTS,
            "dtshd" to C.ENCODING_DTS_HD,
            "truehd" to C.ENCODING_DOLBY_TRUEHD,
        )

        private val VIDEO_MIMES = listOf(
            MimeTypes.VIDEO_H264,
            MimeTypes.VIDEO_H265,
            MimeTypes.VIDEO_AV1,
            MimeTypes.VIDEO_DOLBY_VISION,
        )

        /** What Dart's `TvExoPlayer.mediaServiceHungCode` matches. */
        private const val MEDIA_SERVICE_HUNG = "mediaServiceHung"
        private const val CODEC_STUCK_MS = 5000L

        /**
         * One thread for every decoder query ([offMain]): a hung service
         * holds it, and the queries behind it wait or fail at once instead
         * of each taking a thread of their own.
         */
        private val codecThread = Executors.newSingleThreadExecutor { r ->
            Thread(r, "TvExoCodecs").apply { isDaemon = true }
        }

        /** When the running decoder query started, or 0 when none runs. */
        @Volatile
        private var codecQuerySince = 0L

        /** One player per engine, so a re-created activity finds it (`F6`). */
        private val players = WeakHashMap<FlutterEngine, TvExoPlayer>()

        fun register(flutterEngine: FlutterEngine, activity: Activity) {
            players[flutterEngine]?.let {
                it.attach(activity)
                return
            }
            val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            val exo = TvExoPlayer(activity, channel)
            channel.setMethodCallHandler(exo)
            players[flutterEngine] = exo
            flutterEngine.addEngineLifecycleListener(
                object : FlutterEngine.EngineLifecycleListener {
                    // A hot restart: Dart starts over and makes a new player.
                    override fun onPreEngineRestart() = exo.release()

                    override fun onEngineWillDestroy() {
                        exo.release()
                        players.remove(flutterEngine)
                    }
                },
            )
        }

        /**
         * Releases every player and its decoders, for 退出应用 and 重启应用,
         * which end the process: a process killed while holding hardware
         * decoders is the suspected trigger of the TV's media service hang
         * (M19.6).
         */
        fun releaseAll() {
            players.values.forEach { it.release() }
        }

        // Stream URLs carry signed query strings.
        private fun redact(text: String): String = text.replace(Regex("\\?[^ ]*"), "?…")
    }
}
