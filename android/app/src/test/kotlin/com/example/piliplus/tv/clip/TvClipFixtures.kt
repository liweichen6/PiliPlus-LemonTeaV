package com.example.piliplus.tv.clip

import androidx.annotation.OptIn
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.common.util.UnstableApi
import java.io.File
import java.io.IOException

/**
 * Four tiny videos as Bilibili has them, fragmented MP4 with an index, made by
 * ffmpeg (`testsrc2` and `sine`): `clip_avc.m4s`, 8 s of H.264 at 30 fps with
 * B-frames, a keyframe and a piece each 2 s; `clip_aac.m4s`, its sound at
 * 48 kHz; and 1 s of HEVC in 10 bits, `clip_hdr10.m4s` with its screen and its
 * light in notes, `clip_hlg.m4s` with HLG only in a note, as 杜比视界's 8.4.
 */
@OptIn(UnstableApi::class)
object TvClipFixtures {
    init {
        // Else Media3 asks `Build.FINGERPRINT` for it, which is null here.
        ParsableByteArray.setShouldEnforceLimitOnLegacyMethods(true)
    }

    fun bytes(name: String): ByteArray {
        var dir: File? = File(System.getProperty("user.dir")!!).absoluteFile
        while (dir != null) {
            val file = File(dir, "test/fixtures/$name")
            if (file.isFile) return file.readBytes()
            dir = dir.parentFile
        }
        error("test/fixtures/$name not found")
    }

    /** A file as a server gives it. [fail] is asked before each read, with the byte it's at. */
    class Server(private val data: ByteArray, private val fail: (Long) -> IOException? = { null }) :
        TvClipReader.Source {
        constructor(name: String, fail: (Long) -> IOException? = { null }) : this(bytes(name), fail)

        /** What was asked for: where from, and how much. */
        val asked = mutableListOf<LongRange>()
        var open = false
        var closed = 0
        private var at = 0
        private var end = 0

        override fun open(from: Long, length: Long) {
            check(!open)
            asked += from until from + length
            at = from.toInt()
            end = minOf(data.size.toLong(), from + length).toInt()
            open = true
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            check(open)
            fail(at.toLong())?.let { throw it }
            if (at >= end) return -1
            // In small parts, as a network gives them.
            val n = minOf(length, end - at, 700)
            data.copyInto(buffer, offset, at, at + n)
            at += n
            return n
        }

        override fun close() {
            open = false
            closed++
        }
    }
}
