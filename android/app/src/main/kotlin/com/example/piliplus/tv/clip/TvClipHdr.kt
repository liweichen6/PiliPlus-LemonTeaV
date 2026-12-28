package com.example.piliplus.tv.clip

import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * What an HEVC stream's own notes (SEI) say of its light (`M20.16`): the
 * screen it was made on and its brightest light, which Media3 only reads from
 * the file's boxes, and HLG where the picture's header names an SDR curve, as
 * 杜比视界's Profile 8.4 does for players that know no HDR.
 */
class TvClipHdr(vararg data: ByteArray) {
    /** The transfer curve of a clip's light (`M20.16`). */
    enum class Light { SDR, PQ, HLG }

    private var screen: ByteArray? = null
    private var content: ByteArray? = null
    private var curve: Int? = null

    init {
        for (d in data) nals(d)
    }

    /** The stream's light, by its notes, else by its header's [transfer], Android's number. */
    fun light(transfer: Int?): Light = when (curve) {
        16 -> Light.PQ
        18 -> Light.HLG
        else -> when (transfer) {
            6 -> Light.PQ
            7 -> Light.HLG
            else -> Light.SDR
        }
    }

    /**
     * `MediaFormat.KEY_HDR_STATIC_INFO`: a zero, then in 16 bits each, the
     * low byte first, the red, green, blue and white points, the screen's
     * most (nits) and least light (1/10,000 nits), and the content's
     * brightest point and frame. Null when the stream names neither.
     */
    val staticInfo: ByteArray?
        get() {
            if (screen == null && content == null) return null
            val out = ByteBuffer.allocate(25).order(ByteOrder.LITTLE_ENDIAN).put(0)
            fun put(v: Long) = out.putShort(v.coerceIn(0, 0xFFFF).toInt().toShort())
            val s = ByteBuffer.wrap(screen ?: ByteArray(24))
            fun u16(at: Int) = s.getShort(at).toLong() and 0xFFFF
            fun u32(at: Int) = s.getInt(at).toLong() and 0xFFFFFFFF
            // The note has green, blue, red.
            for (point in intArrayOf(8, 0, 4, 12)) {
                put(u16(point))
                put(u16(point + 2))
            }
            put(u32(16) / 10_000)
            put(u32(20))
            val c = ByteBuffer.wrap(content ?: ByteArray(4))
            put(c.getShort(0).toLong() and 0xFFFF)
            put(c.getShort(2).toLong() and 0xFFFF)
            return out.array()
        }

    /** The units of [d], each after `00 00 01`, up to the first of a picture. */
    private fun nals(d: ByteArray) {
        var at = next(d, 0)
        while (at + 2 < d.size) {
            val end = next(d, at)
            val type = d[at].toInt() shr 1 and 0x3F
            if (type < FIRST_HEADER) return
            if (type == SEI) notes(plain(d, at + 2, if (end >= d.size) d.size else end - 3))
            at = end
        }
    }

    /** The byte after the next `00 00 01` from [from] on, or the end. */
    private fun next(d: ByteArray, from: Int): Int {
        var i = from
        while (i + 2 < d.size) {
            if (d[i].toInt() == 0 && d[i + 1].toInt() == 0 && d[i + 2].toInt() == 1) return i + 3
            i++
        }
        return d.size
    }

    /** Without the 3 that's put after two zeros so that no `00 00 01` comes up by chance. */
    private fun plain(d: ByteArray, from: Int, to: Int): ByteArray {
        val out = ByteArray(maxOf(0, to - from))
        var n = 0
        var zeros = 0
        for (i in from until to) {
            val b = d[i]
            if (zeros >= 2 && b.toInt() == 3) {
                zeros = 0
                continue
            }
            zeros = if (b.toInt() == 0) zeros + 1 else 0
            out[n++] = b
        }
        return out.copyOf(n)
    }

    private fun notes(d: ByteArray) {
        var at = 0
        fun number(): Int {
            var n = 0
            while (at < d.size) {
                val b = d[at++].toInt() and 0xFF
                n += b
                if (b != 0xFF) break
            }
            return n
        }
        while (at + 2 < d.size) {
            val type = number()
            val size = number()
            if (at + size > d.size) return
            val body = d.copyOfRange(at, at + size)
            when {
                type == 137 && size >= 24 -> screen = body
                type == 144 && size >= 4 -> content = body
                type == 147 && size >= 1 -> curve = body[0].toInt() and 0xFF
            }
            at += size
        }
    }

    private companion object {
        /** Units under this hold the picture; its headers and notes come before. */
        const val FIRST_HEADER = 32
        const val SEI = 39
    }
}
