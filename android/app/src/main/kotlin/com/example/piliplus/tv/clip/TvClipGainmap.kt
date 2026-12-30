package com.example.piliplus.tv.clip

import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Android's JPEG encoder writes the base JPEG followed by the gain-map JPEG.
 * NS-6 needs one primary XMP directory for both the gain map and the movie.
 * Keep both JPEG scans and the gain map's own XMP/ISO parameters verbatim.
 */
internal object TvClipGainmap {
    private const val APP1 = 0xe1
    private const val APP2 = 0xe2
    private const val START_OF_SCAN = 0xda
    private const val MP_ENTRY = 0xb002
    private val mpf = "MPF\u0000".toByteArray()

    fun write(jpeg: ByteArray, out: OutputStream, directory: (Int) -> ByteArray) {
        TvClipMotion.insertOffset(jpeg) // SOI and final EOI
        val bytes = ByteBuffer.wrap(jpeg)
        var marker = 2
        var xmpStart = -1
        var xmpEnd = -1
        var tiffStart = -1
        var tiffEnd = -1
        while (true) {
            require(bytes.get(marker).toInt() == -1)
            val type = bytes.get(marker + 1).toInt() and 255
            if (type == START_OF_SCAN) break
            val length = bytes.getShort(marker + 2).toInt() and 65535
            val end = marker + 2 + length
            require(length >= 2 && end <= jpeg.size)
            val payload = marker + 4
            if (type == APP1 && jpeg.matches(payload, TvClipMotion.XMP_HEADER)) {
                require(xmpStart < 0)
                xmpStart = marker
                xmpEnd = end
            }
            if (type == APP2 && jpeg.matches(payload, mpf)) {
                require(tiffStart < 0)
                tiffStart = payload + mpf.size
                tiffEnd = end
            }
            marker = end
        }
        require(tiffStart > 0) { "missing MPF gain map index" }

        // The TIFF header is the origin for the directory and image offsets.
        val tiff = ByteBuffer.wrap(jpeg.copyOfRange(tiffStart, tiffEnd))
        when (tiff.getShort(0).toInt()) {
            0x4949 -> tiff.order(ByteOrder.LITTLE_ENDIAN)
            0x4d4d -> tiff.order(ByteOrder.BIG_ENDIAN)
            else -> error("bad MPF byte order")
        }
        require(tiff.getShort(2).toInt() == 42)
        val ifd = tiff.getInt(4)
        val entries = tiff.getShort(ifd).toInt() and 65535
        val tag = (0 until entries).map { ifd + 2 + 12 * it }
            .single { tiff.getShort(it).toInt() and 65535 == MP_ENTRY }
        require(tiff.getInt(tag + 4) == 32) // two 16-byte MP entries
        val images = tiff.getInt(tag + 8)
        val primarySize = tiff.getInt(images + 4)
        val gainSize = tiff.getInt(images + 20)
        val relative = tiff.getInt(images + 24)
        require(primarySize > marker && gainSize > 0 && primarySize == jpeg.size - gainSize)
        require(tiffStart + relative == primarySize && jpeg.matches(primarySize, byteArrayOf(-1, -40)))

        // Android 14 writes only the HDR version and the two image items in
        // primary XMP. ISO-only encoders can leave that entire segment out.
        if (xmpStart < 0) {
            xmpStart = marker
            xmpEnd = marker
        }
        val segment = directory(gainSize)
        val delta = segment.size - (xmpEnd - xmpStart)
        // Moving the TIFF origin and the gain map equally keeps their
        // difference. If MPF precedes XMP, only the gain map moves.
        tiff.putInt(images + 4, primarySize + delta)
        if (tiffStart < xmpStart) {
            tiff.putInt(images + 24, relative + delta)
            out.write(jpeg, 0, tiffStart)
            out.write(tiff.array())
            out.write(jpeg, tiffEnd, xmpStart - tiffEnd)
            out.write(segment)
            out.write(jpeg, xmpEnd, jpeg.size - xmpEnd)
        } else {
            out.write(jpeg, 0, xmpStart)
            out.write(segment)
            out.write(jpeg, xmpEnd, tiffStart - xmpEnd)
            out.write(tiff.array())
            out.write(jpeg, tiffEnd, jpeg.size - tiffEnd)
        }
    }

    private fun ByteArray.matches(offset: Int, prefix: ByteArray): Boolean =
        offset >= 0 && offset <= size - prefix.size &&
            prefix.indices.all { this[offset + it] == prefix[it] }
}
