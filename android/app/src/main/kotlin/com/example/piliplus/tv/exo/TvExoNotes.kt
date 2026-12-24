package com.example.piliplus.tv.exo

import android.media.MediaCodec
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlaybackException
import androidx.media3.exoplayer.mediacodec.MediaCodecDecoderException
import androidx.media3.exoplayer.mediacodec.MediaCodecRenderer
import kotlin.math.roundToInt

/**
 * What a dev build logs for the bugs from the user's phones (`M20.10`,
 * `M20.11`, `M20.12`), whose causes the plan wants seen before any fix, and
 * for the seeks to 0:00 or the end (`M27.18`). Each line starts with its
 * task's prefix, so a log can be searched for one: `grep m2010`. Only [on] in
 * a `.dev` or `.debug` package: a release build makes no text at all. Every
 * note is an event's (an open, a seek, a load, a surface, a decoder), never a
 * frame's.
 *
 * `lib/tv/tv_exo_notes.dart` has Dart's half, under the same prefixes; `M20.17`,
 * `M20.18` and `M27.18` have none there.
 */
class TvExoNotes(
    val on: Boolean,
    @PublishedApi internal val write: (String) -> Unit = { Log.i(TAG, it) },
) {
    /** Logs [text] under [prefix]; [text] is made only when [on]. */
    inline fun note(prefix: String, text: () -> String) {
        if (on) write("$prefix ${text()}")
    }

    @OptIn(UnstableApi::class)
    companion object {
        /** `M20.10`: seeks, jumps of the position, and surfaces. */
        const val SEEKS = "m2010"

        /** `M20.11`: 音量均衡, its gain, and the audio it works on. */
        const val LOUDNESS = "m2011"

        /** `M20.12`: the speed, the decoders, and their errors. */
        const val DECODERS = "m2012"

        /** `M20.17`: a sound moved between 直通 and PCM for the speed, or a speed refused. */
        const val SOUND = "m2017"

        /** `M20.18`: the Java heap around a leave ([TvExoHeapLog]). */
        const val HEAP = "m2018"

        /** `M27.18`: the byte each load of a video asks for, and which seeks cut one. */
        const val LOADS = "m2718"

        /** `M20.19`: the silence as a sound moves between 直通 and PCM, part by part ([TvExoOutputs]). */
        const val GAP = "m2019"

        private const val TAG = "TvExoPlayer"

        /** Causes in one line: a chain that names itself again ends here. */
        private const val MAX_CAUSES = 8

        /** Media3's playback state in a word. */
        fun stateName(state: Int?): String = when (state) {
            null -> "none"
            TvExoRules.STATE_IDLE -> "idle"
            TvExoRules.STATE_BUFFERING -> "buffering"
            TvExoRules.STATE_READY -> "ready"
            TvExoRules.STATE_ENDED -> "ended"
            else -> "$state"
        }

        /** Why the position jumped: Media3's `DISCONTINUITY_REASON_*`. */
        fun jumpName(reason: Int): String = when (reason) {
            0 -> "auto"
            1 -> "seek"
            2 -> "seekAdjustment"
            3 -> "skip"
            4 -> "remove"
            5 -> "internal"
            6 -> "silenceSkip"
            else -> "$reason"
        }

        /** A rate to two decimals, `none` where Media3 has none (-1). */
        fun rate(value: Float): String =
            if (value > 0) "${(value * 100).roundToInt() / 100.0}" else "none"

        /** The PCM a processor was given: `16bit/48000Hz/2ch`. */
        fun pcm(format: AudioProcessor.AudioFormat?): String =
            if (format == null || format.encoding == -1) {
                "none"
            } else {
                "${encoding(format.encoding)}/${format.sampleRate}Hz/${format.channelCount}ch"
            }

        /** An audio encoding by name, or Media3's number for the rest. */
        fun encoding(encoding: Int): String = when (encoding) {
            C.ENCODING_PCM_16BIT -> "16bit"
            C.ENCODING_PCM_24BIT -> "24bit"
            C.ENCODING_PCM_32BIT -> "32bit"
            C.ENCODING_PCM_FLOAT -> "float"
            C.ENCODING_AC3 -> "ac3"
            C.ENCODING_E_AC3 -> "eac3"
            C.ENCODING_E_AC3_JOC -> "eac3-joc"
            else -> "encoding$encoding"
        }

        /**
         * [error] and every cause below it, outermost first, with what the
         * decoder said of itself: the codec's own error code, whether
         * Android calls it transient or recoverable, and its diagnostic
         * text. The classes with something to say are named here, since a
         * release-mode build shortens Media3's names. Links lose their
         * query strings.
         */
        fun chain(error: Throwable): String =
            generateSequence(error) { it.cause }.take(MAX_CAUSES).joinToString(" <- ") {
                val facts = when (it) {
                    is ExoPlaybackException ->
                        "ExoPlaybackException[renderer=${it.rendererName}]"
                    is MediaCodecRenderer.DecoderInitializationException ->
                        "DecoderInitializationException[decoder=${it.codecInfo?.name} diag=${it.diagnosticInfo}]"
                    is MediaCodecDecoderException ->
                        "MediaCodecDecoderException[decoder=${it.codecInfo?.name} " +
                            "code=${hex(it.errorCode)} diag=${it.diagnosticInfo}]"
                    is MediaCodec.CodecException ->
                        "CodecException[code=${hex(it.errorCode)} transient=${it.isTransient} " +
                            "recoverable=${it.isRecoverable} diag=${it.diagnosticInfo}]"
                    else -> it.javaClass.simpleName
                }
                "$facts: ${redact(it.message ?: "")}"
            }

        private fun hex(code: Int) = "0x${Integer.toHexString(code)}"

        /** Stream URLs carry signed query strings. */
        fun redact(text: String): String = text.replace(Regex("\\?[^ ]*"), "?…")
    }
}
