package com.example.piliplus.tv.clip

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaCodecInfo.CodecCapabilities
import android.media.MediaCodecInfo.EncoderCapabilities
import android.media.MediaCodecList
import android.media.MediaFormat
import android.os.Build
import android.view.Surface
import androidx.annotation.OptIn
import androidx.media3.common.util.MediaFormatUtil
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.clip.TvClipJob.Made
import com.example.piliplus.tv.clip.TvClipJob.Shown
import com.example.piliplus.tv.clip.TvClipJob.Video
import com.example.piliplus.tv.clip.TvClipReader.Sample
import com.example.piliplus.tv.clip.TvClipRules.Choice
import com.example.piliplus.tv.clip.TvClipRules.Codec
import com.example.piliplus.tv.clip.TvClipRules.Refused
import com.example.piliplus.tv.clip.TvClipHdr.Light
import java.nio.ByteBuffer
import kotlin.math.roundToInt

/** The device's codecs for a clip (`M20.16`): what they declare, and the two at work. */
object TvClipCodecs {
    /**
     * The codecs for [mime] and what each says of itself at a size. Android
     * asks the media service for it, which can hang, so it's never asked on
     * the main thread.
     */
    fun declared(encoder: Boolean, mime: String, width: Int, height: Int): List<Codec> =
        MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos
            .filter { it.isEncoder == encoder && it.supportedTypes.any { t -> t.equals(mime, true) } }
            .filterNot { it.name.endsWith(".secure") }
            .mapNotNull { info ->
                val all = info.getCapabilitiesForType(mime)
                val video = all.videoCapabilities ?: return@mapNotNull null
                // A decoder has the picture to its own even size, as Media3 asks it.
                val w = if (encoder) width else width.upTo(video.widthAlignment)
                val h = if (encoder) height else height.upTo(video.heightAlignment)
                val takes = video.isSizeSupported(w, h)
                Codec(
                    name = info.name,
                    hardware = info.hardware,
                    profiles = all.profileLevels.groupBy({ it.profile }, { it.level }).mapValues { it.value.max() },
                    takesSize = takes && (!encoder || CodecCapabilities.COLOR_FormatSurface in all.colorFormats),
                    maxWidth = video.supportedWidths.upper,
                    maxHeight = video.supportedHeights.upper,
                    fps = if (takes) runCatching { video.getSupportedFrameRatesFor(w, h).upper }.getOrNull() else null,
                    bits = video.bitrateRange.run { lower..upper },
                    hdrEditing = encoder && Build.VERSION.SDK_INT >= 33 &&
                        all.isFeatureSupported(CodecCapabilities.FEATURE_HdrEditing),
                )
            }

    /** Whether a clip of [video] is within a [level], by Android's own tables. */
    fun suits(choice: Choice, video: Video, level: Int): Boolean = runCatching {
        val most = CodecCapabilities.createFromProfileLevel(choice.mime, choice.profile!!, level).videoCapabilities!!
        most.areSizeAndRateSupported(video.format.width, video.format.height, video.fps) &&
            choice.bitRate in most.bitrateRange
    }.getOrDefault(false)

    private fun Int.upTo(alignment: Int) = (this + alignment - 1) / alignment * alignment

    private val MediaCodecInfo.hardware
        get() = if (Build.VERSION.SDK_INT >= 29) {
            isHardwareAccelerated
        } else {
            !name.startsWith("OMX.google.") && !name.startsWith("c2.android.")
        }

    /** What a codec throws, in the words of [TvClipRules]: [why], or that there's no room for one more. */
    inline fun <T> refusing(why: String, name: String, work: () -> T): T = try {
        work()
    } catch (e: Refused) {
        throw e
    } catch (e: Exception) {
        val full = e is MediaCodec.CodecException && (
            e.errorCode == MediaCodec.CodecException.ERROR_INSUFFICIENT_RESOURCE ||
                e.errorCode == MediaCodec.CodecException.ERROR_RECLAIMED
            )
        val detail = if (e is MediaCodec.CodecException) "$e ${e.diagnosticInfo}" else e.toString()
        throw Refused(if (full) TvClipRules.RESOURCE else why, mapOf("codec" to name, "detail" to detail))
    }

    /** As fast as it can, and not in the way of what plays, which has a screen to meet. */
    fun MediaFormat.offline(codec: Codec) {
        setInteger(MediaFormat.KEY_PRIORITY, 1)
        TvClipRules.operatingRate(codec.fps)?.let { setInteger(MediaFormat.KEY_OPERATING_RATE, it) }
    }
}

/** The video's decoder, which draws on [onto]. */
@OptIn(UnstableApi::class)
class TvClipDecoder(choice: Choice, video: Video, onto: Surface) : TvClipJob.Decoder {
    private val name = choice.decoder.name
    private val codec = refusing { MediaCodec.createByCodecName(name) }
    private val info = MediaCodec.BufferInfo()
    private var input = -1
    private var output = -1
    private var ended = false

    init {
        try {
            refusing {
                val f = video.format
                val format = MediaFormat.createVideoFormat(choice.source, f.width, f.height)
                MediaFormatUtil.setCsdBuffers(format, f.initializationData)
                MediaFormatUtil.maybeSetColorInfo(format, f.colorInfo)
                // The largest packets are a keyframe's; a decoder's own guess
                // from the size is far under some of them.
                format.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, maxOf(2 shl 20, f.width * f.height * 3 / 4))
                // The encoder can be the slower of the two, and then it's waited for.
                format.setInteger("allow-frame-drop", 0)
                with(TvClipCodecs) { format.offline(choice.decoder) }
                codec.configure(format, onto, null, 0)
                codec.start()
            }
        } catch (e: Refused) {
            codec.release()
            throw e
        }
    }

    override fun room(): Boolean = refusing {
        if (input < 0) input = codec.dequeueInputBuffer(0)
        input >= 0
    }

    override fun feed(sample: Sample) = refusing {
        codec.getInputBuffer(input)!!.apply {
            clear()
            put(sample.data)
        }
        codec.queueInputBuffer(input, 0, sample.data.size, sample.us, 0)
        input = -1
    }

    override fun end() = refusing {
        codec.queueInputBuffer(input, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
        input = -1
    }

    override fun frame(): Shown? = refusing {
        if (ended) return@refusing Shown(null)
        output = codec.dequeueOutputBuffer(info, 0)
        // A new format, or nothing yet.
        if (output < 0) return@refusing null
        ended = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
        if (ended && info.size == 0) {
            codec.releaseOutputBuffer(output, false)
            Shown(null)
        } else {
            Shown(info.presentationTimeUs)
        }
    }

    override fun draw(us: Long?) = refusing {
        if (us == null) codec.releaseOutputBuffer(output, false) else codec.releaseOutputBuffer(output, us * 1000)
    }

    override fun close() = codec.release()

    private inline fun <T> refusing(work: () -> T): T = TvClipCodecs.refusing(TvClipRules.DECODER, name, work)
}

/** The clip's encoder, whose [surface] the decoder draws on. */
@OptIn(UnstableApi::class)
class TvClipEncoder(choice: Choice, video: Video) : TvClipJob.Encoder<MediaFormat> {
    private val name = choice.encoder.name
    private val codec = refusing { MediaCodec.createByCodecName(name) }
    private val info = MediaCodec.BufferInfo()
    private val colors = colors(video)
    private var output = -1
    private var ended = false

    val surface: Surface

    init {
        var made: Surface? = null
        try {
            refusing {
                val f = video.format
                val format = MediaFormat.createVideoFormat(choice.mime, f.width, f.height)
                copyColors(colors, format)
                format.setInteger(MediaFormat.KEY_COLOR_FORMAT, CodecCapabilities.COLOR_FormatSurface)
                format.setInteger(MediaFormat.KEY_BIT_RATE, choice.bitRate)
                format.setInteger(MediaFormat.KEY_FRAME_RATE, video.fps.roundToInt().coerceAtLeast(1))
                format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
                // Without them the packets are in the order of showing, and
                // the file needs no edit list.
                format.setInteger("max-bframes", 0)
                if (choice.profile != null && choice.upTo != null) {
                    val level = TvClipRules.level(choice.mime, choice.upTo) { TvClipCodecs.suits(choice, video, it) }
                    format.setInteger(MediaFormat.KEY_PROFILE, choice.profile)
                    format.setInteger(MediaFormat.KEY_LEVEL, level)
                }
                val encoder = codec.codecInfo.getCapabilitiesForType(choice.mime).encoderCapabilities
                if (encoder?.isBitrateModeSupported(EncoderCapabilities.BITRATE_MODE_VBR) == true) {
                    format.setInteger(MediaFormat.KEY_BITRATE_MODE, EncoderCapabilities.BITRATE_MODE_VBR)
                }
                with(TvClipCodecs) { format.offline(choice.encoder) }
                codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                made = codec.createInputSurface()
                codec.start()
            }
        } catch (e: Refused) {
            codec.release()
            made?.release()
            throw e
        }
        surface = made!!
    }

    /** The video's own, and for HDR no doubt left. */
    private fun colors(video: Video) = MediaFormat().apply {
        MediaFormatUtil.maybeSetColorInfo(this, video.format.colorInfo)
        if (video.light == Light.SDR) return@apply
        setInteger(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT2020)
        if (!containsKey(MediaFormat.KEY_COLOR_RANGE)) {
            setInteger(MediaFormat.KEY_COLOR_RANGE, MediaFormat.COLOR_RANGE_LIMITED)
        }
        setInteger(
            MediaFormat.KEY_COLOR_TRANSFER,
            if (video.light == Light.HLG) MediaFormat.COLOR_TRANSFER_HLG else MediaFormat.COLOR_TRANSFER_ST2084,
        )
        video.staticInfo?.let { setByteBuffer(MediaFormat.KEY_HDR_STATIC_INFO, ByteBuffer.wrap(it)) }
    }

    /** Those of [from] that [to] hasn't got. */
    private fun copyColors(from: MediaFormat, to: MediaFormat) {
        for (key in COLORS) {
            if (from.containsKey(key) && !to.containsKey(key)) to.setInteger(key, from.getInteger(key))
        }
        val light = MediaFormat.KEY_HDR_STATIC_INFO
        if (from.containsKey(light) && !to.containsKey(light)) to.setByteBuffer(light, from.getByteBuffer(light))
    }

    override fun made(waitUs: Long): Made<MediaFormat>? = refusing {
        while (!ended) {
            output = codec.dequeueOutputBuffer(info, waitUs)
            if (output == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                // The file has its labels from here, and an encoder may leave some out.
                return@refusing Made.Kind(codec.outputFormat.also { copyColors(colors, it) })
            }
            if (output < 0) return@refusing null
            ended = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            // What's in the format already.
            val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
            if (info.size == 0 || config) {
                codec.releaseOutputBuffer(output, false)
                continue
            }
            val data = codec.getOutputBuffer(output)!!
            data.limit(info.offset + info.size).position(info.offset)
            return@refusing Made.Packet(
                data,
                info.presentationTimeUs,
                info.flags and MediaCodec.BUFFER_FLAG_KEY_FRAME != 0,
            )
        }
        Made.End
    }

    override fun free() = refusing { codec.releaseOutputBuffer(output, false) }

    override fun end() = refusing { codec.signalEndOfInputStream() }

    override fun close() {
        codec.release()
        surface.release()
    }

    private inline fun <T> refusing(work: () -> T): T = TvClipCodecs.refusing(TvClipRules.ENCODER, name, work)

    private companion object {
        val COLORS = listOf(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.KEY_COLOR_TRANSFER, MediaFormat.KEY_COLOR_RANGE)
    }
}
