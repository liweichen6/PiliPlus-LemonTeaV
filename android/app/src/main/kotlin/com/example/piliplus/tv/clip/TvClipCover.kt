package com.example.piliplus.tv.clip

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import androidx.annotation.OptIn
import androidx.annotation.RequiresApi
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.container.NalUnitUtil
import androidx.media3.inspector.frame.FrameExtractor
import com.example.piliplus.tv.clip.TvClipHdr.Light
import com.example.piliplus.tv.clip.TvClipRules.Refused
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.TimeUnit

/** Ultra HDR from the first frame of the actual export, on the clip thread. */
@OptIn(UnstableApi::class)
internal object TvClipCover {
    private const val SDK = 34

    fun hdr(context: Context, mp4: File, light: Light, check: () -> Unit): ByteArray {
        if (Build.VERSION.SDK_INT < SDK) throw Refused(TvClipRules.HDR_COVER)
        checked(TvClipRules.HDR_VIDEO) { checkTrack(mp4, light) }
        check()
        return checked(TvClipRules.HDR_COVER) { extract(context, mp4) }
    }

    private inline fun <T> checked(why: String, block: () -> T): T = try {
        block()
    } catch (e: Exception) {
        throw Refused(why, mapOf("detail" to e.toString()))
    } catch (_: OutOfMemoryError) {
        throw Refused(TvClipRules.MEMORY)
    }

    // Check the saved track. A requested Main 10 profile alone cannot tell
    // us whether an encoder stripped the HDR colour information.
    private fun checkTrack(mp4: File, light: Light) {
        val reader = MediaExtractor()
        try {
            reader.setDataSource(mp4.path)
            val video = (0 until reader.trackCount).map(reader::getTrackFormat)
                .single { it.getString(MediaFormat.KEY_MIME)?.startsWith("video/") == true }
            require(video.getString(MediaFormat.KEY_MIME) == TvClipRules.HEVC)
            require(video.getInteger(MediaFormat.KEY_COLOR_STANDARD) == MediaFormat.COLOR_STANDARD_BT2020)
            val transfer = video.getInteger(MediaFormat.KEY_COLOR_TRANSFER)
            require(TvClipHdr().light(transfer) == light)
            val csd = requireNotNull(video.getByteBuffer("csd-0"))
            val headers = ByteArray(csd.remaining()).also { csd.get(it) }
            checkSps(headers, light)
        } finally {
            reader.release()
        }
    }

    /** Read Main 10 and bit depth from the exported HEVC, even if
     * MediaExtractor omitted KEY_PROFILE. Reject contradictory stream tags. */
    internal fun checkSps(headers: ByteArray, light: Light) {
        fun next(at: Int) = NalUnitUtil.findNalUnit(headers, at, headers.size, BooleanArray(3))
        var pos = next(0)
        while (pos + 5 < headers.size) {
            val end = next(pos + 3)
            if (NalUnitUtil.getH265NalUnitType(headers, pos) == NalUnitUtil.H265_NAL_UNIT_TYPE_SPS) {
                val info = NalUnitUtil.parseH265SpsNalUnit(headers, pos + 3, end, null)
                require(info.profileTierLevel?.generalProfileIdc == 2)
                require(info.bitDepthLumaMinus8 == 2 && info.bitDepthChromaMinus8 == 2)
                require(info.colorSpace == Format.NO_VALUE || info.colorSpace == C.COLOR_SPACE_BT2020)
                require(info.colorTransfer == Format.NO_VALUE || TvClipHdr().light(info.colorTransfer) == light)
                return
            }
            pos = end
        }
        error("HEVC SPS missing")
    }

    @RequiresApi(SDK)
    private fun extract(context: Context, mp4: File): ByteArray {
        val media = MediaItem.fromUri(Uri.fromFile(mp4))
        val bitmap = FrameExtractor.Builder(context, media)
            .setEnableUltraHdr(true)
            .build().use { it.getFrame(0).get(8, TimeUnit.SECONDS).bitmap }
        try {
            require(bitmap.hasGainmap())
            val out = ByteArrayOutputStream()
            check(bitmap.compress(Bitmap.CompressFormat.JPEG, 97, out))
            return out.toByteArray()
        } finally {
            bitmap.recycle()
        }
    }

    /** Read back the actual Motion Photo including its XMP, MPF and movie. */
    fun verify(out: File) {
        if (Build.VERSION.SDK_INT < SDK) throw Refused(TvClipRules.HDR_COVER)
        checked(TvClipRules.HDR_COVER) {
            val decoded = requireNotNull(BitmapFactory.decodeFile(out.path))
            try {
                require(decoded.hasGainmap())
                val map = requireNotNull(decoded.gainmap).gainmapContents
                require(map.width > 0 && map.height > 0)
            } finally {
                decoded.recycle()
            }
        }
    }
}
