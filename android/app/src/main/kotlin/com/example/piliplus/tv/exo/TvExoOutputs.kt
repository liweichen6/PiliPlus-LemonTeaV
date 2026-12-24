package com.example.piliplus.tv.exo

import android.os.Build
import android.os.SystemClock
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioTrackAudioOutput
import androidx.media3.exoplayer.audio.ForwardingAudioOutput
import androidx.media3.exoplayer.audio.ForwardingAudioOutputProvider
import java.nio.ByteBuffer

/**
 * The outputs Media3's sink plays into, one Android `AudioTrack` each, with a
 * shorter silence when a 倍速 pick ends 直通 (`M20.19`).
 *
 * A new track plays nothing until its whole buffer is full: 0.5 s of PCM. The
 * sound before it has ended by then, and on `<physical-tv>` the decoder took
 * 0.2 s to fill it at 1.5x, and 0.3 s at 2x. With [startMs] set, a PCM track
 * plays as soon as it holds that much. Its buffer is as big as before, and the
 * rest fills up while it plays. Every other track starts Android's way.
 *
 * A dev build also logs each part of such a move, under `m2019`.
 *
 * Runs on the playback thread, but for its making. [now] and [startAt] are
 * for the tests.
 */
@OptIn(UnstableApi::class)
class TvExoOutputs(
    outputs: AudioOutputProvider,
    private val notes: TvExoNotes,
    private val now: () -> Long = SystemClock::elapsedRealtime,
    private val startAt: (AudioOutput, Int) -> Int? = ::startAt,
) : ForwardingAudioOutputProvider(outputs) {
    /** What the next PCM track has to hold before it plays; null for all it can. */
    var startMs: Int? = null

    // For the log: when the move under way began, and when the sound before it
    // ended. No move once the new sound is heard.
    private var movedAt: Long? = null
    private var endedAt: Long? = null

    override fun getAudioOutput(config: AudioOutputProvider.OutputConfig): AudioOutput {
        val from = now()
        val output = super.getAudioOutput(config)
        // How many bytes it plays at: all it can hold, or fewer.
        var level = config.bufferSize
        val ms = startMs
        if (ms != null && Util.isEncodingLinearPcm(config.encoding)) {
            val frames = ms * config.sampleRate / 1000
            val frame = Util.getPcmFrameSize(config.encoding, Integer.bitCount(config.channelMask))
            startAt(output, frames)?.let { level = it * frame }
        }
        if (!notes.on) return output
        note {
            "${TvExoNotes.encoding(config.encoding)} track made in ${now() - from}ms, " +
                "plays once it has $level of ${config.bufferSize} bytes"
        }
        return Logged(output, level)
    }

    /** For the log: the sound starts to move, [how]. */
    fun moving(how: String) {
        movedAt = now()
        endedAt = null
        note { how }
    }

    private inline fun note(text: () -> String) {
        val at = movedAt ?: return
        notes.note(TvExoNotes.GAP) { "+${now() - at}ms ${text()}" }
    }

    /** A dev build's log of one track: the end of the old one, the start of the new. */
    private inner class Logged(output: AudioOutput, private val level: Int) : ForwardingAudioOutput(output) {
        private var written = 0
        private var enough = false

        init {
            output.addListener(object : AudioOutput.Listener {
                override fun onPositionAdvancing(playoutStartSystemTimeMs: Long) =
                    heard(maxOf(0L, System.currentTimeMillis() - playoutStartSystemTimeMs))

                override fun onOffloadDataRequest() {}
                override fun onOffloadPresentationEnded() {}
                override fun onUnderrun() {}
                override fun onReleased() {}
            })
        }

        override fun play() {
            val from = now()
            super.play()
            note { "told to play, ${now() - from}ms in the call" }
        }

        override fun write(buffer: ByteBuffer, encodedAccessUnitCount: Int, presentationTimeUs: Long): Boolean {
            if (enough) return super.write(buffer, encodedAccessUnitCount, presentationTimeUs)
            val before = buffer.remaining()
            val taken = super.write(buffer, encodedAccessUnitCount, presentationTimeUs)
            written += before - buffer.remaining()
            if (written >= level || !taken) {
                enough = true
                note { "has $written bytes, enough to play" }
            }
            return taken
        }

        override fun stop() {
            super.stop()
            note { "the old track has all its sound, and plays out" }
        }

        override fun release() {
            endedAt = now()
            note { "the old track is done" }
            super.release()
        }

        private fun heard(agoMs: Long) {
            val at = now() - agoMs
            note { "heard ${agoMs}ms ago, silent for ${endedAt?.let { "${at - it}ms" } ?: "-"}" }
            movedAt = null
        }
    }

    private companion object {
        /**
         * Has [output] play once it holds [frames], and returns what Android
         * made of that. Null before Android 12, where a track always fills up
         * first.
         */
        fun startAt(output: AudioOutput, frames: Int): Int? {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || output !is AudioTrackAudioOutput) return null
            return output.audioTrack.setStartThresholdInFrames(frames)
        }
    }
}
