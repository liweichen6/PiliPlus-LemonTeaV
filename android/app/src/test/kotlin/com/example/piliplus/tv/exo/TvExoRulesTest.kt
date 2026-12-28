package com.example.piliplus.tv.exo

import androidx.media3.common.C
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import androidx.media3.exoplayer.DecoderCounters
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The bridge's pure rules (docs/tv/PLAN.md, M17.11), on the JVM:
 * `./gradlew :app:testDebugUnitTest` in `android/`.
 */
class TvExoRulesTest {
    private val handled = C.FORMAT_HANDLED
    private val exceeds = C.FORMAT_EXCEEDS_CAPABILITIES
    private val subtype = C.FORMAT_UNSUPPORTED_SUBTYPE
    private val type = C.FORMAT_UNSUPPORTED_TYPE

    @Test
    fun dolbyVisionProfileFromCodecs() {
        assertEquals(5, TvExoRules.dolbyVisionProfile("dvhe.05.06"))
        assertEquals(8, TvExoRules.dolbyVisionProfile("dvh1.08.07"))
        assertEquals(10, TvExoRules.dolbyVisionProfile("dav1.10.09"))
        assertEquals(9, TvExoRules.dolbyVisionProfile("dva1.09.05"))
        assertEquals(7, TvExoRules.dolbyVisionProfile("dvav.07.06"))
        assertNull(TvExoRules.dolbyVisionProfile("hev1.2.4.L156.90"))
        assertNull(TvExoRules.dolbyVisionProfile("dvh1"))
        assertNull(TvExoRules.dolbyVisionProfile("dvh1.xx.06"))
        assertNull(TvExoRules.dolbyVisionProfile(null))
    }

    @Test
    fun dolbyVisionPlaysWhereADecoderDeclaresItsProfile() {
        // Profile 5 at 3996 × 2160 fails Android's size check; the declared
        // profile wins.
        for (media3 in listOf(handled, exceeds)) {
            assertEquals(
                handled,
                TvExoRules.videoFormatSupport(media3, dolbyVision = true, profile = 5, declared = true),
            )
        }
        // Not past a missing decoder.
        assertEquals(
            subtype,
            TvExoRules.videoFormatSupport(subtype, dolbyVision = true, profile = 5, declared = true),
        )
    }

    @Test
    fun withNoDolbyVisionDecoderOnlyProfile8PlaysItsBaseLayer() {
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(handled, dolbyVision = true, profile = 8, declared = false),
        )
        for (profile in listOf(5, 7, 10, null)) {
            assertEquals(
                "profile $profile",
                subtype,
                TvExoRules.videoFormatSupport(handled, dolbyVision = true, profile = profile, declared = false),
            )
        }
        // A base layer past its decoder isn't played, unless a try asks.
        assertEquals(
            subtype,
            TvExoRules.videoFormatSupport(
                exceeds,
                dolbyVision = true,
                profile = 8,
                declared = false,
                withinDeclared = true,
            ),
        )
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(
                exceeds,
                dolbyVision = true,
                profile = 8,
                declared = false,
                withinDeclared = true,
                tryAnyway = true,
            ),
        )
    }

    @Test
    fun aStreamPastItsDecoderIsRefusedUnlessTheDeclaredRangesCoverIt() {
        assertEquals(
            subtype,
            TvExoRules.videoFormatSupport(exceeds, dolbyVision = false, profile = null, declared = false),
        )
        // 3996 × 2160 @ 24 past the one performance point, inside the ranges.
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(
                exceeds,
                dolbyVision = false,
                profile = null,
                declared = false,
                withinDeclared = true,
            ),
        )
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(handled, dolbyVision = false, profile = null, declared = false),
        )
        // Media3's own refusals pass through.
        assertEquals(type, TvExoRules.videoFormatSupport(type, dolbyVision = false, profile = null, declared = false))
    }

    @Test
    fun theDevCapRefusesEvenAHandledStream() {
        for (dv in listOf(false, true)) {
            assertEquals(
                subtype,
                TvExoRules.videoFormatSupport(handled, dolbyVision = dv, profile = 8, declared = true, fits = false),
            )
        }
    }

    @Test
    fun tryAnywayLetsEveryVideoRefusalThrough() {
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(exceeds, dolbyVision = false, profile = null, declared = false, tryAnyway = true),
        )
        // No decoder at all (`M21.6`): tried, and the open fails as it
        // starts one.
        assertEquals(
            handled,
            TvExoRules.videoFormatSupport(subtype, dolbyVision = false, profile = null, declared = false, tryAnyway = true),
        )
        // 杜比视界 with no decoder for its profile, whatever Media3 says.
        for (media3 in listOf(handled, exceeds, subtype)) {
            assertEquals(
                "media3 $media3",
                handled,
                TvExoRules.videoFormatSupport(media3, dolbyVision = true, profile = 5, declared = false, tryAnyway = true),
            )
        }
        // Not a video format, and the dev cap: never tried.
        assertEquals(
            type,
            TvExoRules.videoFormatSupport(type, dolbyVision = false, profile = null, declared = false, tryAnyway = true),
        )
        assertEquals(
            subtype,
            TvExoRules.videoFormatSupport(exceeds, dolbyVision = false, profile = null, declared = false, fits = false, tryAnyway = true),
        )
        // Which refusals are likely to play, offered first.
        assertTrue(TvExoRules.tryable(exceeds, dolbyVision = false))
        assertFalse(TvExoRules.tryable(exceeds, dolbyVision = true))
        assertFalse(TvExoRules.tryable(subtype, dolbyVision = false))
        assertFalse(TvExoRules.tryable(handled, dolbyVision = false))
    }

    @Test
    fun supportNames() {
        assertEquals("no", TvExoRules.supportName(subtype, dolbyVision = false, declared = false))
        assertEquals("no", TvExoRules.supportName(exceeds, dolbyVision = true, declared = true))
        assertEquals("yes", TvExoRules.supportName(handled, dolbyVision = false, declared = false))
        assertEquals("dolbyVision", TvExoRules.supportName(handled, dolbyVision = true, declared = true))
        assertEquals("baseLayer", TvExoRules.supportName(handled, dolbyVision = true, declared = false))
    }

    @Test
    fun hdrTypes() {
        val dv = MimeTypes.VIDEO_DOLBY_VISION
        val hevc = MimeTypes.VIDEO_H265
        assertEquals("dolbyVision", TvExoRules.hdrType(dv, C.COLOR_TRANSFER_ST2084, dolbyVisionDecoder = true))
        assertEquals("hdr10", TvExoRules.hdrType(dv, C.COLOR_TRANSFER_ST2084, dolbyVisionDecoder = false))
        assertEquals("hlg", TvExoRules.hdrType(dv, C.COLOR_TRANSFER_HLG, dolbyVisionDecoder = false))
        // Profile 8.4's base layer with an SPS that doesn't say HLG.
        assertEquals("hlg", TvExoRules.hdrType(dv, C.COLOR_TRANSFER_SDR, dolbyVisionDecoder = false))
        assertEquals("hdr10", TvExoRules.hdrType(hevc, C.COLOR_TRANSFER_ST2084, dolbyVisionDecoder = false))
        assertEquals("hlg", TvExoRules.hdrType(hevc, C.COLOR_TRANSFER_HLG, dolbyVisionDecoder = false))
        assertEquals("sdr", TvExoRules.hdrType(hevc, C.COLOR_TRANSFER_SDR, dolbyVisionDecoder = false))
        assertEquals("sdr", TvExoRules.hdrType(null, -1, dolbyVisionDecoder = false))
    }

    @Test
    fun aDecoderNameLastsUntilItsOwnRelease() {
        // R39, V22 (M19.14): a reopen that keeps the codec names none.
        val eac3 = "c2.dolby.eac3.decoder"
        assertEquals(eac3, TvExoRules.afterRelease(eac3, "c2.android.aac.decoder"))
        assertNull(TvExoRules.afterRelease(eac3, eac3))
        assertNull(TvExoRules.afterRelease(null, eac3))
    }

    @Test
    fun aSpeedHasThePassedThroughSoundDecodedOrIsRefused() {
        // M20.17: 直通 at 1x, and nobody asks for a decoder there.
        assertEquals(TvExoRules.SpeedPath.PASS, TvExoRules.speedPath(1f) { error("asked") })
        for (speed in listOf(0.5f, 1.25f, 3f)) {
            assertEquals(TvExoRules.SpeedPath.DECODE, TvExoRules.speedPath(speed) { true })
            assertEquals(TvExoRules.SpeedPath.REFUSE, TvExoRules.speedPath(speed) { false })
        }
        assertTrue(TvExoRules.passable("audio/eac3-joc"))
        assertFalse(TvExoRules.passable("audio/mp4a-latm"))
        assertFalse(TvExoRules.passable(null))
    }

    @Test
    fun theDecoderCountersReadInOneLine() {
        // M19.4: the still-picture log's counters.
        val c = DecoderCounters().apply {
            queuedInputBufferCount = 120
            renderedOutputBufferCount = 7
            droppedBufferCount = 2
            droppedInputBufferCount = 1
            skippedOutputBufferCount = 3
            maxConsecutiveDroppedBufferCount = 2
            droppedToKeyframeCount = 0
            decoderInitCount = 1
            decoderReleaseCount = 0
        }
        assertEquals(
            "in=120 rendered=7 dropped=2 droppedIn=1 skipped=3 maxDroppedRun=2 toKeyframe=0 inits=1 releases=0",
            TvExoRules.counters(c),
        )
        assertEquals("counters=none", TvExoRules.counters(null))
    }

    @Test
    fun aSurfaceKeepsItsIdInTheLog() {
        val a = Any()
        val b = Any()
        assertEquals(TvExoRules.surfaceId(a), TvExoRules.surfaceId(a))
        assertNotEquals(TvExoRules.surfaceId(a), TvExoRules.surfaceId(b))
        assertTrue(TvExoRules.surfaceId(a).startsWith("#"))
        assertEquals("none", TvExoRules.surfaceId(null))
    }

    @Test
    fun theMeasuredFrameRateIsTheVideosAtAnySpeed() {
        // V20 (M19.14): 120 frames in 2 s at 2× is a 30 fps video.
        assertEquals(30.0, TvExoRules.contentFps(120, 2000, 2f), 1e-9)
        assertEquals(60.0, TvExoRules.contentFps(120, 2000, 1f), 1e-9)
        assertEquals(24.0, TvExoRules.contentFps(36, 3000, 0.5f), 1e-9)
    }

    // What `<physical-tv>` and the phones declare, as Android gives it (`M20.12`).
    @Test
    fun aDecoderIsAskedForNoMoreThanItDeclares() {
        val uhd = 3840L * 2160
        val hd = 1920L * 1080
        // The TV's AVC decoder, then one whose range no level narrows.
        assertEquals(60f, TvExoRules.rateCap(64.0, 60, uhd))
        assertEquals(60f, TvExoRules.rateCap(120.0, 60, uhd))
        assertEquals(60f, TvExoRules.rateCap(960.0, 60, uhd))
        // 4K a little wider than its performance point.
        assertEquals(60f, TvExoRules.rateCap(61.44, 60, 3996L * 2160))
        // The sizes between the two: 2.40:1 4K, and 1440p either way up.
        assertEquals(60f, TvExoRules.rateCap(86.4, 60, 3840L * 1600))
        assertEquals(60f, TvExoRules.rateCap(144.0, 60, 2560L * 1440))
        // 1080p keeps the rates it plays at 2x with, aligned or not.
        assertEquals(120f, TvExoRules.rateCap(120.0, 60, hd))
        assertEquals(120f, TvExoRules.rateCap(120.0, 60, 1920L * 1088))
        // The phones: 4K60 at 3x asks for 180.
        assertEquals(240f, TvExoRules.rateCap(240.0, 240, uhd))
        assertEquals(240f, TvExoRules.rateCap(324.0, 240, 3840L * 1600))
        assertEquals(480f, TvExoRules.rateCap(480.0, 240, hd))
        assertEquals(60f, TvExoRules.rateCap(60.0, 240, 7680L * 4320))
        // No performance point at 4K, as on `<vm-tv>`.
        assertEquals(64f, TvExoRules.rateCap(64.0, null, uhd))
    }

    @Test
    fun aDecoderThatDeclaresNothingUsefulIsAskedForLittle() {
        val uhd = 3840L * 2160
        // A size past its own, Android's default range, and nonsense.
        for (range in listOf(null, 960.0, 0.0, Double.NaN)) {
            assertEquals(60f, TvExoRules.rateCap(range, null, uhd))
        }
        assertEquals(60f, TvExoRules.rateCap(null, 60, 7680L * 4320))
        // Nor has a portrait one longer than the TV's decoders take.
        assertEquals(60f, TvExoRules.rateCap(null, 60, 1080L * 2400))
        assertEquals(60f, TvExoRules.rateCap(null, 60, 608L * 2560))
        // A video of unknown size has no range either.
        assertEquals(60f, TvExoRules.rateCap(null, 60, 1))
    }

    /**
     * A decoder that names no frame-rate range has Android's, up to 960. What
     * it does name, its performance point at 4K, holds for a smaller picture,
     * and none gets less than 1080p does.
     */
    @Test
    fun aDecoderWithOnlyAPerformancePointIsAskedForThat() {
        val hd = 1920L * 1080
        for ((uhdFps, atHd) in listOf(30 to 120f, 60 to 240f, 120 to 480f, 240 to 240f)) {
            for (pixels in listOf(hd, 1280L * 720, 852L * 480, 640L * 360)) {
                assertEquals("4K$uhdFps, $pixels", atHd, TvExoRules.rateCap(960.0, uhdFps, pixels))
            }
        }
        assertEquals(240f, TvExoRules.rateCap(960.0, 240, 3840L * 2160))
    }

    @Test
    fun errorKindsAndWhichAreRetried() {
        // PlaybackException's codes.
        val cases = mapOf(
            1002 to "behindLiveWindow",
            2001 to "network", // IO_NETWORK_CONNECTION_FAILED
            2002 to "network", // IO_NETWORK_CONNECTION_TIMEOUT
            2004 to "http", // IO_BAD_HTTP_STATUS
            2003 to "network", // IO_INVALID_HTTP_CONTENT_TYPE
            2005 to "io", // IO_FILE_NOT_FOUND
            2006 to "io", // IO_NO_PERMISSION
            2007 to "io", // IO_CLEARTEXT_NOT_PERMITTED
            2008 to "io", // IO_READ_POSITION_OUT_OF_RANGE
            3001 to "format", // PARSING_CONTAINER_MALFORMED
            4001 to "decoder", // DECODER_INIT_FAILED
            4003 to "decoder", // DECODING_FAILED
            5001 to "audio", // AUDIO_TRACK_INIT_FAILED
            1000 to "other", // UNSPECIFIED
            6000 to "other", // DRM
            7000 to "other", // VIDEO_FRAME_PROCESSOR
        )
        for ((code, kind) in cases) {
            assertEquals("code $code", kind, TvExoRules.errorKind(code))
        }
        for (kind in listOf("http", "network", "behindLiveWindow")) {
            assertTrue(kind, TvExoRules.isRecoverable(kind))
        }
        for (kind in listOf("io", "format", "decoder", "audio", "other", "unsupported", "ended")) {
            assertFalse(kind, TvExoRules.isRecoverable(kind))
        }
    }

    @Test
    fun aDirectVideoRequestFromByteZeroAsksForARange() {
        val unset = C.LENGTH_UNSET.toLong()
        assertTrue(TvExoRules.needsRangeZero("upos-sz-mirrorcosov.bilivideo.com", false, 0, unset))
        // The ripper's proxy, live streams, a later position or a set length:
        // left as Media3 makes them.
        assertFalse(TvExoRules.needsRangeZero(TvExoRules.LOOPBACK, false, 0, unset))
        assertFalse(TvExoRules.needsRangeZero("cn-a.bilivideo.com", true, 0, unset))
        assertFalse(TvExoRules.needsRangeZero("upos.bilivideo.com", false, 1024, unset))
        assertFalse(TvExoRules.needsRangeZero("upos.bilivideo.com", false, 0, 4096))
        assertTrue(TvExoRules.needsRangeZero(null, false, 0, unset))
    }

    @Test
    fun bufferCapsWithZeroForNone() {
        assertEquals(Int.MAX_VALUE, TvExoRules.capBytes(0))
        assertEquals(Int.MAX_VALUE, TvExoRules.capBytes(-1))
        assertEquals(100 * 1024 * 1024, TvExoRules.capBytes(100L * 1024 * 1024))
        // Past Int's range, the most Media3 can take; no other clamp.
        assertEquals(Int.MAX_VALUE, TvExoRules.capBytes(4096L * 1024 * 1024))
        assertEquals(Long.MAX_VALUE, TvExoRules.capUs(0))
        assertEquals(180_000_000L, TvExoRules.capUs(180_000))
        // Too long to count in microseconds: no cap, not a negative one
        // (`M19.7`).
        assertEquals(Long.MAX_VALUE, TvExoRules.capUs(Long.MAX_VALUE / 1000))
        assertEquals(Long.MAX_VALUE, TvExoRules.capUs(Long.MAX_VALUE))
    }

    @Test
    fun playbackStartsByTheTimeCapAtTheLatest() {
        val unset = androidx.media3.common.C.TIME_UNSET
        val noCap = TvExoRules.capUs(0)
        // DefaultLoadControl's: 1 s, 2 s after a rebuffer, half a live offset.
        assertEquals(1_000_000L, TvExoRules.startUs(false, unset, noCap))
        assertEquals(2_000_000L, TvExoRules.startUs(true, unset, noCap))
        assertEquals(500_000L, TvExoRules.startUs(true, 1_000_000L, noCap))
        // 缓冲时长 or 直播缓冲时长 below 2 s: loading stops at the cap, so
        // playback starts there, at 0.1 s too (`M19.7`, `F10`).
        for (ms in listOf(100L, 500L, 1_500L)) {
            val cap = TvExoRules.capUs(ms)
            assertEquals(cap, TvExoRules.startUs(true, unset, cap))
            assertTrue(TvExoRules.startUs(false, unset, cap) <= cap)
        }
        assertEquals(2_000_000L, TvExoRules.startUs(true, unset, TvExoRules.capUs(16_000)))
    }

    @Test
    fun whileThePlayerWaitsItLoadsAtLeastTwoSeconds() {
        // At 缓冲时长 0.1 s, the TV's AVC decoder held about 350 ms before its
        // first frame, so loading to the cap alone left the player stuck
        // until Media3 failed it (`M19.7`, on `<physical-tv>`).
        val cap = TvExoRules.capUs(100)
        assertEquals(100_000L, TvExoRules.loadUs(false, cap))
        assertEquals(2_000_000L, TvExoRules.loadUs(true, cap))
        // A cap above 2 s, or none, is the cap either way.
        assertEquals(180_000_000L, TvExoRules.loadUs(true, TvExoRules.capUs(180_000)))
        assertEquals(Long.MAX_VALUE, TvExoRules.loadUs(true, TvExoRules.capUs(0)))
    }

    /** `fLaC`, then a STREAMINFO block as an MP4's `dfLa` carries it. */
    private fun flacInit(
        maxBlock: Int,
        maxFrame: Int,
        channels: Int,
        bits: Int,
        prefix: Boolean = true,
        before: ByteArray = ByteArray(0),
    ): ByteArray {
        val info = ByteArray(34)
        info[0] = 0x10 // min block 4096
        info[2] = (maxBlock shr 8).toByte()
        info[3] = maxBlock.toByte()
        info[7] = (maxFrame shr 16).toByte()
        info[8] = (maxFrame shr 8).toByte()
        info[9] = maxFrame.toByte()
        // 96000 Hz in 20 bits, then channels - 1 in 3 and bits - 1 in 5.
        val rate = 96_000
        info[10] = (rate shr 12).toByte()
        info[11] = (rate shr 4).toByte()
        info[12] = ((rate and 0xF) shl 4 or ((channels - 1) shl 1) or ((bits - 1) shr 4)).toByte()
        info[13] = (((bits - 1) and 0xF) shl 4).toByte()
        val header = byteArrayOf(0x80.toByte(), 0, 0, 34)
        return (if (prefix) "fLaC".toByteArray() else ByteArray(0)) + before + header + info
    }

    @Test
    fun aFlacDecoderGetsAnInputBufferForTheStreamsLargestFrame() {
        // Stereo 24-bit in 8192-sample blocks, no largest frame recorded (as
        // an encoder writing a fragmented MP4 leaves it): the block stored
        // uncompressed, with the side channel's extra bit, and the overhead.
        val stored = (8192 * 2 * 25 + 7) / 8 + TvExoRules.FLAC_FRAME_OVERHEAD
        assertEquals(stored, TvExoRules.flacMaxInputSize(flacInit(8192, 0, 2, 24)))
        assertTrue(stored > 34_921) // the largest frame seen on `<physical-tv>`
        // A recorded largest frame above that wins.
        assertEquals(70_000, TvExoRules.flacMaxInputSize(flacInit(8192, 70_000, 2, 24)))
        // 16-bit stereo at 4096: well under the old 32 KB, and still sized.
        assertEquals((4096 * 2 * 17 + 7) / 8 + 64, TvExoRules.flacMaxInputSize(flacInit(4096, 0, 2, 16)))
        // Without the `fLaC` marker, and after another metadata block.
        assertEquals(stored, TvExoRules.flacMaxInputSize(flacInit(8192, 0, 2, 24, prefix = false)))
        val padding = byteArrayOf(0x01, 0, 0, 2, 0, 0)
        assertEquals(stored, TvExoRules.flacMaxInputSize(flacInit(8192, 0, 2, 24, before = padding)))
    }

    @Test
    fun aFlacStreamWithoutStreamInfoGetsTheFallback() {
        val fallback = TvExoRules.FLAC_INPUT_FALLBACK
        assertEquals(fallback, TvExoRules.flacMaxInputSize(null))
        assertEquals(fallback, TvExoRules.flacMaxInputSize(ByteArray(0)))
        assertEquals(fallback, TvExoRules.flacMaxInputSize("fLaC".toByteArray()))
        // A cut-off block, and one that records no sizes at all.
        assertEquals(fallback, TvExoRules.flacMaxInputSize(flacInit(8192, 0, 2, 24).copyOf(20)))
        assertEquals(fallback, TvExoRules.flacMaxInputSize(flacInit(0, 0, 2, 24)))
        // A block claiming more than the cap is capped.
        assertEquals(TvExoRules.FLAC_INPUT_CAP, TvExoRules.flacMaxInputSize(flacInit(65_535, 0xFFFFFF, 8, 32)))
    }

    @Test
    fun liveStartTagIsDroppedSoPlaybackStartsAtTheEdge() {
        val playlist = "#EXTM3U\n#EXT-X-VERSION:7\n#EXT-X-START:TIME-OFFSET=0\n" +
            "#EXT-X-MEDIA-SEQUENCE:5\n#EXT-X-TARGETDURATION:1\n#EXTINF:1.00,a|b\n5.m4s\n"
        val out = TvExoRules.withoutStartTag(playlist)
        assertFalse(out.contains("EXT-X-START"))
        assertTrue(out.contains("#EXT-X-MEDIA-SEQUENCE:5\n#EXT-X-TARGETDURATION:1\n#EXTINF:1.00,a|b\n5.m4s"))
        // CRLF lines, and a playlist without the tag is returned as it is.
        assertFalse(TvExoRules.withoutStartTag("#EXTM3U\r\n#EXT-X-START:TIME-OFFSET=-3\r\n1.m4s").contains("EXT-X-START"))
        val plain = "#EXTM3U\n#EXTINF:1.00,\n1.m4s\n"
        assertSame(plain, TvExoRules.withoutStartTag(plain))
    }

    private fun seekOnRebind(
        phone: Boolean = true,
        detached: Boolean = false,
        picture: Boolean = true,
        state: Int? = Player.STATE_READY,
        paused: Boolean = false,
        drawnStill: Boolean = false,
    ) = TvExoRules.seekOnRebind(phone, detached, picture, state, paused, drawnStill)

    @Test
    fun aPlayingVideoSeeksOnlyOnAPhoneWhoseDecoderWent() {
        // The constants are Media3's.
        assertEquals(Player.STATE_BUFFERING, TvExoRules.STATE_BUFFERING)
        assertEquals(Player.STATE_READY, TvExoRules.STATE_READY)
        assertTrue(seekOnRebind())
        assertTrue(seekOnRebind(state = Player.STATE_BUFFERING))
        // The TV keeps its wait (M17.6 decision 3).
        assertFalse(seekOnRebind(phone = false))
        // The decoder stayed on a detached or placeholder surface (`M20.5`, `M20.25`).
        assertFalse(seekOnRebind(detached = true))
        assertFalse(seekOnRebind(detached = true, drawnStill = true))
    }

    @Test
    fun aPausedVideoSeeksWhereverItsDecoderIsPastThePicture() {
        // The decoder went: on the TV too (M20.10).
        assertTrue(seekOnRebind(paused = true))
        assertTrue(seekOnRebind(paused = true, phone = false))
        assertTrue(seekOnRebind(paused = true, phone = false, state = Player.STATE_BUFFERING))
        // It stayed (detached or placeholder): only once it has drawn a frame since the pause.
        assertFalse(seekOnRebind(paused = true, detached = true))
        assertTrue(seekOnRebind(paused = true, detached = true, drawnStill = true))
    }

    @Test
    fun placeholderAndDetachedSurfaceFlagsCombineIntoKeptSurface() {
        val state = TvExoSurfaceState<Any>()
        val surface = Any()
        state.bound = surface
        state.onOpen()
        assertFalse(state.keptSurface)

        // Fallback when both detached and placeholder are false.
        state.onLost(others = false, playerState = Player.STATE_READY)
        assertTrue(state.onBound(keepDecoder = true, picture = true, playerState = Player.STATE_READY, paused = false).seek)
        state.onLost(others = false, playerState = Player.STATE_READY)
        assertFalse(state.onBound(keepDecoder = false, picture = true, playerState = Player.STATE_READY, paused = false).seek)

        // Phone playing return with placeholder=true and detached=false skips the seek (`M20.25`).
        state.placeholder = true
        assertTrue(state.keptSurface)
        state.onLost(others = false, playerState = Player.STATE_READY)
        assertFalse(state.onBound(keepDecoder = true, picture = true, playerState = Player.STATE_READY, paused = false).seek)

        // Phone paused return with placeholder=true keeps exact M20.10 rules.
        state.drawnStill = false
        state.onLost(others = false, playerState = Player.STATE_READY)
        assertFalse(state.onBound(keepDecoder = true, picture = true, playerState = Player.STATE_READY, paused = true).seek)
        state.drawnStill = true
        state.onLost(others = false, playerState = Player.STATE_READY)
        assertTrue(state.onBound(keepDecoder = true, picture = true, playerState = Player.STATE_READY, paused = true).seek)

        // Stop/release clears both flags so stale state never leaks to the next player.
        state.detached = true
        state.onClosed()
        assertFalse(state.detached)
        assertFalse(state.placeholder)
        assertFalse(state.keptSurface)
    }

    @Test
    fun noSeekOnRebindWithoutAPictureToPutRight() {
        for (paused in listOf(false, true)) {
            // A live room, or 听视频.
            assertFalse(seekOnRebind(paused = paused, picture = false))
            // Nothing loaded, or the end: a seek there would end it again.
            for (state in listOf(Player.STATE_IDLE, Player.STATE_ENDED, null)) {
                assertFalse(seekOnRebind(paused = paused, state = state))
            }
        }
    }

    @Test
    fun shouldAbortStaleLoadOnlyForOutOfBufferRipperVideoSeeks() {
        val buffering = Player.STATE_BUFFERING
        // Out-of-buffer seek on a ripper-backed video leaves totalBufferedMs <= 0.
        assertTrue(TvExoRules.shouldAbortStaleLoad(false, true, buffering, 0L, true, 8_000L, 0L))
        assertTrue(TvExoRules.shouldAbortStaleLoad(false, true, buffering, -1L, true, 8_000L, 0L))
        // In-buffer seeks still enter STATE_BUFFERING momentarily with totalBufferedMs > 0.
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, true, buffering, 1L, true, 8_000L, 0L))
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, true, buffering, 15_000L, true, 8_000L, 0L))
        // Only when Media3 is buffering, not live, and using the ripper.
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, true, Player.STATE_READY, 0L, true, 8_000L, 0L))
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, true, Player.STATE_IDLE, 0L, true, 8_000L, 0L))
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, true, Player.STATE_ENDED, 0L, true, 8_000L, 0L))
        assertFalse(TvExoRules.shouldAbortStaleLoad(true, true, buffering, 0L, true, 8_000L, 0L))
        assertFalse(TvExoRules.shouldAbortStaleLoad(false, false, buffering, 0L, true, 8_000L, 0L))
    }

    // Media3 keeps the load it waits for on each of these (M27.18).
    @Test
    fun shouldAbortStaleLoadLeavesALoadMedia3Keeps() {
        fun aborts(oldMs: Long, newMs: Long, tracksKnown: Boolean = true) =
            TvExoRules.shouldAbortStaleLoad(false, true, Player.STATE_BUFFERING, 0L, tracksKnown, oldMs, newMs)
        // To the millisecond it is at.
        assertFalse(aborts(0L, 0L))
        assertFalse(aborts(331_000L, 331_000L))
        // Back to the edge after a moment of playback, as the TV's run logged it.
        assertFalse(aborts(42L, 0L))
        assertFalse(aborts(331_882L, 331_864L))
        assertFalse(aborts(999L, 0L))
        assertTrue(aborts(1_000L, 0L))
        // Forward, totalBufferedMs has told already.
        assertTrue(aborts(0L, 1L))
        assertTrue(aborts(331_663L, 331_864L))
        // The video is still opening.
        assertFalse(aborts(0L, 10_000L, tracksKnown = false))
        assertFalse(aborts(60_000L, 50_000L, tracksKnown = false))
    }

    @Test
    fun releaseLogLineFlagsTimeoutsAndSlowReleases() {
        assertEquals(false to "released in 0ms", TvExoRules.releaseLogLine(0L, timedOut = false))
        assertEquals(false to "released in 499ms", TvExoRules.releaseLogLine(499L, timedOut = false))
        assertEquals(true to "release timed out after 500ms", TvExoRules.releaseLogLine(500L, timedOut = false))
        assertEquals(true to "release timed out after 512ms", TvExoRules.releaseLogLine(512L, timedOut = false))
        assertEquals(true to "release timed out after 12ms", TvExoRules.releaseLogLine(12L, timedOut = true))
    }
}
