package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import com.example.piliplus.tv.clip.TvClipHdr.Light
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test

/** The light of an HEVC stream, from its notes (`M20.16`). */
@OptIn(UnstableApi::class)
class TvClipHdrTest {
    private fun numbers(d: ByteArray): List<Int> {
        val b = ByteBuffer.wrap(d).order(ByteOrder.LITTLE_ENDIAN)
        assertEquals(25, d.size)
        assertEquals(0, b.get().toInt())
        return List(12) { b.getShort().toInt() and 0xFFFF }
    }

    /** x265's screen and light, in the order that Android wants: red, green, blue, white. */
    private val screen = listOf(34000, 16000, 13250, 34500, 7500, 3000, 15635, 16450, 1000, 50, 1000, 400)

    private fun first(name: String): Pair<TvClipReader, ByteArray> {
        val reader = TvClipReader(TvClipFixtures.Server(name), C.TRACK_TYPE_VIDEO)
        reader.open(0, 1_000_000)
        return reader to reader.peek()!!.data
    }

    @Test
    fun `the cover needs actual Main 10 and rejects a contradictory transfer`() {
        val (reader, _) = first("clip_hdr10.m4s")
        val headers = reader.format.initializationData.first()
        TvClipCover.checkSps(headers, Light.PQ)
        assertThrows(IllegalArgumentException::class.java) {
            TvClipCover.checkSps(headers, Light.HLG)
        }
        val (sdr, _) = first("clip_avc.m4s")
        assertThrows(IllegalStateException::class.java) {
            TvClipCover.checkSps(sdr.format.initializationData.first(), Light.PQ)
        }
    }

    @Test
    fun `HDR10's screen and light are read from a real stream`() {
        val (reader, packet) = first("clip_hdr10.m4s")
        assertEquals("video/hevc", reader.format.sampleMimeType)
        assertEquals(screen, numbers(TvClipHdr(packet).staticInfo!!))
        // The header says PQ itself.
        assertEquals(C.COLOR_TRANSFER_ST2084, reader.format.colorInfo!!.colorTransfer)
        assertEquals(Light.PQ, TvClipHdr(packet).light(C.COLOR_TRANSFER_ST2084))
        // Of the notes that come before the pictures, too.
        val headers = reader.format.initializationData.toTypedArray()
        assertEquals(Light.PQ, TvClipHdr(*headers, packet).light(reader.format.colorInfo?.colorTransfer))
    }

    @Test
    fun `HLG that only a note names, as in 杜比视界's Profile 8_4`() {
        val (reader, packet) = first("clip_hlg.m4s")
        assertEquals(Light.HLG, TvClipHdr(packet).light(reader.format.colorInfo?.colorTransfer))
        assertNull(TvClipHdr(packet).staticInfo)
    }

    @Test
    fun `PQ that only a note names`() {
        val note = byteArrayOf(0, 0, 1, 78, 1, 147.toByte(), 1, 16, 0x80.toByte())
        assertEquals(Light.PQ, TvClipHdr(note).light(C.COLOR_TRANSFER_SDR))
    }

    @Test
    fun `without notes the header decides`() {
        assertEquals(Light.HLG, TvClipHdr().light(C.COLOR_TRANSFER_HLG))
        assertEquals(Light.PQ, TvClipHdr().light(C.COLOR_TRANSFER_ST2084))
        assertEquals(Light.SDR, TvClipHdr().light(C.COLOR_TRANSFER_SDR))
        assertEquals(Light.SDR, TvClipHdr().light(null))
        // Cut off, or nothing at all.
        assertNull(TvClipHdr(byteArrayOf(0, 0, 1), byteArrayOf(0, 0, 1, 78, 1, -112, 40)).staticInfo)
    }

    @Test
    fun `a note with a 3 that's only there for safety`() {
        // Content light 0 and 1, `00 00 00 01`, which would be a new unit.
        val note = byteArrayOf(0, 0, 0, 1, 78, 1, 144.toByte(), 4, 0, 0, 3, 0, 1, 0x80.toByte())
        val n = numbers(TvClipHdr(note).staticInfo!!)
        assertEquals(listOf(0, 1), n.takeLast(2))
        assertEquals(0, n[0])
    }
}
