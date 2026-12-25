package com.example.piliplus.tv.exo

import android.content.Context
import android.media.MediaFormat
import android.os.Handler
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DecoderReuseEvaluation
import androidx.media3.exoplayer.ExoPlaybackException
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.FormatHolder
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import androidx.media3.exoplayer.audio.MediaCodecAudioRenderer
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sqrt

/**
 * Audio normalization on ExoPlayer (M17.6, decision 13): two audio processors
 * on decoded PCM, in place of mpv's `loudnorm` and `dynaudnorm` filters.
 * Passthrough tracks (杜比全景声, E-AC-3) never reach a processor, so they
 * aren't normalized, but for while a speed other than 1x has them decoded
 * ([TvExoSpeedSink]).
 *
 * Adapted from loneshu7/PiliPlusPlus (GPL-3.0), commit 5bdf4bfd6,
 * `AudioNormalizationProcessor.kt`: the PCM handling, the RMS window and the
 * limiter with an instant attack and a linear release. Its filters and
 * equalizer aren't taken.
 *
 * Both processors stay in the sink's chain for the player's life and pass
 * audio through untouched until Dart configures them, so the preset can
 * change without rebuilding the player.
 */
@OptIn(UnstableApi::class)
abstract class TvExoNormalizer : BaseAudioProcessor() {
    private var limiterGain = 1.0
    private var applied: Any? = null

    /** For a dev build's log (`M20.11`), set by the engine that made this. */
    var notes: TvExoNotes? = null

    /** This processor's name in the log. */
    protected abstract val label: String

    /** The audio last given to [onConfigure], for [describe]. */
    @Volatile
    private var configured: AudioProcessor.AudioFormat? = null

    /** The settings now in force, or null to pass audio through. */
    protected abstract val settings: Any?

    /** The ceiling for the limiter, as a linear sample peak. */
    protected abstract fun ceiling(settings: Any): Double

    /** The gain wanted for the next frame, before the limiter. */
    protected abstract fun frameGain(settings: Any, frame: DoubleArray, channels: Int, sampleRate: Int): Double

    /** Called when the settings change or the stream is flushed. */
    protected open fun resetState(settings: Any?) {}

    /**
     * 16-bit and float PCM only. Anything else (24- or 32-bit PCM, say) goes
     * past this processor untouched, unbalanced: throwing here would fail the
     * whole audio sink, and the video with it (M17.11 review).
     */
    override fun onConfigure(inputAudioFormat: AudioProcessor.AudioFormat): AudioProcessor.AudioFormat {
        configured = inputAudioFormat
        notes?.note(TvExoNotes.LOUDNESS) { "configured ${describe()}" }
        if (inputAudioFormat.encoding != C.ENCODING_PCM_16BIT &&
            inputAudioFormat.encoding != C.ENCODING_PCM_FLOAT
        ) {
            return AudioProcessor.AudioFormat.NOT_SET
        }
        return inputAudioFormat
    }

    /**
     * For the log: the audio this processor last got, whether it takes that
     * kind, and the settings in force (`off` passes audio through).
     */
    fun describe(): String {
        val format = configured
        val takes = format?.encoding == C.ENCODING_PCM_16BIT || format?.encoding == C.ENCODING_PCM_FLOAT
        return "$label pcm=${TvExoNotes.pcm(format)} active=$takes settings=${settings ?: "off"}"
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        if (!inputBuffer.hasRemaining()) return
        val output = replaceOutputBuffer(inputBuffer.remaining()).order(inputBuffer.order())
        val current = settings
        // Equal settings sent again (each open sends them) keep the gain
        // and the limiter where they are (`M19.16`).
        if (current != applied) reset(current)
        if (current == null) {
            output.put(inputBuffer)
            output.flip()
            return
        }
        val channels = inputAudioFormat.channelCount
        val sampleRate = inputAudioFormat.sampleRate
        val float = inputAudioFormat.encoding == C.ENCODING_PCM_FLOAT
        val frame = DoubleArray(channels)
        val ceiling = ceiling(current)
        val release = RELEASE_PER_SECOND / sampleRate
        while (inputBuffer.remaining() >= channels * (if (float) 4 else 2)) {
            var peak = 0.0
            for (c in 0 until channels) {
                frame[c] = if (float) inputBuffer.float.toDouble() else inputBuffer.short / 32768.0
                peak = maxOf(peak, abs(frame[c]))
            }
            val wanted = frameGain(current, frame, channels, sampleRate)
            val limited = if (peak == 0.0) wanted else min(wanted, ceiling / peak)
            limiterGain = if (limited < limiterGain) limited else min(limited, limiterGain + release)
            for (c in 0 until channels) {
                val sample = frame[c] * limiterGain
                if (float) {
                    output.putFloat(sample.toFloat())
                } else {
                    output.putShort((sample * 32767.0).toInt().coerceIn(-32768, 32767).toShort())
                }
            }
        }
        output.flip()
    }

    override fun onFlush() = reset(settings)

    override fun onReset() = reset(settings)

    private fun reset(current: Any?) {
        if (current != applied) notes?.note(TvExoNotes.LOUDNESS) { "applied $label settings=${current ?: "off"}" }
        applied = current
        limiterGain = 1.0
        resetState(current)
    }

    private companion object {
        // loneshu7's release: back to unity gain in 0.08 s.
        const val RELEASE_PER_SECOND = 1.0 / 0.08
    }
}

/**
 * 预设 loudnorm: one gain for the whole video, from the loudness Bilibili
 * measured (`Volume`: target minus measured integrated loudness), and a
 * limiter at the preset's true-peak target. The limiter reads sample peaks,
 * not oversampled true peaks, so it can let an inter-sample peak through.
 */
class TvExoLoudnessProcessor : TvExoNormalizer() {
    /**
     * A gain that isn't a number is none, and the ceiling is loudnorm's `TP`
     * range, −9 to 0 dB, so neither can silence the audio (`M19.7`, `N18`).
     */
    data class Settings(val gainDb: Double, val ceilingDb: Double) {
        val gain: Double = if (gainDb.isFinite()) 10.0.pow(gainDb / 20.0) else 1.0
        val ceiling: Double =
            if (ceilingDb.isNaN()) 1.0 else 10.0.pow(ceilingDb.coerceIn(-9.0, 0.0) / 20.0)
    }

    @Volatile
    var current: Settings? = null

    override val label get() = "loudness"

    override val settings: Any? get() = current

    override fun ceiling(settings: Any) = (settings as Settings).ceiling

    override fun frameGain(settings: Any, frame: DoubleArray, channels: Int, sampleRate: Int) =
        (settings as Settings).gain
}

/**
 * 预设 dynaudnorm (`dynaudnorm=g=5:f=250:r=0.9:p=0.5`): a gain per frame of
 * [Settings.frameMs], toward [Settings.targetRms] and at most
 * [Settings.maxGain], smoothed over about [Settings.window] frames, and a
 * limiter at [Settings.peak]. ffmpeg smooths with a Gaussian over `g` frames;
 * this smooths exponentially over the same span, as loneshu7 does.
 *
 * With no target RMS (`r` missing or 0, ffmpeg's default), the gain is the
 * one that brings the frame's peak to [Settings.peak], as ffmpeg's is. Before
 * `M19.7` (`F9`) it aimed at an RMS of 0 and sank to [MIN_GAIN], −40 dB.
 */
class TvExoDynamicNormalizer : TvExoNormalizer() {
    data class Settings(
        val frameMs: Int,
        val window: Int,
        val targetRms: Double,
        val peak: Double,
        val maxGain: Double,
    ) {
        companion object {
            /**
             * Settings from Dart's numbers, each in ffmpeg's range, and its
             * default where it isn't a number (`M19.7`, `N18`). Dart checks
             * them too; this keeps a bad value from failing the audio sink
             * or overflowing a frame's length.
             */
            fun of(frameMs: Double, window: Double, targetRms: Double, peak: Double, maxGain: Double) = Settings(
                frameMs = sane(frameMs, 500.0, 10.0, 8000.0).toInt(),
                window = sane(window, 31.0, 3.0, 301.0).toInt(),
                targetRms = sane(targetRms, 0.0, 0.0, 1.0),
                peak = sane(peak, 0.95, 0.1, 1.0),
                maxGain = sane(maxGain, 10.0, 1.0, 100.0),
            )

            private fun sane(value: Double, default: Double, min: Double, max: Double) =
                if (value.isNaN()) default else value.coerceIn(min, max)
        }
    }

    @Volatile
    var current: Settings? = null

    override val label get() = "dynamic"

    override val settings: Any? get() = current

    private var gain = 1.0
    private var sumSquares = 0.0
    private var framePeak = 0.0
    private var frames = 0L

    override fun resetState(settings: Any?) {
        gain = 1.0
        sumSquares = 0.0
        framePeak = 0.0
        frames = 0
    }

    override fun ceiling(settings: Any) = (settings as Settings).peak.coerceIn(0.0, 1.0)

    override fun frameGain(settings: Any, frame: DoubleArray, channels: Int, sampleRate: Int): Double {
        val s = settings as Settings
        for (c in 0 until channels) {
            sumSquares += frame[c] * frame[c]
            framePeak = maxOf(framePeak, abs(frame[c]))
        }
        frames++
        if (frames >= maxOf(1L, s.frameMs.toLong() * sampleRate / 1000)) {
            val rms = sqrt(sumSquares / (frames * channels))
            gain += (localGain(s, rms, framePeak) - gain) * (2.0 / (maxOf(1, s.window) + 1))
            sumSquares = 0.0
            framePeak = 0.0
            frames = 0
        }
        return gain
    }

    internal companion object {
        const val MIN_GAIN = 0.01

        /**
         * A frame's gain before smoothing: the one that brings its peak to
         * [Settings.peak], and with a target RMS no more than the one that
         * brings its RMS there, from [MIN_GAIN] to the most gain, as ffmpeg's
         * `get_max_local_gain`. Before `M19.16` (lead 8) the RMS gain wasn't
         * capped by the peak's, so 预设's `r=0.9` raised frames up to 10×
         * into the limiter, which pumped and lifted the noise. A silent
         * frame gets the most gain, as in ffmpeg.
         */
        fun localGain(s: Settings, rms: Double, peak: Double): Double {
            val most = maxOf(MIN_GAIN, s.maxGain)
            val toPeak = if (peak > 0) s.peak / peak else most
            val wanted = if (s.targetRms > 0 && rms > 0) min(s.targetRms / rms, toPeak) else toPeak
            return wanted.coerceIn(MIN_GAIN, most)
        }
    }
}

/**
 * Media3's processors for the sink, but with the clock at 1x while a sound
 * goes out undecoded (`M20.17`). Media3 1.11.1 turns what has been played
 * into media time by the last speed its speed changer was set to, and never
 * sets it for an undecoded sound. After a video at 1.5x, the clock and the
 * picture ran at 1.5x over a 杜比全景声 that played at 1x, and the next speed
 * pick held the picture until the sound had caught up.
 */
@OptIn(UnstableApi::class)
class TvExoSpeedChain(vararg processors: AudioProcessor) :
    DefaultAudioSink.DefaultAudioProcessorChain(*processors) {
    /** The sound now going out is undecoded: [TvExoSpeedSink] says so. */
    var undecoded = false

    // The sink only calls this for PCM, as that takes over.
    override fun applyPlaybackParameters(playbackParameters: PlaybackParameters): PlaybackParameters {
        undecoded = false
        return super.applyPlaybackParameters(playbackParameters)
    }

    override fun getMediaDuration(playoutDuration: Long): Long =
        if (undecoded) playoutDuration else super.getMediaDuration(playoutDuration)
}

/**
 * The audio sink, with 倍速 for a sound the output takes undecoded (直通:
 * 杜比全景声, E-AC-3; `M20.17`). Only PCM can be sped up, and Media3 puts the
 * speed of an undecoded sound back to 1x without a word. Here
 * [TvExoRules.speedPath] decides: at any other speed the sink takes that
 * sound only decoded, and [TvExoAudioRenderer] moves it over. With nothing to
 * decode it, the speed is refused at once and reads 1x.
 *
 * Runs on the playback thread, but for its making.
 */
@OptIn(UnstableApi::class)
class TvExoSpeedSink(
    sink: AudioSink,
    private val chain: TvExoSpeedChain,
    private val outputs: TvExoOutputs,
    private val notes: TvExoNotes,
    private val refused: (open: Int, speed: Float) -> Unit,
    private val decodes: (Format) -> Boolean,
) : ForwardingAudioSink(sink) {
    /**
     * The open whose sound this is, for [refused]: [TvExoSpeedPick] sets it,
     * before that sound. Its decoder is tried again if it [failed] in the last
     * one: Android may only have taken it back (`M27.22`).
     */
    var open = 0
        set(value) {
            field = value
            failed.clear()
        }

    /** The speed picked last, or 1x once refused. */
    private var asked = PlaybackParameters.DEFAULT

    /** What the sink was last set up for: PCM, or an undecoded sound. */
    private var input: Format? = null

    /** The sink couldn't take the last buffer whole, and waits for the rest of it. */
    private var partial = false

    /** The sound that went out last did so undecoded, and nothing has cut it off since. */
    private var lastUndecoded = false

    /** The kinds of sound whose decoder failed in this [open]. */
    private val failed = HashSet<String?>()

    private fun path(format: Format): TvExoRules.SpeedPath =
        TvExoRules.speedPath(asked.speed) { format.sampleMimeType !in failed && decodes(format) }

    private fun undecoded(format: Format?) = format != null && format.sampleMimeType != MimeTypes.AUDIO_RAW

    /** Whether the output takes [format] undecoded, so a decoder is only ever here for the speed. */
    fun passes(format: Format): Boolean =
        undecoded(format) && super.getFormatSupport(format) != SINK_FORMAT_UNSUPPORTED

    private fun decodesForSpeed(format: Format): Boolean =
        passes(format) && path(format) == TvExoRules.SpeedPath.DECODE

    override fun supportsFormat(format: Format): Boolean = getFormatSupport(format) != SINK_FORMAT_UNSUPPORTED

    override fun getFormatSupport(format: Format): Int =
        if (decodesForSpeed(format)) SINK_FORMAT_UNSUPPORTED else super.getFormatSupport(format)

    override fun setPlaybackParameters(playbackParameters: PlaybackParameters) {
        asked = playbackParameters
        val now = input
        when {
            now == null || !undecoded(now) -> super.setPlaybackParameters(playbackParameters)
            path(now) == TvExoRules.SpeedPath.REFUSE -> refuse(now, "no decoder")
            // Else it waits for the PCM, in [configure]: given now, the sink
            // would undo it with the next undecoded sample.
        }
    }

    override fun getPlaybackParameters(): PlaybackParameters =
        if (undecoded(input)) asked else super.getPlaybackParameters()

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        super.configure(audioSinkConfig)
        val format = audioSinkConfig.format
        input = format
        if (undecoded(format)) {
            // A speed left over from the last video.
            if (path(format) == TvExoRules.SpeedPath.REFUSE) refuse(format, "no decoder")
        } else if (super.getPlaybackParameters() != asked) {
            super.setPlaybackParameters(asked)
        }
    }

    override fun handleBuffer(buffer: ByteBuffer, presentationTimeUs: Long, encodedAccessUnitCount: Int): Boolean {
        // For the output that the sink makes here, once the old one is done.
        val fromUndecoded = lastUndecoded && !undecoded(input)
        outputs.startMs = if (fromUndecoded) TvExoRules.startMs(asked.speed) else null
        val taken = super.handleBuffer(buffer, presentationTimeUs, encodedAccessUnitCount)
        partial = !taken
        // Only now: until then the sound before it may still be playing out.
        if (taken) lastUndecoded = undecoded(input)
        if (taken && lastUndecoded) chain.undecoded = true
        return taken
    }

    /** A seek or the end of an open: the next output follows on from no sound. */
    override fun flush() {
        lastUndecoded = false
        super.flush()
    }

    /** The sound of an open is over; the next one's isn't known yet. */
    fun closed() {
        input = null
    }

    /** The sound is told to move to [path]. */
    fun moving(path: String) = outputs.moving("to $path at speed ${asked.speed}")

    /** [format]'s decoder failed: it goes out undecoded from here on, at 1x. */
    fun giveUp(format: Format) {
        failed += format.sampleMimeType
        // The rest of that buffer goes with its decoder, and Media3's sink
        // takes no other until it's flushed.
        if (partial) flush()
        if (asked.speed == 1f) {
            // It was still handing out what it had after a pick back to 1x.
            notes.note(TvExoNotes.SOUND) { "the decoder failed at speed 1.0, ${format.sampleMimeType}" }
        } else {
            refuse(format, "the decoder failed")
        }
    }

    private fun refuse(format: Format, why: String) {
        notes.note(TvExoNotes.SOUND) { "speed ${asked.speed} refused: $why, ${format.sampleMimeType}" }
        // Media3's clock tells the player too, but it doesn't read a sink with
        // nothing left to play (`M27.21`).
        refused(open, asked.speed)
        // For PCM still in the sink too: after a video's last sound, no
        // [configure] comes to bring the undecoded one's 1x (`M27.21`).
        setPlaybackParameters(PlaybackParameters.DEFAULT)
    }
}

/**
 * The speed Dart asks for, and what it's told of a refusal (`M27.21`). On the
 * main thread.
 *
 * A refusal comes from [TvExoSpeedSink] itself, before Media3 reports the same
 * change, which is then no news. It counts only for the open and the speed it
 * was about: another one asked for since gets its own answer.
 */
@OptIn(UnstableApi::class)
class TvExoSpeedPick(private val tell: (asked: Float, speed: Float) -> Unit) {
    /** The speed asked for last, or the one that plays since. */
    private var asked = 1f

    /** The open that plays, as Dart numbered it. */
    private var open = 0

    fun ask(player: ExoPlayer?, speed: Float) {
        asked = speed
        player?.setPlaybackSpeed(speed)
    }

    /**
     * Asks for [speed] again, for the sound of [open], whose media [player]
     * was just given: Dart may have missed what became of it before. 1x goes
     * first: where the last sound's refusal is still on its way here, [player]
     * takes [speed] for the one it has, and drops it.
     */
    fun onOpen(player: ExoPlayer, sink: TvExoSpeedSink?, open: Int, speed: Float) {
        this.open = open
        // On the playback thread, once the last sound is off.
        player.createMessage { _, _ -> sink?.open = open }.send()
        ask(player, 1f)
        ask(player, speed)
    }

    /** The player's speed is [speed] now: the one asked for, or Media3's own choice. */
    fun onChanged(speed: Float) {
        if (speed == asked) return
        val was = asked
        asked = speed
        tell(was, speed)
    }

    /** The sink refused [speed] for the sound of [open], which plays at 1x. */
    fun onRefused(player: ExoPlayer?, open: Int, speed: Float) {
        if (open != this.open || speed != asked) return
        ask(player, 1f)
        tell(speed, 1f)
    }
}

/**
 * The audio renderer. It moves a sound between 直通 and PCM as the speed is
 * picked, as [TvExoSpeedSink] wants it (`M20.17`), by telling Media3 that the
 * same format starts over: what the output already has plays out, and the next
 * samples take the other path. No seek, no load and no new video decoder.
 *
 * A FLAC stream with no input size from its container (DASH's fragmented MP4)
 * gets one from its STREAMINFO ([TvExoRules.flacMaxInputSize], `M19.16`). The
 * decoder's default 32 KB failed a Hi-Res video at its first larger frame.
 */
@OptIn(UnstableApi::class)
class TvExoAudioRenderer(
    context: Context,
    factory: MediaCodecAdapter.Factory,
    selector: MediaCodecSelector,
    fallback: Boolean,
    handler: Handler,
    listener: AudioRendererEventListener,
    private val sink: TvExoSpeedSink,
    private val notes: TvExoNotes,
) : MediaCodecAudioRenderer(context, factory, selector, fallback, handler, listener, sink) {
    /** The sound as the video has it. */
    private var format: Format? = null

    /** A speed was picked, and the sound may have to change paths. */
    private var due = false

    /** Media3 was told to start over, and no sample has come out since. */
    private var restarting = false

    /** The path last noted in the log. */
    private var noted: Pair<Format, Boolean>? = null

    override fun setPlaybackParameters(playbackParameters: PlaybackParameters) {
        super.setPlaybackParameters(playbackParameters)
        due = true
    }

    override fun onInputFormatChanged(formatHolder: FormatHolder): DecoderReuseEvaluation? {
        format = formatHolder.format
        return super.onInputFormatChanged(formatHolder)
    }

    override fun render(positionUs: Long, elapsedRealtimeUs: Long) {
        followSpeed()
        try {
            super.render(positionUs, elapsedRealtimeUs)
        } catch (e: ExoPlaybackException) {
            val sound = format
            if (sound == null || isBypassEnabled || TvExoRules.errorKind(e.errorCode) != "decoder" ||
                !sink.passes(sound)
            ) {
                throw e
            }
            // This decoder is only here for the speed, so the video goes on
            // without it. The speed may be back at 1x by now.
            sink.giveUp(sound)
            releaseCodec()
            startOver(sound)
        }
    }

    private fun followSpeed() {
        // Once the end is read, what is left plays out on the path it's on:
        // Media3 never feeds a decoder made after that, so two picks would
        // leave the video without an end. A seek back follows the pick.
        if (!due || restarting || hasReadStreamToEnd()) return
        due = false
        val sound = format ?: return
        val undecoded = shouldUseBypass(sound)
        if (undecoded == isBypassEnabled) return
        notes.note(TvExoNotes.SOUND) {
            "sound to ${path(undecoded)} for speed ${playbackParameters.speed}, ${sound.sampleMimeType}"
        }
        sink.moving(path(undecoded))
        startOver(sound)
    }

    private fun startOver(sound: Format) {
        restarting = true
        onInputFormatChanged(FormatHolder().apply { format = sound })
    }

    override fun onOutputFormatChanged(format: Format, mediaFormat: MediaFormat?) {
        super.onOutputFormatChanged(format, mediaFormat)
        restarting = false
        val now = format to isBypassEnabled
        if (now != noted && this.format?.let { TvExoRules.passable(it.sampleMimeType) } == true) {
            notes.note(TvExoNotes.SOUND) {
                "sound is ${path(isBypassEnabled)} at speed ${playbackParameters.speed}, ${format.sampleMimeType}"
            }
        }
        noted = now
    }

    private fun path(undecoded: Boolean) = if (undecoded) "passthrough" else "pcm"

    override fun onPositionReset(positionUs: Long, joining: Boolean, sampleStreamIsResetToKeyFrame: Boolean) {
        super.onPositionReset(positionUs, joining, sampleStreamIsResetToKeyFrame)
        // A seek makes Media3 forget that it was told to start over.
        if (restarting) {
            restarting = false
            due = true
        }
    }

    override fun onDisabled() {
        format = null
        restarting = false
        noted = null
        sink.closed()
        super.onDisabled()
    }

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

    private companion object {
        const val TAG = "TvExoPlayer"
    }
}
