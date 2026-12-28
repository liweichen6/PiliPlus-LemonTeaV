package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.clip.TvClipFixtures.Server
import com.example.piliplus.tv.clip.TvClipRules.Refused
import java.io.IOException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** A clip's reading (`M20.16`), of real files with Media3's own extractor. */
@OptIn(UnstableApi::class)
class TvClipReaderTest {
    private fun video(server: Server, check: () -> Unit = {}) =
        TvClipReader(server, C.TRACK_TYPE_VIDEO, check, retryMs = 0)

    private fun all(reader: TvClipReader) = generateSequence { reader.next() }.toList()

    @Test
    fun `it starts at the last keyframe before the start`() {
        val server = Server("clip_avc.m4s")
        val reader = video(server)
        reader.open(3_000_000, 3_500_000)
        assertEquals(64, reader.format.width)
        assertEquals(36, reader.format.height)
        assertEquals("video/avc", reader.format.sampleMimeType)
        assertEquals(2, reader.format.initializationData.size)
        val first = reader.peek()!!
        assertTrue(first.key)
        // The second piece: its keyframe is shown at 2 s and two frames.
        assertEquals(2_066_666.0, first.us.toDouble(), 1.0)
        // H.264's units after start codes, as the decoder takes them.
        assertArrayEquals(byteArrayOf(0, 0, 0, 1), first.data.copyOf(4))
        // B-frames: in the order of the file, not of showing.
        val times = List(5) { reader.next()!!.us / 1000 }
        assertEquals(listOf(2066L, 2133, 2100, 2266, 2200), times)
    }

    @Test
    fun `only the pieces of the clip are asked for`() {
        val server = Server("clip_avc.m4s")
        val reader = video(server)
        reader.open(2_500_000, 5_000_000)
        val size = TvClipFixtures.bytes("clip_avc.m4s").size
        // The index, then the second and the third piece, by their exact place.
        assertEquals(2, server.asked.size)
        assertEquals(0L, server.asked[0].first)
        assertEquals(870L + 584 + 2084, server.asked[1].first)
        assertEquals(870L + 584 + 2084 + 584 + 1385 + 584 + 1334 - 1, server.asked[1].last)
        assertTrue(server.asked[1].last < size)
    }

    @Test
    fun `past the pieces it reads on for as long as it's asked, to the end`() {
        val server = Server("clip_avc.m4s")
        val reader = video(server)
        reader.open(0, 1_000_000)
        val samples = all(reader)
        assertEquals(240, samples.size)
        assertEquals(4, samples.count { it.key })
        assertNull(reader.next())
        // The first piece, then a little more, which is the rest here.
        assertEquals(3, server.asked.size)
        assertTrue(reader.bytes > 7_000)
    }

    @Test
    fun `a start before a piece's first frame is in the piece before`() {
        // The index with its times 67 ms earlier, so that by it the start is in
        // the second piece, whose first frame is shown after it, at 2.067 s.
        val file = TvClipFixtures.bytes("clip_avc.m4s")
        val times = 32 + 750 + 20
        assertTrue(file.copyOfRange(times, times + 8).any { it.toInt() != 0 })
        file.fill(0, times, times + 8)
        val server = Server(file)
        val reader = video(server)
        reader.open(2_050_000, 3_000_000)
        assertEquals(listOf(0L, 870 + 584 + 2084, 870), server.asked.map { it.first })
        val first = reader.next()!!
        assertTrue(first.key)
        assertEquals(66_666.0, first.us.toDouble(), 1.0)
        // Every packet up to the start and on, none twice.
        val rest = all(reader)
        assertEquals(239, rest.size)
        assertEquals(239, rest.map { it.us }.toSet().size)
    }

    @Test
    fun `the sound starts at the packet before`() {
        val reader = TvClipReader(Server("clip_aac.m4s"), C.TRACK_TYPE_AUDIO)
        reader.open(3_000_000, 4_000_000)
        assertEquals("audio/mp4a-latm", reader.format.sampleMimeType)
        assertEquals(48000, reader.format.sampleRate)
        assertEquals(1, reader.format.channelCount)
        val first = reader.next()!!
        val second = reader.next()!!
        assertTrue(first.us <= 3_000_000)
        assertTrue(second.us > 3_000_000)
        assertEquals(21_333.0, (second.us - first.us).toDouble(), 1.0)
        reader.back(second)
        assertEquals(second.us, reader.peek()!!.us)
    }

    @Test
    fun `a failed read goes on at the byte it had come to`() {
        val whole = all(video(Server("clip_avc.m4s")).apply { open(0, 8_000_000) })
        var left = 8
        val server = Server("clip_avc.m4s") { at -> if (at > 2_000 && left > 0 && left-- % 2 == 0) IOException("cut") else null }
        val reader = video(server).apply { open(0, 8_000_000) }
        val again = all(reader)
        assertEquals(0, left)
        assertEquals(whole.map { it.us }, again.map { it.us })
        for ((a, b) in whole.zip(again)) assertArrayEquals(a.data, b.data)
        // Four cuts, one more than it takes in a row.
        assertEquals(6, server.asked.size)
    }

    @Test
    fun `three failures in a row are the end`() {
        var reads = 0
        val server = Server("clip_avc.m4s") { at -> if (at > 2_000) IOException("cut").also { reads++ } else null }
        assertThrows(IOException::class.java) { all(video(server).apply { open(0, 1_000_000) }) }
        assertEquals(3, reads)
        assertFalse(server.open)
    }

    @Test
    fun `a dead link isn't tried again`() {
        var reads = 0
        val server = Server("clip_avc.m4s") { TvClipReader.LinkGone(null).also { reads++ } }
        assertThrows(TvClipReader.LinkGone::class.java) { video(server).open(0, 1_000_000) }
        assertEquals(1, reads)
    }

    @Test
    fun `it ends where it's told to`() {
        var over = false
        val reader = video(Server("clip_avc.m4s")) { if (over) throw Refused(TvClipRules.CANCELLED) }
        reader.open(0, 8_000_000)
        reader.next()
        over = true
        assertThrows(Refused::class.java) { all(reader) }
        assertFalse(reader.waiting)
    }

    @Test
    fun `a file without an index is refused`() {
        // The first 700 bytes end in the header.
        val short = Server(TvClipFixtures.bytes("clip_avc.m4s").copyOf(700))
        assertThrows(Exception::class.java) { video(short).open(0, 1_000_000) }
        // One track only: there's no sound in the picture's file.
        val e = assertThrows(Refused::class.java) {
            TvClipReader(Server("clip_avc.m4s"), C.TRACK_TYPE_AUDIO).open(0, 1_000_000)
        }
        assertEquals(TvClipRules.FAILED, e.why)
    }
}
