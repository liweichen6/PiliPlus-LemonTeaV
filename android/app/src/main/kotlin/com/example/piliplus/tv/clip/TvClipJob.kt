package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.Format
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.clip.TvClipReader.Sample
import com.example.piliplus.tv.clip.TvClipRules.Choice
import com.example.piliplus.tv.clip.TvClipRules.Codec
import com.example.piliplus.tv.clip.TvClipRules.Refused
import com.example.piliplus.tv.clip.TvClipTimes.Frame
import com.example.piliplus.tv.exo.TvExoRules
import com.example.piliplus.tv.clip.TvClipHdr.Light
import java.io.IOException
import java.nio.ByteBuffer
import java.util.Collections
import java.util.concurrent.ExecutionException
import java.util.concurrent.FutureTask
import kotlin.concurrent.thread

/**
 * Makes one clip (`M20.16`), in [run], on a thread of its own: the decoder
 * draws the frames that are wanted straight into the encoder's surface, each
 * with its time in the clip, and the file takes what the encoder gives, with
 * the sound's packets as they are. No picture passes through the app.
 *
 * Every step is asked without waiting, so that a codec that stops answering
 * holds nothing but itself: the loop looks at [stop] each time around, and
 * [beat] stands still, which [TvClipWatch] sees.
 *
 * It holds the order of things; [Kit] is Android's side, which the JVM tests
 * stand in for. [F] is a stream's format as the encoder gives it to the file.
 */
@OptIn(UnstableApi::class)
class TvClipJob<F : Any>(
    private val kit: Kit<F>,
    private val ask: Ask,
    private val progress: (Double) -> Unit,
) {
    /** The clip that's asked for. [codecs] and [bitRate] are the play link's words for the video. */
    data class Ask(
        val codecs: String?,
        val fps: Double,
        val bitRate: Int,
        val startMs: Long,
        val endMs: Long,
    )

    interface Kit<F : Any> {
        fun video(check: () -> Unit): TvClipReader

        /** Null for a video without sound. */
        fun sound(check: () -> Unit): TvClipReader?

        /** What the device declares for [mime] at a size. */
        fun codecs(encoder: Boolean, mime: String, width: Int, height: Int): List<Codec>

        /** The bytes that are free where the file goes. */
        fun free(): Long

        /** The first of the two, since its surface is what the decoder draws on. */
        fun encoder(choice: Choice, video: Video): Encoder<F>

        fun decoder(choice: Choice, video: Video): Decoder

        fun file(video: Video): Muxer<F>
    }

    /** The video as it was found: [staticInfo] is Android's `hdr-static-info`. */
    class Video(val format: Format, val fps: Double, val light: Light, val staticInfo: ByteArray?)

    interface Decoder {
        /** Whether it takes a packet now. */
        fun room(): Boolean

        fun feed(sample: Sample)

        /** Says that no more packets come. */
        fun end()

        /** The next frame in the order of showing, or null for none yet. */
        fun frame(): Shown?

        /** Draws the frame that [frame] gave, at the time [us], or with null drops it. */
        fun draw(us: Long?)

        fun close()
    }

    /** A decoded frame at [us], or with null the end. */
    class Shown(val us: Long?)

    interface Encoder<F : Any> {
        /** The next thing it has made, waiting for [waitUs] at the most, or null. */
        fun made(waitUs: Long): Made<F>?

        /** The bytes that [made] gave are written. */
        fun free()

        /** Says that no more frames come. */
        fun end()

        fun close()
    }

    sealed interface Made<out F : Any> {
        class Kind<F : Any>(val format: F) : Made<F>
        class Packet(val data: ByteBuffer, val us: Long, val key: Boolean) : Made<Nothing>
        data object End : Made<Nothing>
    }

    interface Muxer<F : Any> {
        fun start(video: F, sound: Format?)
        fun video(packet: Made.Packet)
        fun sound(data: ByteArray, us: Long)

        /** Ends the file and names it. */
        fun finish(): String

        /** Lets go of it, and unless it's finished, deletes it. */
        fun close()
    }

    private val times = TvClipTimes(ask.startMs, ask.endMs)

    @Volatile
    private var over: String? = null

    /** Goes up with each thing that a codec does. */
    @Volatile
    var beat = 0
        private set

    /** Whether it's the network that's waited for. */
    val waiting get() = video?.waiting == true || sound?.waiting == true

    @Volatile
    private var video: TvClipReader? = null

    @Volatile
    private var sound: TvClipReader? = null

    /** The actual stream transfer, including HLG signalled in an HEVC SEI. */
    lateinit var light: Light
        private set

    /** What's known of the clip, for the log. */
    val facts: MutableMap<String, Any?> = Collections.synchronizedMap(LinkedHashMap())

    // The frames drawn, those dropped before the start, and what the file has.
    private var drawn = 0
    private var dropped = 0
    private var written = 0
    private var size = 0L
    private var packets = 0

    /** Ends it, from any thread, the next time it looks. The first [why] counts. */
    fun stop(why: String) {
        if (over == null) over = why
    }

    /** Bumps the watchdog counter from post-[run] work such as Motion Photo packing. */
    fun pulse() {
        beat++
    }

    /** Throws [Refused] once [stop] has been called. */
    fun checkCancelled() = check()

    private fun check() {
        over?.let { throw Refused(it) }
    }

    /** Makes the clip and gives its file. Throws [Refused] with nothing left behind. */
    fun run(): String {
        val began = System.nanoTime()
        var decoder: Decoder? = null
        var encoder: Encoder<F>? = null
        var file: Muxer<F>? = null
        var opening: FutureTask<Format>? = null
        var finished = false
        try {
            val reader = kit.video(::check).also { video = it }
            val listening = kit.sound(::check).also { sound = it }
            opening = listening?.let { s ->
                FutureTask { s.open(times.fromUs, times.toUs).let { s.format } }
                    .also { thread(name = "TvClipSound") { it.run() } }
            }
            val found = read { found(reader) }
            light = found.light
            facts["openMs"] = since(began)
            facts["beginsUs"] = reader.beginsUs
            val choice = TvClipRules.choose(
                TvClipRules.Stream(ask.codecs, found.format.width, found.format.height, found.fps, ask.bitRate, found.light),
                { kit.codecs(false, it, found.format.width, found.format.height) },
                { kit.codecs(true, it, found.format.width, found.format.height) },
            )
            facts += mapOf(
                "size" to "${found.format.width}x${found.format.height}",
                "light" to found.light.name,
                "fps" to found.fps,
                "decoder" to choice.decoder.name,
                "encoder" to choice.encoder.name,
                "mime" to choice.mime,
                "bitRate" to choice.bitRate,
            )
            if (!TvClipRules.fits(kit.free(), choice.bitRate, ask.endMs - ask.startMs)) throw Refused(TvClipRules.STORAGE)
            check()
            file = write { kit.file(found) }
            encoder = kit.encoder(choice, found)
            beat++
            decoder = kit.decoder(choice, found)
            beat++
            facts["codecsMs"] = since(began)
            val heard = opening?.let { read { opened(it) } }
            make(reader, listening, heard, decoder, encoder, file)
            check()
            return write { file.finish() }.also { finished = true }
        } catch (_: OutOfMemoryError) {
            throw Refused(TvClipRules.MEMORY)
        } finally {
            // Leave `over` clear after a normal return so post-run packing can still cancel or stall.
            if (!finished) stop(TvClipRules.FAILED)
            facts += mapOf(
                "ms" to since(began),
                "readBytes" to (video?.bytes ?: 0) + (sound?.bytes ?: 0),
                "readMs" to video?.ms,
                "drawn" to drawn,
                "before" to dropped,
                "frames" to written,
                "videoBytes" to size,
                "packets" to packets,
                "leadMs" to times.leadUs / 1000.0,
            )
            quietly { decoder?.close() }
            quietly { encoder?.close() }
            quietly { file?.close() }
            quietly { video?.close() }
            val s = sound
            when {
                s == null -> Unit
                opening?.isDone != false -> quietly { s.close() }
                // It ends at its next look, and then lets go of the network.
                else -> thread(name = "TvClipSoundEnd") {
                    quietly { opening.get() }
                    quietly { s.close() }
                }
            }
        }
    }

    /** Opens the video, and says what its first packet tells of its light. */
    private fun found(reader: TvClipReader): Video {
        reader.open(times.fromUs, times.toUs)
        val format = reader.format
        val colors = format.colorInfo
        val hevc = TvClipRules.Stream(ask.codecs, 0, 0, 0.0, 0, Light.SDR).mime == TvClipRules.HEVC
        val notes = if (hevc) {
            TvClipHdr(*format.initializationData.toTypedArray(), reader.peek()?.data ?: ByteArray(0))
        } else {
            TvClipHdr()
        }
        val light = notes.light(colors?.colorTransfer)
        // 杜比视界's Profile 8 whose base layer is neither HLG nor HDR10.
        if (light == Light.SDR && TvExoRules.dolbyVisionProfile(ask.codecs) != null) {
            throw Refused(TvClipRules.DOLBY_VISION)
        }
        return Video(
            format,
            if (ask.fps > 0) ask.fps else TvClipRules.UNKNOWN_FPS,
            light,
            if (light == Light.PQ) colors?.hdrStaticInfo ?: notes.staticInfo else null,
        )
    }

    private fun make(
        reader: TvClipReader,
        listening: TvClipReader?,
        heard: Format?,
        decoder: Decoder,
        encoder: Encoder<F>,
        file: Muxer<F>,
    ) {
        var fed = false
        var ended = false
        var moved = true
        val began = System.nanoTime()
        var firstDrawn = 0L

        /** Writes the sound up to the time [at] in the clip, or all of it. */
        fun sounds(at: Long?) {
            while (listening != null) {
                val s = read { listening.peek() } ?: return
                if (!times.sounds(s.us) || at != null && times.sound(s.us) > at) return
                write { file.sound(s.data, times.sound(s.us)) }
                read { listening.next() }
                packets++
            }
        }

        while (true) {
            check()
            val made = encoder.made(if (moved) 0 else WAIT_US)
            moved = made != null
            when (made) {
                null -> Unit
                is Made.Kind -> write { file.start(made.format, heard) }
                is Made.Packet -> {
                    sounds(made.us)
                    val bytes = made.data.remaining()
                    write { file.video(made) }
                    encoder.free()
                    written++
                    size += bytes
                    progress(times.done(made.us))
                }
                Made.End -> {
                    sounds(null)
                    facts["clipMs"] = since(firstDrawn)
                    if (written == 0) throw Refused(TvClipRules.EMPTY)
                    progress(1.0)
                    return
                }
            }
            val shown = if (ended) null else decoder.frame()
            if (shown != null) {
                moved = true
                val us = shown.us
                when (if (us == null) Frame.PAST else times.frame(us)) {
                    Frame.BEFORE -> {
                        decoder.draw(null)
                        dropped++
                    }
                    Frame.IN -> {
                        if (drawn++ == 0) {
                            firstDrawn = System.nanoTime()
                            facts["beforeMs"] = (firstDrawn - began) / 1_000_000
                            times.begin(us!!, listening?.let { read { soundAt(it, us) } })
                        }
                        decoder.draw(times.picture(us!!))
                    }
                    // Frames come out in the order of showing, so the rest is past it too.
                    Frame.PAST -> {
                        if (us != null) decoder.draw(null)
                        if (drawn == 0) throw Refused(TvClipRules.EMPTY)
                        encoder.end()
                        ended = true
                    }
                }
            }
            if (!fed && !ended && decoder.room()) {
                moved = true
                val next = read { reader.next() }
                if (next == null) decoder.end() else decoder.feed(next)
                fed = next == null
            }
            if (moved) beat++
        }
    }

    /** Goes to the packet that sounds as the first frame, at [us], comes, and gives its time. */
    private fun soundAt(reader: TvClipReader, us: Long): Long? {
        var packet = reader.peek()
        while (packet != null && packet.us <= us) {
            reader.next()
            val after = reader.peek()
            if (TvClipTimes.sounding(packet.us, after?.us, us)) {
                reader.back(packet)
                return packet.us
            }
            packet = after
        }
        return null
    }

    private fun opened(opening: FutureTask<Format>): Format = try {
        opening.get()
    } catch (e: ExecutionException) {
        throw e.cause ?: e
    }

    private fun since(ns: Long) = (System.nanoTime() - ns) / 1_000_000

    private inline fun <T> read(work: () -> T): T = try {
        work()
    } catch (e: TvClipReader.LinkGone) {
        throw Refused(TvClipRules.LINK, mapOf("detail" to e.cause?.toString()))
    } catch (e: IOException) {
        throw Refused(TvClipRules.NETWORK, mapOf("detail" to e.toString()))
    }

    private inline fun <T> write(work: () -> T): T = try {
        work()
    } catch (e: IOException) {
        throw Refused(TvClipRules.NOT_WRITTEN, mapOf("detail" to e.toString()))
    } catch (e: IllegalStateException) {
        // What `MediaMuxer` throws when the disk is full, too.
        throw Refused(TvClipRules.NOT_WRITTEN, mapOf("detail" to e.toString()))
    } catch (e: IllegalArgumentException) {
        throw Refused(TvClipRules.NOT_WRITTEN, mapOf("detail" to e.toString()))
    }

    private inline fun quietly(work: () -> Unit) {
        try {
            work()
        } catch (_: Throwable) {
            // It's going away, and its file with it.
        }
    }

    private companion object {
        const val WAIT_US = 5_000L
    }
}
