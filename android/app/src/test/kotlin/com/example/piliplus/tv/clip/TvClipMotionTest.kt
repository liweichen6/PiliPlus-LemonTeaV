package com.example.piliplus.tv.clip

import java.io.ByteArrayInputStream
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** Google Motion Photo v2 XMP builder and JPEG+MP4 packer (`M20.21`). */
class TvClipMotionTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val xmpHeader = "http://ns.adobe.com/xap/1.0/\u0000".toByteArray(Charsets.US_ASCII)

    private fun bareJpeg(): ByteArray = byteArrayOf(
        0xFF.toByte(), 0xD8.toByte(),
        0xFF.toByte(), 0xDA.toByte(), 0x00, 0x02, 0x11, 0x22,
        0xFF.toByte(), 0xD9.toByte(),
    )

    private fun app0Segment(): ByteArray = byteArrayOf(
        0xFF.toByte(), 0xE0.toByte(), 0x00, 0x10,
        'J'.code.toByte(), 'F'.code.toByte(), 'I'.code.toByte(), 'F'.code.toByte(), 0x00,
        0x01, 0x02, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00,
    )

    private fun app2IccSegment(): ByteArray = byteArrayOf(
        0xFF.toByte(), 0xE2.toByte(), 0x00, 0x06,
        0x49, 0x43, 0x43, 0x00,
    )

    private fun jpegWithSegments(vararg segments: ByteArray): ByteArray {
        val body = byteArrayOf(0xFF.toByte(), 0xDA.toByte(), 0x00, 0x02, 0x33, 0x44, 0xFF.toByte(), 0xD9.toByte())
        val total = 2 + segments.sumOf { it.size } + body.size
        return ByteArray(total).also { out ->
            out[0] = 0xFF.toByte()
            out[1] = 0xD8.toByte()
            var pos = 2
            for (seg in segments) {
                seg.copyInto(out, pos)
                pos += seg.size
            }
            body.copyInto(out, pos)
        }
    }

    private fun readApp1Xmp(bytes: ByteArray, offset: Int): ByteArray {
        assertEquals(0xFF.toByte(), bytes[offset])
        assertEquals(0xE1.toByte(), bytes[offset + 1])
        val length = ((bytes[offset + 2].toInt() and 0xFF) shl 8) or (bytes[offset + 3].toInt() and 0xFF)
        val headerStart = offset + 4
        assertArrayEquals(xmpHeader, bytes.copyOfRange(headerStart, headerStart + xmpHeader.size))
        return bytes.copyOfRange(headerStart + xmpHeader.size, offset + 2 + length)
    }

    private fun parseItemLength(xmpBytes: ByteArray): Long {
        val match = Regex("""Item:Semantic="MotionPhoto"[^>]*Item:Length="(\d+)"""").find(
            String(xmpBytes, Charsets.UTF_8),
        )
        assertTrue("MotionPhoto Item:Length missing in XMP", match != null)
        return match!!.groupValues[1].toLong()
    }

    @Test
    fun `xmp carries Motion Photo v2 attributes and Container Directory`() {
        val xmpBytes = TvClipMotion.xmp(mp4Length = 123_456L, presentationTimestampUs = 500_000L)
        val xml = String(xmpBytes, Charsets.UTF_8)

        assertTrue(xml.contains("""xmlns:GCamera="http://ns.google.com/photos/1.0/camera/""""))
        assertTrue(xml.contains("""xmlns:Container="http://ns.google.com/photos/1.0/container/""""))
        assertTrue(xml.contains("""xmlns:Item="http://ns.google.com/photos/1.0/container/item/""""))
        assertTrue(xml.contains("""GCamera:MotionPhoto="1""""))
        assertTrue(xml.contains("""GCamera:MotionPhotoVersion="1""""))
        assertTrue(xml.contains("""GCamera:MotionPhotoPresentationTimestampUs="500000""""))
        assertTrue(xml.contains("<Container:Directory>"))
        assertTrue(xml.contains("<rdf:Seq>"))
        assertTrue(xml.contains("""Item:Mime="image/jpeg""""))
        assertTrue(xml.contains("""Item:Semantic="Primary""""))
        assertTrue(xml.contains("""Item:Length="0""""))
        assertTrue(xml.contains("""Item:Mime="video/mp4""""))
        assertTrue(xml.contains("""Item:Semantic="MotionPhoto""""))
        assertTrue(xml.contains("""Item:Length="123456""""))
        assertTrue(xml.contains("""Item:Padding="0""""))

        // Confirm it parses as well-formed namespace-aware XML.
        val factory = DocumentBuilderFactory.newInstance().apply { isNamespaceAware = true }
        val doc = factory.newDocumentBuilder().parse(ByteArrayInputStream(xmpBytes))
        assertEquals("xmpmeta", doc.documentElement.localName)
    }

    @Test
    fun `app1Segment rejects payloads exceeding 16-bit length`() {
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.app1Segment(ByteArray(0xFFFF))
        }
    }

    @Test
    fun `insertOffset and pack place APP1 right after SOI for bare JPEG`() {
        val jpeg = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte(), 0xD9.toByte())
        assertEquals(2, TvClipMotion.insertOffset(jpeg))

        val mp4 = folder.newFile("bare.mp4").apply { writeBytes(byteArrayOf(1, 2, 3, 4, 5)) }
        val out = File(folder.root, "bare.jpg")
        TvClipMotion.pack(jpeg, mp4, out)

        val bytes = out.readBytes()
        assertEquals(0xFF.toByte(), bytes[0])
        assertEquals(0xD8.toByte(), bytes[1])
        val xmp = readApp1Xmp(bytes, offset = 2)
        assertEquals(5L, parseItemLength(xmp))
        assertArrayEquals(
            byteArrayOf(0xFF.toByte(), 0xD9.toByte(), 1, 2, 3, 4, 5),
            bytes.copyOfRange(2 + TvClipMotion.app1Segment(xmp).size, bytes.size),
        )
    }

    @Test
    fun `APP0 JFIF stays first and APP2 ICC is preserved after APP1`() {
        val app0 = app0Segment()
        val app2 = app2IccSegment()
        val jpeg = jpegWithSegments(app0, app2)
        assertEquals(2 + app0.size, TvClipMotion.insertOffset(jpeg))

        val mp4Bytes = byteArrayOf(10, 20, 30, 40)
        val mp4 = folder.newFile("jfif.mp4").apply { writeBytes(mp4Bytes) }
        val out = File(folder.root, "jfif.jpg")
        TvClipMotion.pack(jpeg, mp4, out)

        val bytes = out.readBytes()
        // APP0 remains at offset 2.
        assertArrayEquals(app0, bytes.copyOfRange(2, 2 + app0.size))
        // APP1 XMP follows APP0.
        val app1Offset = 2 + app0.size
        val xmp = readApp1Xmp(bytes, offset = app1Offset)
        val app1Size = TvClipMotion.app1Segment(xmp).size
        // APP2 ICC stays intact right after APP1.
        val app2Offset = app1Offset + app1Size
        assertArrayEquals(app2, bytes.copyOfRange(app2Offset, app2Offset + app2.size))
        // Trailing bytes match the MP4 exactly.
        val mp4Length = parseItemLength(xmp)
        assertEquals(mp4Bytes.size.toLong(), mp4Length)
        assertArrayEquals(mp4Bytes, bytes.copyOfRange(bytes.size - mp4Length.toInt(), bytes.size))
    }

    @Test
    fun `multi-chunk pack round-trips trailing MP4 byte-for-byte`() {
        val jpeg = jpegWithSegments(app0Segment())
        val mp4Bytes = ByteArray(150 * 1024 + 37) { i -> ((i * 31) and 0xFF).toByte() }
        val mp4 = folder.newFile("big.mp4").apply { writeBytes(mp4Bytes) }
        val out = File(folder.root, "big.jpg")
        var chunks = 0

        TvClipMotion.pack(jpeg, mp4, out) { chunks++ }

        assertTrue("expected multiple 64 KB chunk callbacks, got $chunks", chunks >= 3)
        val bytes = out.readBytes()
        val xmp = readApp1Xmp(bytes, offset = 2 + app0Segment().size)
        val mp4Length = parseItemLength(xmp)
        assertEquals(mp4Bytes.size.toLong(), mp4Length)
        assertArrayEquals(mp4Bytes, bytes.copyOfRange(bytes.size - mp4Length.toInt(), bytes.size))
    }

    @Test
    fun `invalid JPEGs and empty MP4 are rejected`() {
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.insertOffset(byteArrayOf(0x00, 0xD8.toByte(), 0xFF.toByte(), 0xD9.toByte()))
        }
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.insertOffset(byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0x00, 0x00))
        }
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.insertOffset(byteArrayOf(0xFF.toByte(), 0xD8.toByte()))
        }
        val badApp0 = byteArrayOf(
            0xFF.toByte(), 0xD8.toByte(),
            0xFF.toByte(), 0xE0.toByte(), 0x00, 0x50,
            0xFF.toByte(), 0xD9.toByte(),
        )
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.insertOffset(badApp0)
        }
        val emptyMp4 = folder.newFile("empty.mp4")
        val out = File(folder.root, "empty.jpg")
        assertThrows(IllegalArgumentException::class.java) {
            TvClipMotion.pack(bareJpeg(), emptyMp4, out)
        }
        assertFalse(out.exists())
    }

    @Test
    fun `cancellation inside onChunk deletes partial output file`() {
        val jpeg = bareJpeg()
        val mp4 = folder.newFile("cancel.mp4").apply { writeBytes(ByteArray(140 * 1024) { 7 }) }
        val out = File(folder.root, "cancel.jpg")
        var calls = 0

        val error = assertThrows(TvClipRules.Refused::class.java) {
            TvClipMotion.pack(jpeg, mp4, out) {
                if (++calls == 2) throw TvClipRules.Refused(TvClipRules.CANCELLED)
            }
        }
        assertEquals(TvClipRules.CANCELLED, error.why)
        assertFalse(out.exists())
    }
}
