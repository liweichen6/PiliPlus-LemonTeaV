package com.example.piliplus.tv.clip

import com.example.piliplus.tv.exo.TvExoRules
import com.example.piliplus.tv.clip.TvClipHdr.Light
import kotlin.math.pow
import kotlin.math.sqrt

/**
 * What a 动态截图 in MP4 (`M20.16`) is made of and with, apart from Android so
 * that the JVM tests have it: the codecs a stream needs, the bit rate, and
 * what's refused.
 */
object TvClipRules {
    const val AVC = "video/avc"
    const val HEVC = "video/hevc"
    const val AV1 = "video/av01"

    // `MediaCodecInfo.CodecProfileLevel`'s numbers.
    const val AVC_HIGH = 8
    const val HEVC_MAIN = 1
    const val HEVC_MAIN_10 = 2
    const val HEVC_MAIN_10_HDR10 = 0x1000
    const val AV1_MAIN_8 = 1
    const val AV1_MAIN_10 = 2
    const val AV1_MAIN_10_HDR10 = 0x1000

    // Why there's no clip; `lib/tv/tv_clip.dart` has the words.
    const val CANCELLED = "cancelled"
    const val BUSY = "busy"
    const val HUNG = "hung"
    const val STUCK = "stuck"
    const val NETWORK = "network"
    const val LINK = "link"
    const val DOLBY_VISION = "dolbyVision"
    const val TEN_BIT = "tenBit"
    const val DECODER = "decoder"
    const val ENCODER = "encoder"
    const val HDR_ENCODER = "hdrEncoder"
    const val HDR_VIDEO = "hdrVideo"
    const val HDR_COVER = "hdrCover"
    const val SIZE = "size"
    const val RESOURCE = "resource"
    const val MEMORY = "memory"
    const val STORAGE = "storage"
    const val NOT_WRITTEN = "notWritten"
    const val EMPTY = "empty"
    const val FAILED = "failed"

    /** A clip that isn't made, and why. */
    class Refused(val why: String, val facts: Map<String, Any?> = emptyMap()) :
        Exception("$why $facts")

    /** A stream: [codecs] as Bilibili names it, and its [light]. */
    data class Stream(
        val codecs: String?,
        val width: Int,
        val height: Int,
        val fps: Double,
        val bitRate: Int,
        val light: Light,
    ) {
        /** 杜比视界's base layer is ordinary HEVC. */
        val mime: String? = when (codecs?.substringBefore('.')) {
            "avc1", "avc3" -> AVC
            "hev1", "hvc1", "dvhe", "dvh1" -> HEVC
            "av01" -> AV1
            else -> null
        }

        val tenBits: Boolean
            get() {
                val parts = codecs.orEmpty().split('.')
                return light != Light.SDR || TvExoRules.dolbyVisionProfile(codecs) != null || when (mime) {
                    HEVC -> parts.getOrNull(1) == "2"
                    AV1 -> parts.getOrNull(3) == "10"
                    // High 10, which no phone's hardware decodes.
                    AVC -> parts.getOrNull(1)?.startsWith("6e", ignoreCase = true) == true
                    else -> false
                }
            }
    }

    /**
     * One of the device's codecs, and what it declares for the stream's kind
     * and size: each of its [profiles] with the highest level it has there.
     * [fps] and [bits] are null where it doesn't take the size.
     */
    data class Codec(
        val name: String,
        val hardware: Boolean,
        val profiles: Map<Int, Int>,
        val takesSize: Boolean,
        val maxWidth: Int,
        val maxHeight: Int,
        val fps: Double? = null,
        val bits: IntRange? = null,
        val hdrEditing: Boolean = false,
    )

    /**
     * What makes a clip from a stream of [source]. [profile] and its highest
     * level, [upTo], are both null for the encoder's own.
     */
    data class Choice(
        val source: String,
        val decoder: Codec,
        val encoder: Codec,
        val mime: String,
        val profile: Int?,
        val upTo: Int?,
        val bitRate: Int,
    )

    /**
     * The codecs for [s], from what the device [decoders] and [encoders]
     * declare. Throws [Refused] for what can't come out right:
     * - 杜比视界 but for Profile 8, whose base layer is an ordinary HLG or
     *   HDR10 picture. Profile 5's has colors of its own, which come out
     *   green and purple.
     * - A size the encoder doesn't declare, or an HDR one with no 10 bits.
     * - 10 bits that aren't HDR: H.264's encoders take 8.
     *
     * A frame rate the codecs don't declare is no reason: a clip isn't made
     * in real time, so it only takes longer.
     */
    fun choose(s: Stream, decoders: (String) -> List<Codec>, encoders: (String) -> List<Codec>): Choice {
        val profile = TvExoRules.dolbyVisionProfile(s.codecs)
        if (profile != null && profile != 8 || s.codecs?.startsWith("dav1") == true) {
            throw Refused(DOLBY_VISION, mapOf("profile" to profile))
        }
        val hdr = s.light != Light.SDR || profile != null
        val source = s.mime ?: throw Refused(DECODER)
        val decoder = best(
            decoders(source).filter { it.takesSize && (!s.tenBits || it.profiles.keys.any { p -> tenBits(source, p) }) },
        ) ?: throw Refused(DECODER)
        if (s.tenBits && !hdr) throw Refused(TEN_BIT)
        val mime = if (hdr) HEVC else AVC
        val all = encoders(mime)
        val able = if (hdr) all.filter { it.profiles.keys.any { p -> tenBits(mime, p) } } else all
        if (able.isEmpty()) throw Refused(if (hdr) HDR_ENCODER else ENCODER)
        val sized = able.filter { it.takesSize }
        val encoder = best(sized) ?: able.maxBy { it.maxWidth.toLong() * it.maxHeight }.let {
            throw Refused(SIZE, mapOf("maxWidth" to it.maxWidth, "maxHeight" to it.maxHeight, "codec" to name(mime)))
        }
        val asked = when {
            // PQ's own profile says that the static metadata is there.
            s.light == Light.PQ && HEVC_MAIN_10_HDR10 in encoder.profiles -> HEVC_MAIN_10_HDR10
            hdr -> HEVC_MAIN_10
            else -> AVC_HIGH.takeIf { it in encoder.profiles }
        }
        return Choice(
            source,
            decoder,
            encoder,
            mime,
            asked,
            asked?.let { encoder.profiles[it] ?: encoder.profiles.values.max() },
            bitRate(s.width, s.height, s.fps, hevc = hdr, s.bitRate, encoder.bits),
        )
    }

    /**
     * The level that goes with a [Choice]'s profile: Android wants the two
     * together, and a phone that refuses a profile alone would refuse every
     * 画质. It's the lowest that [suits] the clip, since the file names it and
     * a player can refuse a high one, or else [upTo], Media3's for H.264.
     */
    fun level(mime: String, upTo: Int, suits: (Int) -> Boolean): Int {
        // H.265's numbers go by turns through its two tiers, and the high one is for studios.
        val step = if (mime == HEVC) 2 else 1
        return generateSequence(1) { it shl step }.takeWhile { it in 1 until upTo }.firstOrNull(suits) ?: upTo
    }

    fun name(mime: String) = if (mime == HEVC) "H.265" else "H.264"

    private fun best(codecs: List<Codec>): Codec? =
        codecs.sortedWith(compareByDescending<Codec> { it.hardware }.thenByDescending { it.hdrEditing }).firstOrNull()

    private fun tenBits(mime: String, profile: Int): Boolean = when (mime) {
        HEVC -> profile == HEVC_MAIN_10 || profile == HEVC_MAIN_10_HDR10 || profile == HEVC_MAIN_10_HDR10_PLUS
        AV1 -> profile == AV1_MAIN_10 || profile == AV1_MAIN_10_HDR10 || profile == HEVC_MAIN_10_HDR10_PLUS
        else -> false
    }

    /** The same number for HEVC's and AV1's. */
    private const val HEVC_MAIN_10_HDR10_PLUS = 0x2000

    /**
     * A clip's bit rate: 12 Mbit/s for 1080p60, by the size to the power of
     * 3/4 (a bigger picture needs less for each pixel) and the root of the
     * frame rate, and 4/5 of that in H.265. 1080p30 gets 8.5 Mbit/s, 4K60
     * 33.9, and 27.2 in HDR.
     *
     * At least half as much again as the [source]'s own, so that a stream of
     * a high bit rate doesn't lose by it, and what the encoder takes.
     */
    fun bitRate(width: Int, height: Int, fps: Double, hevc: Boolean, source: Int, takes: IntRange?): Int {
        val rate = if (fps > 0) fps else UNKNOWN_FPS
        val size = (width.toDouble() * height / (1920 * 1080)).pow(0.75)
        val own = 12e6 * size * sqrt(rate / 60) * if (hevc) 0.8 else 1.0
        val bits = maxOf(own, 1.5 * source).coerceAtMost(Int.MAX_VALUE.toDouble()).toInt()
        return if (takes == null || takes.isEmpty()) bits else bits.coerceIn(takes)
    }

    /**
     * How fast to ask a codec to be: as fast as it declares for the size,
     * since one asked for more may refuse (`M20.12`). 1000 is far over any,
     * and some chips' encoders refuse much more (Media3's own encoder
     * factory stops there on them).
     */
    fun operatingRate(declared: Double?): Int? = declared?.takeIf { it >= 1 }?.coerceAtMost(1000.0)?.toInt()

    /** The clip's rough size in bytes, its sound included. */
    fun bytes(bitRate: Int, ms: Long): Long = (bitRate + SOUND_BITS) * ms / 8000

    /**
     * Whether [free] bytes hold the clip twice: the file is made in the
     * cache and then copied to the album.
     */
    fun fits(free: Long, bitRate: Int, ms: Long): Boolean = free > 2 * bytes(bitRate, ms) + ROOM

    const val UNKNOWN_FPS = 30.0
    private const val SOUND_BITS = 192_000L
    private const val ROOM = 32L shl 20
}
