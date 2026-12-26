package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.DataReader
import androidx.media3.common.Format
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.ChunkIndex
import androidx.media3.extractor.DefaultExtractorInput
import androidx.media3.extractor.DiscardingTrackOutput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.mp4.FragmentedMp4Extractor
import androidx.media3.extractor.text.SubtitleParser
import com.example.piliplus.tv.clip.TvClipRules.Refused
import java.io.IOException

/**
 * Reads one track of a video for a clip (`M20.16`): the packets from the
 * keyframe before a time on, one at a time, in the order of the file.
 *
 * Bilibili's tracks are fragmented MP4 with an index of pieces of 5 s. Media3's
 * extractor reads them, the one that the player has too, so times and sizes
 * are the player's. [open] reads the index, and then only the pieces that the
 * clip needs are asked for, by their exact place in the file: an open end would
 * have the thread ripper fetch up to 12 MB more than that.
 *
 * A read that fails starts again at the byte it had come to, [RETRIES] times in a
 * row: a seek in the player cuts the ripper's loads of the moment, the clip's
 * too.
 *
 * [check] is called between reads and throws to end them. All of it is one
 * thread's.
 */
@OptIn(UnstableApi::class)
class TvClipReader(
    private val source: Source,
    private val type: Int,
    private val check: () -> Unit = {},
    private val retryMs: Long = 300,
) {
    /** The bytes of one address. */
    interface Source : DataReader {
        /** Starts at [from] for [length] bytes. Throws [LinkGone] for a dead link. */
        fun open(from: Long, length: Long)

        /** Ends the read that [open] started. Harmless without one. */
        fun close()
    }

    /** The server won't give the file: the link is too old. */
    class LinkGone(cause: Throwable?) : IOException("link gone", cause)

    /** A packet as it is in the file, H.264's and HEVC's units after start codes. */
    class Sample(val us: Long, val key: Boolean, val data: ByteArray)

    lateinit var format: Format
        private set

    /** How much was read, and for how long. */
    var bytes = 0L
        private set
    val ms get() = ns / 1_000_000
    private var ns = 0L

    /** The first frame's time by the index. ExoPlayer counts it in; mpv's position starts there. */
    val beginsUs get() = index?.timesUs?.first()

    /** Whether it waits for the network now, for the watchdog of the codecs. */
    @Volatile
    var waiting = false
        private set

    private val extractor = FragmentedMp4Extractor(SubtitleParser.Factory.UNSUPPORTED, 0)
    private val samples = ArrayDeque<Sample>()
    private val track = Track()
    private val data = Bytes()
    private lateinit var input: DefaultExtractorInput
    private var index: ChunkIndex? = null
    private var ready = false

    /** Goes to the last keyframe at or before [fromUs], for a clip up to [toUs]. */
    fun open(fromUs: Long, toUs: Long) = timed {
        extractor.init(object : ExtractorOutput {
            override fun track(id: Int, type: Int): TrackOutput =
                if (type == this@TvClipReader.type) track else DiscardingTrackOutput()

            override fun endTracks() = Unit

            override fun seekMap(seekMap: SeekMap) {
                index = seekMap as? ChunkIndex
                ready = true
            }
        })
        input = DefaultExtractorInput(data, 0, C.LENGTH_UNSET.toLong())
        data.go(0, HEAD)
        while (!ready) {
            if (!step()) break
        }
        val pieces = index ?: throw Refused(TvClipRules.FAILED, mapOf("detail" to "no index"))
        if (!::format.isInitialized) throw Refused(TvClipRules.FAILED, mapOf("detail" to "no track"))
        val last = pieces.getChunkIndex(maxOf(fromUs, toUs))
        var piece = pieces.getChunkIndex(fromUs)
        while (true) {
            samples.clear()
            track.clear()
            val at = pieces.offsets[piece]
            extractor.seek(at, fromUs)
            input = DefaultExtractorInput(data, at, C.LENGTH_UNSET.toLong())
            data.go(at, pieces.offsets[last] + pieces.sizes[last])
            fill()
            // The frames shown before a piece's first keyframe can be in it,
            // and need the piece before to be decoded.
            if (piece == 0 || samples.isNotEmpty() && samples.first().us <= fromUs) break
            piece--
        }
    }

    /** The next packet, or null at the end of the video. */
    fun next(): Sample? = timed {
        fill()
        samples.removeFirstOrNull()
    }

    /** The packet that [next] gives. */
    fun peek(): Sample? = timed {
        fill()
        samples.firstOrNull()
    }

    /** Puts back what [next] gave. */
    fun back(sample: Sample) = samples.addFirst(sample)

    fun close() = source.close()

    private fun fill() {
        while (samples.isEmpty()) if (!step()) return
    }

    /** Reads some more of the file. False at its end. */
    private fun step(): Boolean {
        check()
        val seek = PositionHolder()
        when (extractor.read(input, seek)) {
            Extractor.RESULT_CONTINUE -> return true
            Extractor.RESULT_SEEK -> {
                input = DefaultExtractorInput(data, seek.position, C.LENGTH_UNSET.toLong())
                data.go(seek.position, seek.position + HEAD)
                return true
            }
            else -> return false
        }
    }

    private inline fun <T> timed(work: () -> T): T {
        val since = System.nanoTime()
        waiting = true
        try {
            return work()
        } finally {
            waiting = false
            ns += System.nanoTime() - since
        }
    }

    /** The file's bytes, asked for in ranges and again after a failure. */
    private inner class Bytes : DataReader {
        private var at = 0L
        private var end = 0L
        private var opened = false
        private var failures = 0

        fun go(from: Long, to: Long) {
            end()
            at = from
            end = to
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            while (true) {
                check()
                if (at >= end && !longer()) return C.RESULT_END_OF_INPUT
                try {
                    if (!opened) {
                        source.open(at, end - at)
                        opened = true
                    }
                    val n = source.read(buffer, offset, minOf(length.toLong(), end - at).toInt())
                    if (n < 0) return C.RESULT_END_OF_INPUT
                    at += n
                    bytes += n
                    failures = 0
                    return n
                } catch (e: IOException) {
                    end()
                    // The one that ended it, if the read was cut for that.
                    check()
                    if (e is LinkGone || ++failures > RETRIES) throw e
                    Thread.sleep(retryMs * failures)
                }
            }
        }

        /**
         * A little more than was asked for at first: the index when it's a
         * long one, and the few frames that the decoder wants past the end.
         */
        private fun longer(): Boolean {
            val pieces = index
            val last = if (pieces == null) Long.MAX_VALUE else pieces.offsets.last() + pieces.sizes.last()
            if (at >= last) return false
            end()
            end = minOf(last, at + STEP)
            return true
        }

        private fun end() {
            if (opened) source.close()
            opened = false
        }
    }

    /** Puts the packets together. */
    private inner class Track : TrackOutput {
        private var held = ByteArray(0)
        private var size = 0

        fun clear() {
            size = 0
        }

        override fun format(format: Format) {
            this@TvClipReader.format = format
        }

        override fun sampleData(input: DataReader, length: Int, allowEndOfInput: Boolean, part: Int): Int {
            room(length)
            val n = input.read(held, size, length)
            if (n == C.RESULT_END_OF_INPUT) {
                if (allowEndOfInput) return n
                throw IOException("the file ends in a packet")
            }
            size += n
            return n
        }

        override fun sampleData(data: ParsableByteArray, length: Int, part: Int) {
            room(length)
            data.readBytes(held, size, length)
            size += length
        }

        override fun sampleMetadata(timeUs: Long, flags: Int, size: Int, offset: Int, cryptoData: TrackOutput.CryptoData?) {
            val end = this.size - offset
            val key = flags and C.BUFFER_FLAG_KEY_FRAME != 0
            samples += Sample(timeUs, key, held.copyOfRange(end - size, end))
            held.copyInto(held, 0, end, this.size)
            this.size = offset
        }

        private fun room(length: Int) {
            if (size + length > held.size) held = held.copyOf(maxOf(size + length, held.size * 2))
        }
    }

    private companion object {
        /** Holds the index of a video of some hours. */
        const val HEAD = 64L shl 10
        const val STEP = 512L shl 10
        const val RETRIES = 2
    }
}
