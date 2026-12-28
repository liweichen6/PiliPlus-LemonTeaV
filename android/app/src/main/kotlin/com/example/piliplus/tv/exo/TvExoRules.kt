package com.example.piliplus.tv.exo

import androidx.media3.common.C
import androidx.media3.common.MimeTypes
import androidx.media3.exoplayer.DecoderCounters

/**
 * The pure parts of the TV's Media3 bridge (docs/tv/PLAN.md, M17.7), kept
 * apart from Android so M17.11 can test them on the JVM.
 */
object TvExoRules {
    /**
     * The Dolby Vision profile in a `codecs` string: `dvhe.05.06` is 5,
     * `dvh1.08.07` is 8, `dav1.10.09` is 10. Null for anything else.
     */
    fun dolbyVisionProfile(codecs: String?): Int? {
        val parts = codecs?.split('.') ?: return null
        if (parts.size < 2 || parts[0] !in DOLBY_VISION_PREFIXES) return null
        return parts[1].toIntOrNull()
    }

    /**
     * Which format support the video renderer reports for a stream
     * (M17.6, decision 9):
     *  - a Dolby Vision stream plays when a Dolby Vision decoder declares its
     *    exact profile, even where Android's size check fails (Profile 5 is
     *    3996 × 2160 on Bilibili);
     *  - with no such decoder, Profile 8 may play its HEVC base layer when an
     *    HEVC decoder takes it; any other profile is refused;
     *  - no other stream plays past what its decoder declares, so Media3's
     *    "exceeds capabilities" becomes "unsupported", and the track selector
     *    never picks it, unless [withinDeclared]: a hardware decoder takes
     *    the stream's profile and level and its declared size and frame-rate
     *    ranges cover it. Media3 on API 29+ asks the decoder's performance
     *    points instead, and a TV whose only point is 3840 × 2160 @ 60 then
     *    refuses Bilibili's 3996 × 2160 @ 24 4K, which its decoders declare
     *    and play (M17.9, the user, 2026-11-16);
     *  - a stream larger than [fits] allows is refused (the dev test page's
     *    1080p cap);
     *  - [tryAnyway] (仍要尝试, M17.10, one open at the user's request):
     *    any video stream the rules above or Media3 refuse is tried, the
     *    dev cap's aside: past what its decoder declares, 杜比视界 with no
     *    decoder for its profile, or a codec with no decoder at all (`M21.6`,
     *    the user, 2026-12-10: no hard limits). With no decoder, the open
     *    fails as it starts one, and ends on the failure screen.
     * Refusing here means no decoder ever starts for the stream.
     */
    fun videoFormatSupport(
        media3: Int,
        dolbyVision: Boolean,
        profile: Int?,
        declared: Boolean,
        fits: Boolean = true,
        withinDeclared: Boolean = false,
        tryAnyway: Boolean = false,
    ): Int {
        if (!fits) return C.FORMAT_UNSUPPORTED_SUBTYPE
        if (dolbyVision && declared &&
            (media3 == C.FORMAT_HANDLED || media3 == C.FORMAT_EXCEEDS_CAPABILITIES)
        ) {
            return C.FORMAT_HANDLED
        }
        return when (media3) {
            C.FORMAT_HANDLED -> if (!dolbyVision || profile == 8 || tryAnyway) {
                C.FORMAT_HANDLED
            } else {
                C.FORMAT_UNSUPPORTED_SUBTYPE
            }
            C.FORMAT_EXCEEDS_CAPABILITIES ->
                if (!dolbyVision && withinDeclared || tryAnyway) {
                    C.FORMAT_HANDLED
                } else {
                    C.FORMAT_UNSUPPORTED_SUBTYPE
                }
            // No decoder for the codec. Media3's other answers (not a video
            // format, DRM) stand even for a try.
            C.FORMAT_UNSUPPORTED_SUBTYPE ->
                if (tryAnyway) C.FORMAT_HANDLED else C.FORMAT_UNSUPPORTED_SUBTYPE
            else -> media3
        }
    }

    /**
     * Whether a refused stream is likely to play when tried once (仍要尝试,
     * M17.10): a decoder for its codec exists and Media3 only finds the
     * stream past what that decoder declares (level, size or rate). Not
     * Dolby Vision, which plays only through a Dolby Vision decoder, nor a
     * stream with no decoder at all. Since `M21.6` (2026-12-10) any refused
     * stream may be tried; Dart offers one this answers yes for first.
     */
    fun tryable(media3: Int, dolbyVision: Boolean): Boolean =
        !dolbyVision && media3 == C.FORMAT_EXCEEDS_CAPABILITIES

    /** What [videoFormatSupport] means for the quality list in Dart. */
    fun supportName(support: Int, dolbyVision: Boolean, declared: Boolean): String = when {
        support != C.FORMAT_HANDLED -> "no"
        dolbyVision && declared -> "dolbyVision"
        dolbyVision -> "baseLayer"
        else -> "yes"
    }

    /** The HDR type of a playing stream, for Dart and 播放信息. */
    fun hdrType(mime: String?, colorTransfer: Int, dolbyVisionDecoder: Boolean): String = when {
        mime == MimeTypes.VIDEO_DOLBY_VISION && dolbyVisionDecoder -> "dolbyVision"
        colorTransfer == C.COLOR_TRANSFER_ST2084 -> "hdr10"
        colorTransfer == C.COLOR_TRANSFER_HLG -> "hlg"
        // Profile 8.4's base layer is HLG; its SPS may not say so.
        mime == MimeTypes.VIDEO_DOLBY_VISION -> "hlg"
        else -> "sdr"
    }

    /**
     * The decoder name to keep once Media3 releases [released] (`R39`, `V22`,
     * M19.14). Media3 keeps a running codec across opens when the next stream
     * fits it, and no decoder-initialized event fires then, so a name lasts
     * until its own decoder goes, not until the next open. With none, decoded
     * E-AC-3 read as passthrough and Dolby Vision as HDR10 or HLG.
     */
    fun afterRelease(current: String?, released: String): String? =
        current.takeUnless { it == released }

    /**
     * A video decoder's counters for the log (`M19.4`): buffers queued in,
     * frames sent to the screen, dropped and skipped, the longest run of
     * drops, and decoder starts and releases.
     */
    fun counters(c: DecoderCounters?): String = if (c == null) {
        "counters=none"
    } else {
        "in=${c.queuedInputBufferCount} rendered=${c.renderedOutputBufferCount} " +
            "dropped=${c.droppedBufferCount} droppedIn=${c.droppedInputBufferCount} " +
            "skipped=${c.skippedOutputBufferCount} maxDroppedRun=${c.maxConsecutiveDroppedBufferCount} " +
            "toKeyframe=${c.droppedToKeyframeCount} inits=${c.decoderInitCount} releases=${c.decoderReleaseCount}"
    }

    /**
     * A surface's identity for the log (`M19.4`), so a decoder's start, its
     * first frame and the layer's surfaces can be matched up. `none` for null.
     */
    fun surfaceId(surface: Any?): String =
        surface?.let { "#" + Integer.toHexString(System.identityHashCode(it)) } ?: "none"

    /**
     * Whether a new surface needs a seek to where the video is, for the
     * picture that belongs there (`M20.8`, `M20.10`). [state] is Media3's,
     * and only a loaded video seeks. [picture] is false for a live room and
     * for 听视频, which have none to put right.
     *
     * - A decoder that stayed on a detached or placeholder surface
     *   ([keptSurface]) goes on from its next frame. That's the right one,
     *   unless the video is [paused] and a frame was already [drawnStill]
     *   there: then each return showed one frame more.
     * - A decoder that went with the surface starts again at the next
     *   keyframe, up to 5 s on. A [paused] picture then stood still from
     *   Play until the sound caught up, on every device.
     * - The same while playing, on a phone or tablet ([keepDecoder]). The TV
     *   keeps its wait for that keyframe (`M17.6` decision 3, `M19.4`).
     */
    fun seekOnRebind(
        keepDecoder: Boolean,
        keptSurface: Boolean,
        picture: Boolean,
        state: Int?,
        paused: Boolean,
        drawnStill: Boolean,
    ): Boolean = picture && (state == STATE_BUFFERING || state == STATE_READY) &&
        when {
            keptSurface -> paused && drawnStill
            paused -> true
            else -> keepDecoder
        }

    /**
     * The seeks that start the decoder again where the video is (`M20.10`).
     * Media3 1.11.1 drops a seek to the millisecond it's at, while it's
     * buffering or ready (`ExoPlayerImplInternal.seekToInternal`). So it
     * steps [STEP_MS] on and back: one of the two always runs, and it ends at
     * [positionMs], however often it's done.
     *
     * Also for a video that plays on (`M27.21`): the app reads the player's
     * own position, which only moves on every 10 ms, and the seek mostly
     * arrives before that.
     *
     * On and not back: a video paused on its keyframe, as after a seek to
     * 1:00, would have nothing before it in the buffer.
     */
    fun rebindSeeks(positionMs: Long): List<Long> =
        listOf(positionMs + STEP_MS, positionMs)

    /** See [rebindSeeks]; [TvExoLoadControl] keeps the sound for it. */
    private const val STEP_MS = 1L

    /**
     * Whether a seek discontinuity left Media3's buffer empty and cancelled its
     * pre-seek load (`M18.3`): Media3 sets `STATE_BUFFERING` on every seek,
     * including in-buffer seeks where `totalBufferedMs > 0` and the open load
     * stays active; only out-of-buffer seeks reset `bufferedPositionUs` to the
     * seek target (`totalBufferedMs <= 0`) and call `loader.cancelLoading()`.
     *
     * Not for the seeks on which Media3 1.11.1 keeps a load it still waits
     * for, since the cut would hit that one (`M27.18`):
     * - Until it knows the tracks ([tracksKnown]), a seek only moves where
     *   playback will start, and the read of the video's index goes on.
     * - A seek to the millisecond the video is at is ignored (`seekToInternal`)
     *   but still reported. [oldMs] and [newMs] are what Media3 compares, as
     *   the app sets no `SeekParameters`: every seek is exact.
     * - A seek back by less than [SHORT_BACK_MS] can find its frame still
     *   queued: with B-frames the queue lets go of one only some frames later.
     *   [totalBufferedMs] doesn't tell, as Media3 sets it to 0 on every seek
     *   back. The remote's steps are 5 s or more, so there only a press at
     *   0:00 or the end, after a moment of playback, makes such a seek.
     */
    fun shouldAbortStaleLoad(
        live: Boolean,
        usingRipper: Boolean,
        state: Int,
        totalBufferedMs: Long,
        tracksKnown: Boolean,
        oldMs: Long,
        newMs: Long,
    ): Boolean = !live && usingRipper && state == STATE_BUFFERING && totalBufferedMs <= 0L &&
        tracksKnown && oldMs - newMs !in 0 until SHORT_BACK_MS

    private const val SHORT_BACK_MS = 1000L

    // Media3's `Player.STATE_*`, here so the JVM tests need no player.
    const val STATE_IDLE = 1
    const val STATE_BUFFERING = 2
    const val STATE_READY = 3
    const val STATE_ENDED = 4

    /** What a sound that the output takes undecoded does at a speed. */
    enum class SpeedPath { PASS, DECODE, REFUSE }

    /**
     * 倍速 with 直通 (`M20.17`): at 1x the sound goes out undecoded. Only PCM
     * can be sped up, so at any other speed it's decoded where something here
     * [decodes] it, and else the speed is refused, with the sound left alone.
     */
    fun speedPath(speed: Float, decodes: () -> Boolean): SpeedPath = when {
        speed == 1f -> SpeedPath.PASS
        decodes() -> SpeedPath.DECODE
        else -> SpeedPath.REFUSE
    }

    /**
     * How much of a sound just moved from 直通 to PCM its new output has to
     * hold before it plays, in ms (`M20.19`), or null for all it can.
     * `<physical-tv>` decodes 2.9 s of 杜比全景声 a second. Up to 2x the output
     * still fills up while it plays; at 3x it doesn't, and what it holds at
     * the start is all it ever has against a stutter.
     */
    fun startMs(speed: Float): Int? = if (speed <= 2f) 100 else null

    /** The sounds an output may take undecoded, for the log. */
    fun passable(mime: String?): Boolean = mime in PASSABLE

    private val PASSABLE = setOf(
        MimeTypes.AUDIO_E_AC3_JOC, MimeTypes.AUDIO_E_AC3, MimeTypes.AUDIO_AC3, MimeTypes.AUDIO_AC4,
        MimeTypes.AUDIO_DTS, MimeTypes.AUDIO_DTS_HD, MimeTypes.AUDIO_TRUEHD,
    )

    /**
     * Frames per second of the video itself, from the [frames] the decoder
     * put out over [ms] of wall clock at [speed] (`V20`, M19.14). At 2×, twice
     * as many frames go by each second, and 播放信息 read 1080P120.
     */
    fun contentFps(frames: Int, ms: Long, speed: Float): Double =
        frames * 1000.0 / ms / speed

    /**
     * The highest operating rate to ask of a video decoder at a size of
     * [pixels] (`M20.12`): what it declares there, since `<physical-tv>` ends
     * a decoder that is asked for more than it has (4K: 75 taken, 89.91 not).
     *
     * That is [range], the top of Android's frame-rate range for the size,
     * and no more than [uhdFps], the decoder's performance point at
     * 3840 × 2160, where it lists one. The range alone can say too much:
     * Android narrows it by the decoder's levels, and has none for Dolby
     * Vision. At 1080p the point stands for its pixels a second, or it would
     * cut 1080p down to its own 60, and for a smaller size it's 1080p's
     * (`M27.21`). Above, it stays as it is: by its pixels, 3840 × 1600 would
     * get 81, more than that TV was ever seen to take above 1080p.
     *
     * With no range (a size past the decoder's own), or only Android's
     * default, it's [UNDECLARED_FPS]: what a 60 fps video asks for at 1x,
     * which that TV took every time at 4K. A point of 4K at 240 comes to as
     * much as that default at 1080p, and holds as it is: 240 (`M27.21`).
     */
    fun rateCap(range: Double?, uhdFps: Int?, pixels: Long): Float {
        val point = when {
            uhdFps == null -> ANDROID_MAX_FPS
            pixels > HD_PIXELS -> uhdFps.toDouble()
            else -> uhdFps * UHD_PIXELS / maxOf(pixels, 1920L * 1080)
        }
        val declared = minOf(range ?: 0.0, point)
        if (declared >= ANDROID_MAX_FPS) return uhdFps?.toFloat() ?: UNDECLARED_FPS
        return if (declared >= 1) declared.toFloat() else UNDECLARED_FPS
    }

    /**
     * A small set of error kinds from Media3's error code, for Dart's retry
     * and messages. `recoverable` kinds are worth a bounded retry; a live
     * room reconnects on them.
     */
    fun errorKind(errorCode: Int): String = when (errorCode) {
        ERROR_CODE_BEHIND_LIVE_WINDOW -> "behindLiveWindow"
        ERROR_CODE_IO_BAD_HTTP_STATUS -> "http"
        // File not found, no permission, cleartext not permitted, read
        // position out of range: the same request fails the same way, so
        // they aren't retried (`N6`, M19.8).
        in ERROR_CODE_IO_FILE_NOT_FOUND..ERROR_CODE_IO_READ_POSITION_OUT_OF_RANGE -> "io"
        in 2000..2999 -> "network"
        in 3000..3999 -> "format"
        in 4000..4999 -> "decoder"
        in 5000..5999 -> "audio"
        else -> "other"
    }

    fun isRecoverable(kind: String): Boolean =
        kind == "http" || kind == "network" || kind == "behindLiveWindow"

    /**
     * A live room's HLS playlist without `#EXT-X-START`. Bilibili's start
     * with `#EXT-X-START:TIME-OFFSET=0` over a window of about seven
     * one-second segments, and Media3 honours it: playback starts at the
     * oldest segment, and any delay drops it out of the window
     * (BEHIND_LIVE_WINDOW; M17.12 on `<physical-tv>`). Without the tag Media3
     * starts three target durations from the live edge, as mpv's demuxer does.
     */
    fun withoutStartTag(playlist: String): String {
        if (!playlist.contains("#EXT-X-START:")) return playlist
        return playlist.lineSequence()
            .filterNot { it.trimStart().startsWith("#EXT-X-START:") }
            .joinToString("\n")
    }

    /**
     * Bilibili's `upos-sz-mirrorcosov` answers 567 to a request with no Range
     * header (the1812/Bilibili-Evolved#5857), and Media3 sends none when it
     * reads from byte 0. So a direct video request from byte 0 asks for
     * `bytes=0-`. The ripper's loopback proxy and live streams are left as
     * they are.
     */
    fun needsRangeZero(host: String?, live: Boolean, position: Long, length: Long): Boolean =
        !live && host != LOOPBACK && position == 0L && length == C.LENGTH_UNSET.toLong()

    /** The byte cap: none for zero or less. No other clamp (M17.6, decision 10). */
    fun capBytes(bytes: Long): Int = if (bytes <= 0) Int.MAX_VALUE else bytes.coerceAtMost(Int.MAX_VALUE.toLong()).toInt()

    /**
     * The time cap in microseconds: none for zero or less, or for a cap too
     * long to count in microseconds (`M19.7`, `F10`).
     */
    fun capUs(ms: Long): Long = if (ms <= 0 || ms >= Long.MAX_VALUE / 1000) Long.MAX_VALUE else ms * 1000

    /**
     * The buffer playback waits for, as `DefaultLoadControl` sets it: 1 s, 2 s
     * after a rebuffer, at most half the live offset. Never more than the
     * time cap [capUs], where loading stops: with 缓冲时长 or 直播缓冲时长 below
     * 2 s, a rebuffer otherwise never ended (`M19.7`, `F10`).
     */
    fun startUs(rebuffering: Boolean, targetLiveOffsetUs: Long, capUs: Long): Long {
        var minUs = if (rebuffering) AFTER_REBUFFER_US else FOR_PLAYBACK_US
        if (targetLiveOffsetUs != C.TIME_UNSET) minUs = minOf(targetLiveOffsetUs / 2, minUs)
        return minOf(minUs, capUs)
    }

    /**
     * How far ahead to load: up to the time cap [capUs] while playing, and
     * at least [AFTER_REBUFFER_US] while the player waits (at the start,
     * after a seek, in a rebuffer). The decoder can need more input than a
     * small cap before it gives a frame, about 350 ms of AVC 1080p on
     * `<physical-tv>`. With loading stopped below that, the player waited
     * until Media3 failed it as stuck after 4 s (`M19.7`, `F10`).
     */
    fun loadUs(buffering: Boolean, capUs: Long): Long =
        if (buffering) maxOf(capUs, AFTER_REBUFFER_US) else capUs

    /**
     * The input buffer a FLAC decoder needs, in bytes, from the STREAMINFO
     * block in [initData] (`fLaC` and the metadata blocks, as Media3 reads
     * them from an MP4's `dfLa`). Media3 sets no size for fragmented MP4, so
     * the TV's decoder kept its default 32 KB, and a Hi-Res video whose
     * frames reach 34 KB failed with `ERROR_CODE_FAILED_RUNTIME_CHECK`
     * (`M19.16`'s device pass). The size is the larger of the stream's own
     * largest frame and its largest block stored uncompressed, which an
     * encoder never exceeds; [FLAC_INPUT_FALLBACK] with no STREAMINFO.
     */
    fun flacMaxInputSize(initData: ByteArray?): Int {
        val d = initData ?: return FLAC_INPUT_FALLBACK
        var at = if (d.size >= 4 && d[0] == 0x66.toByte() && d[1] == 0x4C.toByte() &&
            d[2] == 0x61.toByte() && d[3] == 0x43.toByte()
        ) {
            4
        } else {
            0
        }
        while (at + 4 <= d.size) {
            val header = d[at].toInt() and 0xFF
            val length = u(d, at + 1, 3)
            val body = at + 4
            if (header and 0x7F == 0 && length >= 34 && body + 34 <= d.size) {
                val maxBlock = u(d, body + 2, 2)
                val maxFrame = u(d, body + 7, 3)
                val b12 = d[body + 12].toInt() and 0xFF
                val channels = (b12 shr 1 and 0x7) + 1
                val bits = ((b12 and 1) shl 4 or ((d[body + 13].toInt() and 0xFF) shr 4)) + 1
                // A stereo frame's side channel takes one bit more per sample.
                val stored = if (maxBlock == 0) {
                    0L
                } else {
                    (maxBlock.toLong() * channels * (bits + 1) + 7) / 8 + FLAC_FRAME_OVERHEAD
                }
                val size = maxOf(maxFrame.toLong(), stored)
                return if (size <= 0) FLAC_INPUT_FALLBACK else size.coerceAtMost(FLAC_INPUT_CAP.toLong()).toInt()
            }
            if (header and 0x80 != 0) break
            at = body + length
        }
        return FLAC_INPUT_FALLBACK
    }

    private fun u(d: ByteArray, at: Int, bytes: Int): Int {
        var v = 0
        for (i in 0 until bytes) v = v shl 8 or (d[at + i].toInt() and 0xFF)
        return v
    }

    /**
     * Release log level (`true` for warning) and message for
     * `TvExoEngine.release()` (`M27.13`). Flags an explicit
     * `ERROR_CODE_TIMEOUT` or a release that took at least Media3's default
     * 500 ms timeout.
     */
    fun releaseLogLine(dtMs: Long, timedOut: Boolean): Pair<Boolean, String> =
        if (timedOut || dtMs >= RELEASE_TIMEOUT_WARN_MS) {
            true to "release timed out after ${dtMs}ms"
        } else {
            false to "released in ${dtMs}ms"
        }

    /**
     * Whether Android closes the app's stopped pages at the next garbage
     * collection: its own check in every app (`ActivityThread`), at more than
     * 3/4 of the Java heap's [limit] in use. The page of a 4K video went that
     * way with 136 to 180 MB of 192 in use (`M20.18`), 100 MB of it the buffer
     * that a return plays from.
     */
    fun releasesPages(used: Long, limit: Long): Boolean = used > 3 * limit / 4

    /** A frame's header, subframe headers and CRC, with room to spare. */
    const val FLAC_FRAME_OVERHEAD = 64
    const val FLAC_INPUT_FALLBACK = 256 * 1024
    const val FLAC_INPUT_CAP = 4 * 1024 * 1024

    const val FOR_PLAYBACK_US = 1_000_000L
    const val AFTER_REBUFFER_US = 2_000_000L

    const val UNDECLARED_FPS = 60f
    private const val UHD_PIXELS = 3840.0 * 2160

    /** 1080p, with the 1088 lines a decoder may align it to. */
    private const val HD_PIXELS = 1920L * 1088

    /** The top of Android's own frame-rate range, for a decoder that names none. */
    private const val ANDROID_MAX_FPS = 960.0

    const val LOOPBACK = "127.0.0.1"
    const val RELEASE_TIMEOUT_WARN_MS = 500L

    // PlaybackException's codes, as plain numbers so the JVM tests need no
    // Android classes.
    const val ERROR_CODE_BEHIND_LIVE_WINDOW = 1002
    const val ERROR_CODE_IO_BAD_HTTP_STATUS = 2004
    const val ERROR_CODE_IO_FILE_NOT_FOUND = 2005
    const val ERROR_CODE_IO_READ_POSITION_OUT_OF_RANGE = 2008

    private val DOLBY_VISION_PREFIXES = setOf("dvhe", "dvh1", "dvav", "dva1", "dav1")
}
