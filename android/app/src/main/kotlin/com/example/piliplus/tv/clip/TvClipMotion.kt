package com.example.piliplus.tv.clip

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import com.example.piliplus.tv.clip.TvClipHdr.Light
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException

/**
 * Packs a cover JPEG and an MP4 clip into a Google Motion Photo v2 file
 * (`M20.21`), using an APP1 XMP segment with `GCamera:MotionPhoto="1"` and a
 * `Container:Directory` pointing at the trailing MP4 payload.
 *
 * [xmp], [app1Segment], [insertOffset] and [pack] are pure Kotlin so JVM unit
 * tests exercise them directly; [fromMp4] extracts the opening cover frame on
 * Android with [MediaMetadataRetriever] for SDR or [TvClipCover] for HDR.
 */
object TvClipMotion {
    internal val XMP_HEADER = "http://ns.adobe.com/xap/1.0/\u0000".toByteArray(Charsets.US_ASCII)
    private const val MAX_APP1_LENGTH = 0xFFFF
    private const val CHUNK_BYTES = 64 * 1024
    private const val JPEG_QUALITY = 97

    data class Stats(
        val jpegBytes: Int,
        val mp4Bytes: Long,
        val outBytes: Long,
        val ms: Long,
    )

    /** Builds UTF-8 Motion Photo v2 XMP describing a trailing MP4 of [mp4Length] bytes. */
    fun xmp(mp4Length: Long, presentationTimestampUs: Long = 0L, gainBytes: Int = 0): ByteArray {
        require(mp4Length > 0L) { "mp4Length must be positive: $mp4Length" }
        val version = if (gainBytes == 0) "" else
            """xmlns:hdrgm="http://ns.adobe.com/hdr-gain-map/1.0/" hdrgm:Version="1.0" """
        val gain = if (gainBytes == 0) "" else """
            <rdf:li rdf:parseType="Resource">
              <Container:Item Item:Mime="image/jpeg" Item:Semantic="GainMap" Item:Length="$gainBytes"/>
            </rdf:li>
        """.trim()
        return """
            <x:xmpmeta xmlns:x="adobe:ns:meta/" x:xmptk="Adobe XMP Core 5.1.0-jc003">
              <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
                <rdf:Description rdf:about=""
                  xmlns:GCamera="http://ns.google.com/photos/1.0/camera/"
                  xmlns:Container="http://ns.google.com/photos/1.0/container/"
                  xmlns:Item="http://ns.google.com/photos/1.0/container/item/"
                  ${version}GCamera:MotionPhoto="1"
                  GCamera:MotionPhotoVersion="1"
                  GCamera:MotionPhotoPresentationTimestampUs="$presentationTimestampUs">
                  <Container:Directory>
                    <rdf:Seq>
                      <rdf:li rdf:parseType="Resource">
                        <Container:Item
                          Item:Mime="image/jpeg"
                          Item:Semantic="Primary"
                          Item:Length="0"
                          Item:Padding="0"/>
                      </rdf:li>
                      $gain
                      <rdf:li rdf:parseType="Resource">
                        <Container:Item
                          Item:Mime="video/mp4"
                          Item:Semantic="MotionPhoto"
                          Item:Length="$mp4Length"
                          Item:Padding="0"/>
                      </rdf:li>
                    </rdf:Seq>
                  </Container:Directory>
                </rdf:Description>
              </rdf:RDF>
            </x:xmpmeta>
        """.trimIndent().toByteArray(Charsets.UTF_8)
    }

    /** Wraps [xmpBytes] in a JPEG APP1 (`FF E1`) XMP segment. */
    fun app1Segment(xmpBytes: ByteArray): ByteArray {
        val length = 2 + XMP_HEADER.size + xmpBytes.size
        require(length in 2..MAX_APP1_LENGTH) { "APP1 XMP segment length out of range: $length" }
        return ByteArray(2 + length).also { out ->
            out[0] = 0xFF.toByte()
            out[1] = 0xE1.toByte()
            out[2] = (length ushr 8).toByte()
            out[3] = (length and 0xFF).toByte()
            XMP_HEADER.copyInto(out, destinationOffset = 4)
            xmpBytes.copyInto(out, destinationOffset = 4 + XMP_HEADER.size)
        }
    }

    /**
     * Returns where to insert an APP1 XMP segment in [jpeg]: right after APP0
     * when JFIF comes first, otherwise right after SOI (`FF D8`).
     */
    fun insertOffset(jpeg: ByteArray): Int {
        if (jpeg.size < 4) throw IllegalArgumentException("JPEG too short: ${jpeg.size}")
        if (jpeg[0] != 0xFF.toByte() || jpeg[1] != 0xD8.toByte()) {
            throw IllegalArgumentException("JPEG missing SOI marker")
        }
        if (jpeg[jpeg.size - 2] != 0xFF.toByte() || jpeg[jpeg.size - 1] != 0xD9.toByte()) {
            throw IllegalArgumentException("JPEG missing EOI marker")
        }
        if (jpeg[2] == 0xFF.toByte() && jpeg[3] == 0xE0.toByte()) {
            if (jpeg.size < 6) throw IllegalArgumentException("JPEG APP0 truncated")
            val app0Length = ((jpeg[4].toInt() and 0xFF) shl 8) or (jpeg[5].toInt() and 0xFF)
            val end = 4 + app0Length
            if (app0Length < 2 || end > jpeg.size - 2) {
                throw IllegalArgumentException("JPEG APP0 length invalid: $app0Length")
            }
            return end
        }
        return 2
    }

    /**
     * Writes [jpeg] with Motion Photo v2 XMP followed by [mp4] to [out],
     * calling [onChunk] before each 64 KB chunk so the caller can bump the
     * watchdog and check cancellation. Deletes [out] on any failure.
     */
    fun pack(
        jpeg: ByteArray,
        mp4: File,
        out: File,
        presentationTimestampUs: Long = 0L,
        hdr: Boolean = false,
        onChunk: () -> Unit = {},
    ) {
        val mp4Length = mp4.length()
        require(mp4Length > 0L) { "mp4 is empty: ${mp4.path}" }
        try {
            FileOutputStream(out).use { dst ->
                if (hdr) {
                    TvClipGainmap.write(jpeg, dst) { gainBytes ->
                        app1Segment(xmp(mp4Length, presentationTimestampUs, gainBytes))
                    }
                } else {
                    val insertAt = insertOffset(jpeg)
                    dst.write(jpeg, 0, insertAt)
                    dst.write(app1Segment(xmp(mp4Length, presentationTimestampUs)))
                    dst.write(jpeg, insertAt, jpeg.size - insertAt)
                }
                val buffer = ByteArray(CHUNK_BYTES)
                var copied = 0L
                FileInputStream(mp4).use { src ->
                    while (true) {
                        onChunk()
                        val read = src.read(buffer)
                        if (read <= 0) break
                        dst.write(buffer, 0, read)
                        copied += read
                    }
                }
                if (copied != mp4Length) {
                    throw IOException("mp4 length changed during pack: copied=$copied expected=$mp4Length")
                }
                dst.flush()
            }
        } catch (e: Throwable) {
            out.delete()
            throw e
        }
    }

    /**
     * Extracts the opening frame of [mp4] as a JPEG cover and packs a Motion
     * Photo v2 file into [out].
     */
    fun fromMp4(
        context: Context,
        mp4: File,
        out: File,
        light: Light,
        onChunk: () -> Unit = {},
    ): Stats {
        val started = System.nanoTime()
        onChunk()
        val hdr = light != Light.SDR
        val jpegBytes = if (hdr) TvClipCover.hdr(context, mp4, light, onChunk) else sdr(mp4)
        onChunk()
        if (!hdr) {
            pack(jpegBytes, mp4, out, onChunk = onChunk)
        } else {
            try {
                pack(jpegBytes, mp4, out, hdr = true, onChunk = onChunk)
                onChunk()
                TvClipCover.verify(out)
                onChunk()
            } catch (e: Throwable) {
                out.delete()
                if (e is RuntimeException) {
                    throw TvClipRules.Refused(TvClipRules.HDR_COVER, mapOf("detail" to e.toString()))
                }
                throw e
            }
        }
        return Stats(
            jpegBytes = jpegBytes.size,
            mp4Bytes = mp4.length(),
            outBytes = out.length(),
            ms = (System.nanoTime() - started) / 1_000_000,
        )
    }

    private fun sdr(mp4: File): ByteArray {
        val retriever = MediaMetadataRetriever()
        var bitmap: Bitmap? = null
        return try {
            retriever.setDataSource(mp4.path)
            bitmap = coverFrame(retriever) ?: throw TvClipRules.Refused(
                TvClipRules.FAILED,
                mapOf("detail" to "no cover frame from mp4"),
            )
            val buffer = ByteArrayOutputStream()
            if (!bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, buffer)) {
                throw TvClipRules.Refused(
                    TvClipRules.FAILED,
                    mapOf("detail" to "jpeg compress failed"),
                )
            }
            buffer.toByteArray()
        } finally {
            bitmap?.recycle()
            try {
                retriever.release()
            } catch (_: Throwable) {
                // Releasing the retriever must not hide the original failure.
            }
        }
    }

    /**
     * `BitmapParams` arrived in API 28, but `getFrameAtTime(..., BitmapParams)`
     * requires API 30 (`R`); older Android versions fall back to the 2-arg call.
     */
    private fun coverFrame(retriever: MediaMetadataRetriever): Bitmap? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val params = MediaMetadataRetriever.BitmapParams().apply {
                preferredConfig = Bitmap.Config.ARGB_8888
            }
            return retriever.getFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, params)
                ?: retriever.getFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST, params)
                ?: retriever.getFrameAtTime(-1, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, params)
                ?: retriever.getFrameAtTime(-1, MediaMetadataRetriever.OPTION_CLOSEST, params)
        }
        return retriever.getFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
            ?: retriever.getFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST)
            ?: retriever.getFrameAtTime(-1)
    }
}
