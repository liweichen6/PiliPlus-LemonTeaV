package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.clip.TvClipFixtures.Server
import com.example.piliplus.tv.clip.TvClipJob.Ask
import com.example.piliplus.tv.clip.TvClipJob.Made
import com.example.piliplus.tv.clip.TvClipJob.Shown
import com.example.piliplus.tv.clip.TvClipJob.Video
import com.example.piliplus.tv.clip.TvClipReader.Sample
import com.example.piliplus.tv.clip.TvClipRules.Choice
import com.example.piliplus.tv.clip.TvClipRules.Codec
import com.example.piliplus.tv.clip.TvClipRules.Refused
import com.example.piliplus.tv.clip.TvClipHdr.Light
import java.io.IOException
import java.nio.ByteBuffer
import java.util.PriorityQueue
import java.util.concurrent.CountDownLatch
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * A clip from its order to its file (`M20.16`): real files read by the real
 * reader, and codecs and a muxer that only keep account. The decoder holds
 * some frames back and gives them in the order of showing, and the encoder
 * works some frames behind, as the phone's do.
 */
@OptIn(UnstableApi::class)
class TvClipJobTest {
    private inner class Kit(
        private val picture: Server = Server("clip_avc.m4s"),
        private val listening: Server? = Server("clip_aac.m4s"),
    ) : TvClipJob.Kit<String> {
        val servers = listOfNotNull(picture, listening)
        var room = Long.MAX_VALUE
        var found: Video? = null
        var chosen: Choice? = null
        val open = mutableListOf<String>()
        val closed = mutableListOf<String>()

        /** Called with what's about to happen, to break it. */
        var before: (String) -> Unit = {}

        /** Neither codec gives or takes a thing any more; [idle] is each look at them. */
        var stuck = false
        var idle: () -> Unit = {}

        val drawn = mutableListOf<Long>()
        var fed = 0
        var dropped = 0
        val pictures = mutableListOf<Long>()
        val sounds = mutableListOf<Long>()
        val order = mutableListOf<Long>()
        var kind: String? = null
        var heard: Format? = null
        var file: String? = null

        private var ending = false

        private fun open(what: String) {
            before(what)
            open += what
        }

        override fun video(check: () -> Unit) = TvClipReader(picture, C.TRACK_TYPE_VIDEO, check, 0)

        override fun sound(check: () -> Unit) =
            listening?.let { TvClipReader(it, C.TRACK_TYPE_AUDIO, check, 0) }

        override fun codecs(encoder: Boolean, mime: String, width: Int, height: Int) =
            listOf(Codec("$encoder", true, mapOf(1 to 1, 2 to 1, 8 to 1), true, 4096, 2304))

        override fun free() = room

        override fun encoder(choice: Choice, video: Video): TvClipJob.Encoder<String> {
            open("encoder")
            chosen = choice
            found = video
            return object : TvClipJob.Encoder<String> {
                private var given = 0
                private var held = false

                override fun made(waitUs: Long): Made<String>? {
                    before("made")
                    if (stuck) {
                        idle()
                        return null
                    }
                    check(!held)
                    if (kind == null && drawn.isNotEmpty()) return Made.Kind("h264")
                    if (given < drawn.size && (ending || drawn.size - given > 3)) {
                        held = true
                        return Made.Packet(ByteBuffer.wrap(ByteArray(10)), drawn[given++], given == 1)
                    }
                    return if (ending) Made.End else null
                }

                override fun free() {
                    held = false
                }

                override fun end() {
                    ending = true
                }

                override fun close() {
                    closed += "encoder"
                }
            }
        }

        override fun decoder(choice: Choice, video: Video): TvClipJob.Decoder {
            open("decoder")
            return object : TvClipJob.Decoder {
                private val frames = PriorityQueue<Long>()
                private var ended = false
                private var out = false

                override fun room() = !stuck && !ended && frames.size < 8

                override fun feed(sample: Sample) {
                    before("feed")
                    fed++
                    frames += sample.us
                }

                override fun end() {
                    ended = true
                }

                override fun frame(): Shown? {
                    before("frame")
                    check(!out)
                    if (stuck || frames.size < 5 && !ended) return null
                    val us = frames.poll()
                    out = us != null
                    return Shown(us)
                }

                override fun draw(us: Long?) {
                    check(out)
                    out = false
                    if (us == null) dropped++ else drawn += us
                }

                override fun close() {
                    closed += "decoder"
                }
            }
        }

        override fun file(video: Video): TvClipJob.Muxer<String> {
            open("file")
            file = "half"
            return object : TvClipJob.Muxer<String> {
                override fun start(video: String, sound: Format?) {
                    before("start")
                    kind = video
                    heard = sound
                }

                override fun video(packet: Made.Packet) {
                    before("write")
                    checkNotNull(kind)
                    pictures += packet.us
                    order += packet.us
                }

                override fun sound(data: ByteArray, us: Long) {
                    checkNotNull(kind)
                    sounds += us
                    order += us
                }

                override fun finish(): String {
                    before("finish")
                    file = "whole"
                    return "clip.mp4"
                }

                override fun close() {
                    closed += "file"
                    if (file == "half") file = null
                }
            }
        }

        /** Nothing is left open, and no half of a file. */
        fun assertGone() {
            assertEquals(open.toSet(), closed.toSet())
            assertEquals(open.size, closed.size)
            assertNull(file)
            // The sound's own thread closes what it was opening.
            val until = System.nanoTime() + 2_000_000_000
            while (servers.any { it.open } && System.nanoTime() < until) Thread.sleep(5)
            assertFalse(servers.any { it.open })
        }
    }

    private val progress = mutableListOf<Double>()

    private fun job(kit: Kit, start: Long = 3_000, end: Long = 4_000, codecs: String = "avc1.64000A") =
        TvClipJob(kit, Ask(codecs, 30.0, 0, start, end), progress::add)

    private fun refused(kit: Kit, job: TvClipJob<*> = job(kit)): Refused {
        val e = assertThrows(Refused::class.java) { job.run() }
        kit.assertGone()
        return e
    }

    @Test
    fun `a second out of the middle`() {
        val kit = Kit()
        assertEquals("clip.mp4", job(kit).run())
        // 30 frames from the one at 3.000 s on; before it, those from the keyframe at 2.067 s.
        assertEquals(30, kit.pictures.size)
        assertEquals(kit.drawn, kit.pictures)
        assertEquals(28, kit.dropped - 1)
        assertEquals("h264", kit.kind)
        assertEquals(48000, kit.heard!!.sampleRate)
        assertEquals("whole", kit.file)
        assertEquals(setOf("file", "encoder", "decoder"), kit.closed.toSet())
        assertTrue(kit.servers.none { it.open })
        // Both start at 0; the sound's packet started 8 ms before the frame did.
        assertEquals(0L, kit.pictures.first())
        assertEquals(0L, kit.sounds.first())
        assertEquals(33_333 + 13_333, kit.pictures[1].toInt(), 2)
        assertEquals(33_333, (kit.pictures[2] - kit.pictures[1]).toInt(), 1)
        assertEquals(21_333, kit.sounds[1].toInt(), 1)
        assertEquals(1.0, progress.last(), 0.0)
        assertEquals(progress.sorted(), progress)
    }

    private fun assertEquals(expected: Int, actual: Int, off: Int) =
        assertEquals(expected.toDouble(), actual.toDouble(), off.toDouble())

    @Test
    fun `sound and picture keep their distance to the end`() {
        val kit = Kit()
        val job = job(kit, 1_234, 6_789)
        job.run()
        // The packets of the file, and where the clip has them.
        val sound = TvClipReader(Server("clip_aac.m4s"), C.TRACK_TYPE_AUDIO).apply { open(0, 8_000_000) }
        val packets = generateSequence { sound.next() }.map { it.us }.toList()
        val video = TvClipReader(Server("clip_avc.m4s"), C.TRACK_TYPE_VIDEO).apply { open(0, 8_000_000) }
        val frames = generateSequence { video.next() }.map { it.us }.sorted().toList()
        val first = frames.indexOfFirst { it >= 1_233_000 }
        val heard = packets.indexOfLast { it <= frames[first] }
        val moved = packets[heard]
        assertEquals(frames.drop(first + 1).takeWhile { it < 6_788_000 }.map { it - moved }, kit.pictures.drop(1))
        assertEquals(packets.drop(heard).takeWhile { it < 6_788_000 }.map { it - moved }, kit.sounds)
        // At most a packet is heard early, over the first frame.
        assertTrue(frames[first] - moved in 0..21_334)
        assertEquals((frames[first] - moved) / 1000.0, job.facts["leadMs"])
        // In the file they come side by side, so it isn't all kept in memory.
        assertTrue(kit.order.zipWithNext().all { (a, b) -> b - a > -50_000 })
    }

    @Test
    fun `from the very start, and to the very end`() {
        val start = Kit()
        val job = job(start, 0, 1_000)
        job.run()
        // The first frame is at 0.067 s, and there's none before it.
        assertEquals(66_666L, job.facts["beginsUs"])
        assertEquals(28, start.pictures.size)
        assertEquals(0, start.dropped - 1)
        assertEquals(0L, start.sounds.first())
        val end = Kit()
        job(end, 7_500, 99_000).run()
        // 8.033 s is the last.
        assertEquals(17, end.pictures.size)
        assertEquals(0L, end.sounds.first())
    }

    @Test
    fun `a video without sound`() {
        val kit = Kit(listening = null)
        job(kit).run()
        assertNull(kit.heard)
        assertTrue(kit.sounds.isEmpty())
        assertEquals(30, kit.pictures.size)
        assertEquals(33_333, kit.pictures[1].toInt(), 1)
    }

    @Test
    fun `sound that ends before the clip begins`() {
        val kit = Kit(listening = Server("clip_aac.m4s"))
        // The picture goes on for 60 ms after it.
        job(kit, 8_030, 9_000).run()
        assertEquals(1, kit.pictures.size)
        assertTrue(kit.sounds.size <= 1)
    }

    @Test
    fun `HDR10 has the stream's own light`() {
        val kit = Kit(Server("clip_hdr10.m4s"), null)
        job(kit, 0, 500, "hev1.2.4.L30.90").run()
        assertEquals(Light.PQ, kit.found!!.light)
        assertEquals(25, kit.found!!.staticInfo!!.size)
        assertEquals(TvClipRules.HEVC, kit.chosen!!.mime)
    }

    @Test
    fun `HLG by its note, under 杜比视界's name too`() {
        val kit = Kit(Server("clip_hlg.m4s"), null)
        job(kit, 0, 500, "dvh1.08.01").run()
        assertEquals(Light.HLG, kit.found!!.light)
        assertNull(kit.found!!.staticInfo)
        assertEquals(TvClipRules.HEVC_MAIN_10, kit.chosen!!.profile)
    }

    @Test
    fun `a Profile 8 whose base isn't HDR is refused once it's read`() {
        val file = TvClipFixtures.bytes("clip_hlg.m4s")
        // The note that says HLG: 1 is BT.709's number.
        val note = byteArrayOf(0x4E, 1, 147.toByte(), 1, 18)
        val at = (0..file.size - 5).single { file.copyOfRange(it, it + 5).contentEquals(note) }
        file[at + 4] = 1
        val kit = Kit(Server(file), null)
        assertEquals(TvClipRules.DOLBY_VISION, refused(kit, job(kit, 0, 500, "dvh1.08.01")).why)
        assertTrue(kit.open.isEmpty())
    }

    @Test
    fun `nothing in between is no clip`() {
        val kit = Kit()
        assertEquals(TvClipRules.EMPTY, refused(kit, job(kit, 20_000, 21_000)).why)
    }

    @Test
    fun `each step that fails has its word, and leaves nothing behind`() {
        val steps = mapOf<String, (Kit) -> String>(
            "encoder" to { it.fails("encoder", Refused(TvClipRules.RESOURCE)); TvClipRules.RESOURCE },
            "decoder" to { it.fails("decoder", Refused(TvClipRules.DECODER)); TvClipRules.DECODER },
            "feed" to { it.fails("feed", Refused(TvClipRules.DECODER), 20); TvClipRules.DECODER },
            "frame" to { it.fails("frame", Refused(TvClipRules.DECODER), 30); TvClipRules.DECODER },
            "made" to { it.fails("made", Refused(TvClipRules.ENCODER), 40); TvClipRules.ENCODER },
            "file" to { it.fails("file", IOException("read-only")); TvClipRules.NOT_WRITTEN },
            "start" to { it.fails("start", IllegalStateException()); TvClipRules.NOT_WRITTEN },
            "write" to { it.fails("write", IllegalStateException("full"), 10); TvClipRules.NOT_WRITTEN },
            "finish" to { it.fails("finish", IllegalStateException("full")); TvClipRules.NOT_WRITTEN },
            "memory" to { it.fails("feed", OutOfMemoryError(), 5); TvClipRules.MEMORY },
            "storage" to { it.room = 1000; TvClipRules.STORAGE },
        )
        for ((name, break_) in steps) {
            val kit = Kit()
            val why = break_(kit)
            assertEquals(name, why, refused(kit).why)
        }
    }

    private fun Kit.fails(at: String, with: Throwable, times: Int = 1) {
        var n = 0
        before = { if (it == at && ++n == times) throw with }
    }

    @Test
    fun `a network that fails, for the picture and for the sound`() {
        val cut = { at: Long -> if (at > 3_000) IOException("cut") else null }
        val gone = { at: Long -> if (at > 3_000) TvClipReader.LinkGone(null) else null }
        assertEquals(TvClipRules.NETWORK, refused(Kit(Server("clip_avc.m4s", cut))).why)
        assertEquals(TvClipRules.NETWORK, refused(Kit(listening = Server("clip_aac.m4s", cut))).why)
        assertEquals(TvClipRules.LINK, refused(Kit(Server("clip_avc.m4s", gone))).why)
        assertEquals(TvClipRules.LINK, refused(Kit(listening = Server("clip_aac.m4s", gone))).why)
    }

    @Test
    fun `a failure while the sound is still being opened ends that too`() {
        val held = CountDownLatch(1)
        val server = Server("clip_aac.m4s") {
            held.await()
            null
        }
        val kit = Kit(listening = server)
        kit.fails("encoder", Refused(TvClipRules.ENCODER))
        val e = assertThrows(Refused::class.java) { job(kit).run() }
        assertEquals(TvClipRules.ENCODER, e.why)
        // It doesn't wait for the network, which gives up at its next look.
        assertTrue(server.open)
        held.countDown()
        kit.assertGone()
        assertEquals(1, server.asked.size)
    }

    @Test
    fun `取消 at any step`() {
        for (step in listOf("file", "encoder", "decoder", "feed", "frame", "made", "start", "write", "finish")) {
            val kit = Kit()
            val job = job(kit)
            kit.before = { if (it == step) job.stop(TvClipRules.CANCELLED) }
            if (step == "finish") {
                // Too late: the file is whole, and it's the bridge that drops it.
                assertEquals("clip.mp4", job.run())
                continue
            }
            assertEquals(step, TvClipRules.CANCELLED, refused(kit, job).why)
        }
        val kit = Kit()
        val job = job(kit)
        job.stop(TvClipRules.CANCELLED)
        // The first word stands.
        job.stop(TvClipRules.STUCK)
        assertEquals(TvClipRules.CANCELLED, refused(kit, job).why)
        assertTrue(kit.open.isEmpty())
    }

    @Test
    fun `取消 after the last frame, before the file is finished`() {
        val kit = Kit()
        lateinit var job: TvClipJob<*>
        // All of it is said once, with nothing more to come but the file's end.
        job = TvClipJob(kit, Ask("avc1.64000A", 30.0, 0, 3_000, 4_000)) {
            if (it == 1.0) job.stop(TvClipRules.CANCELLED)
        }
        assertEquals(TvClipRules.CANCELLED, refused(kit, job).why)
        assertEquals(30, kit.pictures.size)
    }

    @Test
    fun `a codec that stops answering is seen, and ended`() {
        val kit = Kit()
        val job = job(kit)
        val watch = TvClipWatch(job::beat, job::waiting)
        // The codecs do nothing more from here on; the seconds are the test's.
        var frames = 0
        kit.before = { if (it == "frame" && ++frames == 40) kit.stuck = true }
        kit.idle = { if (watch.tick() == TvClipWatch.Says.STOP) job.stop(TvClipRules.STUCK) }
        assertEquals(TvClipRules.STUCK, refused(kit, job).why)
    }

    @Test
    fun `pulse and checkCancelled work after normal run completion`() {
        val kit = Kit()
        val job = job(kit)
        assertEquals("clip.mp4", job.run())
        job.checkCancelled()
        val before = job.beat
        job.pulse()
        assertEquals(before + 1, job.beat)
        job.stop(TvClipRules.CANCELLED)
        val error = assertThrows(Refused::class.java) { job.checkCancelled() }
        assertEquals(TvClipRules.CANCELLED, error.why)
    }
}
