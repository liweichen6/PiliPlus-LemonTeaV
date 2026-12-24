package com.example.piliplus.tv.exo

import android.app.Activity
import android.content.Context
import android.media.MediaCodecInfo.VideoCapabilities.PerformancePoint
import android.os.Build
import android.os.Handler
import android.os.SystemClock
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.RendererCapabilities
import androidx.media3.exoplayer.audio.AudioCapabilities
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import androidx.media3.exoplayer.mediacodec.MediaCodecUtil
import androidx.media3.exoplayer.video.MediaCodecVideoRenderer
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.floor

/**
 * What this device's decoders, display and audio output take, for
 * [TvExoPlayer] (`M21.3`, `S5`): the decoder list, each stream's support
 * and the reason for a refusal, behind the quality list, 解码格式, 解码能力
 * and the failure screen (M17.9, M17.10); the rules [TvExoEngine]'s video
 * renderer applies during track selection; and the guard that keeps a hung
 * media service off the main thread ([offMain], M19.6).
 */
@OptIn(UnstableApi::class)
open class TvExoCodecProbe(
    private val context: Context,
    private val main: Handler,
) {
    fun dolbyVisionDecoders(): List<MediaCodecInfo> = try {
        MediaCodecUtil.getDecoderInfos(MimeTypes.VIDEO_DOLBY_VISION, false, false)
    } catch (_: MediaCodecUtil.DecoderQueryException) {
        emptyList()
    }

    /** Whether a Dolby Vision decoder declares [format]'s exact profile. */
    fun dolbyVisionDeclared(format: Format): Boolean {
        val profile = MediaCodecUtil.getCodecProfileAndLevel(format)?.first ?: return false
        return dolbyVisionDecoders().any { d -> d.profileLevels.any { it.profile == profile } }
    }

    /**
     * Whether a hardware decoder declares [format]: the stream's profile with
     * a level at least the stream's, then the size and frame-rate ranges Android's capabilities
     * declare, without performance points (M17.9). The size is aligned up as
     * Media3 aligns it, so a 3996-wide stream isn't refused for alignment.
     */
    fun withinDeclared(format: Format): Boolean {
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

    /**
     * The highest operating rate to ask of [d] at [format]'s size
     * ([TvExoRules.rateCap]), aligned up as Media3 aligns it. Android throws
     * for a size the decoder doesn't declare. Open for the JVM tests, where
     * no decoder declares anything.
     */
    open fun rateCap(d: MediaCodecInfo?, format: Format): Float {
        val video = d?.capabilities?.videoCapabilities
        val range = try {
            d?.alignVideoSize(format.width, format.height)
                ?.let { video?.getSupportedFrameRatesFor(it.x, it.y)?.upper }
        } catch (_: Throwable) {
            null
        }
        val points = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) video?.supportedPerformancePoints else null
        val uhdFps = UHD_FPS.firstOrNull { fps ->
            points?.any { it.covers(PerformancePoint(3840, 2160, fps)) } == true
        }
        return TvExoRules.rateCap(range, uhdFps, format.width.toLong() * format.height)
    }

    /** The video decoders and what each declares, for Dart and 播放信息. */
    fun decoders(): List<Map<String, Any?>> =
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
    fun supports(streams: List<*>): List<Map<String, Any?>> = streams.map { item ->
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

    /**
     * Whether a decoder here takes [format]'s sound (`M20.17`). An E-AC-3
     * decoder counts for 杜比全景声: it gives the same sound in 5.1.
     */
    fun decodes(format: Format): Boolean = try {
        MediaCodecUtil.getDecoderInfosSoftMatch(MediaCodecSelector.DEFAULT, format, false, false).isNotEmpty()
    } catch (_: MediaCodecUtil.DecoderQueryException) {
        false
    }

    /**
     * Why [format] can't play here, from what the decoders declare (M17.10),
     * checked in the order a stream meets them: a decoder for the codec, the
     * profile, the level, the size (aligned, as Media3 aligns it), then the
     * frame rate at that size. Hardware decoders are asked when there are
     * any. `kind` is `limit` (the dev page's cap, when [fits] is false),
     * `noDecoder`, `dvProfile`,
     * `profile`, `level`, `size`, `rate`, `software` (only software decoders,
     * which declare it, but [withinDeclared] takes only hardware ones past
     * Media3's check) or `unknown`; with the decoder's
     * name and what it declares (`maxLevel`, `maxWidth`, `maxHeight`,
     * `maxFps`) and the stream's own `profile` and `level`, as Android's
     * `CodecProfileLevel` numbers. Dart words it.
     */
    fun refusal(format: Format, fits: Boolean): Map<String, Any?> {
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
    fun audioSupport(codecs: List<*>): List<String> {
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
    fun capabilities(): Map<String, Any?> {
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
    fun displayCapabilities(activity: Activity): Map<String, Any?> {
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
            "displayHdr" to displayHdrTypes(activity),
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
    fun offMain(method: String, result: MethodChannel.Result, query: () -> Any?) {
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
    fun displayHdrTypes(activity: Activity): List<Int> = try {
        val display = activity.windowManager.defaultDisplay
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            display.mode.supportedHdrTypes.toList()
        } else {
            display.hdrCapabilities?.supportedHdrTypes?.toList() ?: emptyList()
        }
    } catch (_: Throwable) {
        emptyList()
    }

    companion object {
        // One tag for the whole bridge, which the log tools read.
        private const val TAG = "TvExoPlayer"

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

        /** Android's named performance points at 3840 × 2160, fastest first. */
        private val UHD_FPS = listOf(240, 200, 120, 100, 60, 50, 30, 25, 24)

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

        /**
         * Who made the SoC, for `M19.1`'s default in Dart: MediaTek's TV picture
         * logic draws a source it doesn't call wide in the middle 3/4 of the layer
         * on 图像比例 自动. `Build.HARDWARE` before Android 12 or when unknown.
         */
        fun socMaker(): String {
            val maker = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Build.SOC_MANUFACTURER
            } else {
                Build.UNKNOWN
            }
            return if (maker.isNullOrBlank() || maker == Build.UNKNOWN) Build.HARDWARE else maker
        }
    }
}
