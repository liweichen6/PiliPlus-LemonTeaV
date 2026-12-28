package com.example.piliplus.tv.clip

import android.media.MediaCodec
import android.media.MediaFormat
import android.media.MediaMuxer
import androidx.annotation.OptIn
import androidx.core.net.toUri
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.datasource.HttpDataSource
import com.example.piliplus.tv.clip.TvClipJob.Made
import com.example.piliplus.tv.clip.TvClipJob.Video
import com.example.piliplus.tv.clip.TvClipRules.Choice
import java.io.File
import java.nio.ByteBuffer

/**
 * Where the clips are made, in [dir]. Each has a file of its own, since the
 * one before can still be on its way to the album. Whoever has a file deletes
 * it, but for what was left as the app ended, which goes before the first.
 */
class TvClipFiles(private val dir: File) {
    private var made = 0

    fun next(ext: String = "mp4"): File {
        if (made == 0) dir.deleteRecursively()
        dir.mkdirs()
        return File(dir, "clip${++made}.$ext")
    }
}

/** Android's side of a [TvClipJob] (`M20.16`): the addresses, the codecs and the file. */
@OptIn(UnstableApi::class)
class TvClipKit(
    private val video: String,
    private val audio: String?,
    private val headers: Map<String, String>,
    file: () -> File,
) : TvClipJob.Kit<MediaFormat> {
    private val file by lazy(file)
    private var encoder: TvClipEncoder? = null

    override fun video(check: () -> Unit) = TvClipReader(Http(video), C.TRACK_TYPE_VIDEO, check)

    override fun sound(check: () -> Unit) = audio?.let { TvClipReader(Http(it), C.TRACK_TYPE_AUDIO, check) }

    override fun codecs(encoder: Boolean, mime: String, width: Int, height: Int) =
        TvClipCodecs.declared(encoder, mime, width, height)

    override fun free(): Long = file.absoluteFile.parentFile?.usableSpace ?: 0

    override fun encoder(choice: Choice, video: Video) = TvClipEncoder(choice, video).also { encoder = it }

    override fun decoder(choice: Choice, video: Video) = TvClipDecoder(choice, video, encoder!!.surface)

    override fun file(video: Video): TvClipJob.Muxer<MediaFormat> = Mp4(file, video.format.rotationDegrees)

    /** One address, asked as the player asks it. */
    private inner class Http(private val url: String) : TvClipReader.Source {
        private val http = DefaultHttpDataSource.Factory()
            .setAllowCrossProtocolRedirects(true)
            .setUserAgent(headers.entries.firstOrNull { it.key.equals("user-agent", true) }?.value)
            .setDefaultRequestProperties(headers)
        private var from: HttpDataSource? = null

        override fun open(from: Long, length: Long) {
            val source = http.createDataSource()
            this.from = source
            try {
                source.open(DataSpec.Builder().setUri(url.toUri()).setPosition(from).setLength(length).build())
            } catch (e: HttpDataSource.InvalidResponseCodeException) {
                if (e.responseCode in GONE) throw TvClipReader.LinkGone(e)
                throw e
            }
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int =
            from?.read(buffer, offset, length) ?: C.RESULT_END_OF_INPUT

        override fun close() {
            from?.close()
            from = null
        }
    }

    /** The file, as Android's own muxer writes it. */
    private class Mp4(private val file: File, rotation: Int) : TvClipJob.Muxer<MediaFormat> {
        private val muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        private val info = MediaCodec.BufferInfo()
        private var picture = -1
        private var sound = -1
        private var finished = false

        init {
            // The pictures are as they're stored; a player turns them.
            if (rotation != 0) muxer.setOrientationHint(rotation)
        }

        override fun start(video: MediaFormat, sound: Format?) {
            picture = muxer.addTrack(video)
            if (sound != null) this.sound = muxer.addTrack(sound(sound))
            muxer.start()
        }

        /**
         * Only what the file needs: a hint of the silence at the encoder's
         * start, which Media3 may have, would have the muxer write an edit
         * list that hides the clip's own first moment.
         */
        private fun sound(f: Format): MediaFormat {
            if (f.sampleMimeType != MimeTypes.AUDIO_AAC || f.initializationData.isEmpty()) {
                throw IllegalArgumentException("sound ${f.sampleMimeType}")
            }
            return MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, f.sampleRate, f.channelCount).apply {
                setByteBuffer("csd-0", ByteBuffer.wrap(f.initializationData[0]))
            }
        }

        override fun video(packet: Made.Packet) {
            val data = packet.data
            info.set(data.position(), data.remaining(), packet.us, if (packet.key) MediaCodec.BUFFER_FLAG_KEY_FRAME else 0)
            muxer.writeSampleData(picture, data, info)
        }

        override fun sound(data: ByteArray, us: Long) {
            info.set(0, data.size, us, MediaCodec.BUFFER_FLAG_KEY_FRAME)
            muxer.writeSampleData(sound, ByteBuffer.wrap(data), info)
        }

        override fun finish(): String {
            muxer.stop()
            finished = true
            return file.path
        }

        override fun close() {
            try {
                muxer.release()
            } finally {
                if (!finished) file.delete()
            }
        }
    }

    private companion object {
        /** The answers of a link that has run out. */
        val GONE = setOf(403, 404, 410)
    }
}
