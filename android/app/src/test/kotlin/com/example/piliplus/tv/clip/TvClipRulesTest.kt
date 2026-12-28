package com.example.piliplus.tv.clip

import com.example.piliplus.tv.clip.TvClipRules.AV1
import com.example.piliplus.tv.clip.TvClipRules.AVC
import com.example.piliplus.tv.clip.TvClipRules.Choice
import com.example.piliplus.tv.clip.TvClipRules.Codec
import com.example.piliplus.tv.clip.TvClipRules.HEVC
import com.example.piliplus.tv.clip.TvClipRules.Refused
import com.example.piliplus.tv.clip.TvClipRules.Stream
import com.example.piliplus.tv.clip.TvClipHdr.Light
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** What a clip is made with, and what's refused (`M20.16`). */
class TvClipRulesTest {
    private fun codec(
        name: String,
        vararg profiles: Int,
        hardware: Boolean = true,
        size: Boolean = true,
        bits: IntRange? = 1..160_000_000,
        hdrEditing: Boolean = false,
    ) = Codec(name, hardware, profiles.associateWith { 100 + it }, size, 4096, 2304, 120.0, bits, hdrEditing)

    private val decoders = mapOf(
        AVC to listOf(codec("avc.dec", 1, 2, 8)),
        HEVC to listOf(codec("hevc.dec", 1, 2, 0x1000, 0x2000)),
        AV1 to listOf(codec("av1.dec", 1, 2, 0x1000)),
    )
    private val encoders = mapOf(
        AVC to listOf(codec("avc.sw", 1, 8, hardware = false), codec("avc.enc", 1, 2, 8)),
        HEVC to listOf(codec("hevc.enc", 1, 2, 0x1000)),
    )

    private fun choose(
        codecs: String?,
        light: Light = Light.SDR,
        decoders: Map<String, List<Codec>> = this.decoders,
        encoders: Map<String, List<Codec>> = this.encoders,
        bitRate: Int = 3_000_000,
    ): Choice = TvClipRules.choose(
        Stream(codecs, 1920, 1080, 60.0, bitRate, light),
        { decoders[it].orEmpty() },
        { encoders[it].orEmpty() },
    )

    private fun refused(work: () -> Choice): Refused = assertThrows(Refused::class.java) { work() }

    @Test
    fun `SDR becomes H_264, whatever it was`() {
        for ((codecs, source, decoder) in listOf(
            Triple("avc1.640032", AVC, "avc.dec"),
            Triple("hev1.1.6.L150.90", HEVC, "hevc.dec"),
            Triple("av01.0.13M.08.0.110.01.01.01.0", AV1, "av1.dec"),
        )) {
            val c = choose(codecs)
            assertEquals(source, c.source)
            assertEquals(decoder, c.decoder.name)
            // The hardware's, though the list has another first.
            assertEquals("avc.enc", c.encoder.name)
            assertEquals(AVC, c.mime)
            assertEquals(TvClipRules.AVC_HIGH, c.profile)
            assertEquals(108, c.upTo)
        }
        // The encoder's own profile where it has no High.
        val own = choose("avc1.640032", encoders = mapOf(AVC to listOf(codec("avc.enc", 1))))
        assertNull(own.profile)
        assertNull(own.upTo)
    }

    @Test
    fun `a profile has the lowest level that will do, or the encoder's highest`() {
        // H.264 in 1080p60 is 4.2, whatever more the encoder has.
        assertEquals(0x2000, TvClipRules.level(AVC, 0x80000) { it >= 0x2000 })
        // H.265 in 4K60 is 5.1 of the main tier; 0x8000 is 5 of the other one.
        assertEquals(0x10000, TvClipRules.level(HEVC, 0x2000000) { it >= 0x8000 })
        for (mime in listOf(AVC, HEVC)) {
            assertEquals(0x8000, TvClipRules.level(mime, 0x8000) { false })
            assertEquals(0x4000, TvClipRules.level(mime, 0x4000) { it > 0x4000 })
        }
    }

    @Test
    fun `HDR stays HDR in H_265`() {
        val pq = choose("hev1.2.4.L153.90", Light.PQ)
        assertEquals(HEVC, pq.mime)
        assertEquals(TvClipRules.HEVC_MAIN_10_HDR10, pq.profile)
        assertEquals(100 + TvClipRules.HEVC_MAIN_10_HDR10, pq.upTo)
        assertEquals(TvClipRules.HEVC_MAIN_10, choose("hev1.2.4.L153.90", Light.HLG).profile)
        // An encoder with 10 bits that doesn't name HDR10 has the plain one.
        val plain = mapOf(HEVC to listOf(codec("hevc.enc", 1, 2)))
        assertEquals(TvClipRules.HEVC_MAIN_10, choose("hev1.2.4.L153.90", Light.PQ, encoders = plain).profile)
        // HLG where 10 bits are only there as HDR10: that one's level.
        val hdr10 = mapOf(HEVC to listOf(codec("hevc.enc", 1, 0x1000)))
        assertEquals(100 + 0x1000, choose("hev1.2.4.L153.90", Light.HLG, encoders = hdr10).upTo)
        // Two that can: the one that says it's made for HDR.
        val two = mapOf(HEVC to listOf(codec("a", 1, 2), codec("b", 1, 2, hdrEditing = true)))
        assertEquals("b", choose("hev1.2.4.L153.90", Light.HLG, encoders = two).encoder.name)
    }

    @Test
    fun `an HDR one that no encoder takes says so`() {
        val eight = mapOf(HEVC to listOf(codec("hevc.enc", 1)), AVC to encoders.getValue(AVC))
        assertEquals(TvClipRules.HDR_ENCODER, refused { choose("hev1.2.4.L153.90", Light.PQ, encoders = eight) }.why)
        assertEquals(TvClipRules.HDR_ENCODER, refused { choose("hev1.2.4.L153.90", Light.PQ, encoders = emptyMap()) }.why)
    }

    @Test
    fun `of 杜比视界 only Profile 8 has a base that comes out right`() {
        for (codecs in listOf("dvh1.05.06", "dvhe.07.06", "dav1.10.09")) {
            assertEquals(codecs, TvClipRules.DOLBY_VISION, refused { choose(codecs, Light.PQ) }.why)
        }
        val base = choose("dvh1.08.07", Light.HLG)
        assertEquals(HEVC, base.source)
        assertEquals("hevc.dec", base.decoder.name)
        assertEquals(TvClipRules.HEVC_MAIN_10, base.profile)
    }

    @Test
    fun `10 bits that aren't HDR have no H_264`() {
        assertEquals(TvClipRules.TEN_BIT, refused { choose("hev1.2.4.L153.90") }.why)
        assertEquals(TvClipRules.TEN_BIT, refused { choose("av01.0.13M.10") }.why)
        assertEquals(TvClipRules.DECODER, refused { choose("avc1.6e0032") }.why)
    }

    @Test
    fun `what the device has no decoder for`() {
        assertEquals(TvClipRules.DECODER, refused { choose("vp09.00.50.08") }.why)
        assertEquals(TvClipRules.DECODER, refused { choose(null) }.why)
        assertEquals(TvClipRules.DECODER, refused { choose("av01.0.13M.08", decoders = decoders - AV1) }.why)
        val small = mapOf(AVC to listOf(codec("avc.dec", 8, size = false)))
        assertEquals(TvClipRules.DECODER, refused { choose("avc1.640032", decoders = small) }.why)
        val eight = mapOf(HEVC to listOf(codec("hevc.dec", 1)))
        assertEquals(TvClipRules.DECODER, refused { choose("hev1.2.4.L153.90", Light.PQ, decoders = eight) }.why)
    }

    @Test
    fun `a size over the encoder's names the largest`() {
        val small = mapOf(AVC to listOf(codec("avc.enc", 8, size = false)))
        val e = refused { choose("avc1.640032", encoders = small) }
        assertEquals(TvClipRules.SIZE, e.why)
        assertEquals(mapOf("maxWidth" to 4096, "maxHeight" to 2304, "codec" to "H.264"), e.facts)
        assertEquals(TvClipRules.ENCODER, refused { choose("avc1.640032", encoders = emptyMap()) }.why)
        // A software one that takes it, where the hardware's doesn't.
        val both = mapOf(AVC to small.getValue(AVC) + codec("avc.sw", 8, hardware = false))
        assertEquals("avc.sw", choose("avc1.640032", encoders = both).encoder.name)
    }

    @Test
    fun `the bit rate goes by size, frame rate and codec`() {
        fun mbps(w: Int, h: Int, fps: Double, hevc: Boolean = false, source: Int = 0, takes: IntRange? = null) =
            TvClipRules.bitRate(w, h, fps, hevc, source, takes) / 1e6
        assertEquals(12.0, mbps(1920, 1080, 60.0), 0.01)
        assertEquals(8.49, mbps(1920, 1080, 30.0), 0.01)
        assertEquals(33.94, mbps(3840, 2160, 60.0), 0.01)
        assertEquals(27.15, mbps(3840, 2160, 60.0, hevc = true), 0.01)
        assertEquals(6.53, mbps(1280, 720, 60.0), 0.01)
        // On its side it's the same.
        assertEquals(12.0, mbps(1080, 1920, 60.0), 0.01)
        // An unknown frame rate counts as 30.
        assertEquals(8.49, mbps(1920, 1080, 0.0), 0.01)
        // Half as much again as a stream of many bits, and what the encoder takes.
        assertEquals(30.0, mbps(1920, 1080, 60.0, source = 20_000_000), 0.01)
        assertEquals(20.0, mbps(3840, 2160, 60.0, takes = 1..20_000_000), 0.01)
        assertEquals(2147.48, mbps(1920, 1080, 60.0, source = Int.MAX_VALUE), 0.01)
    }

    @Test
    fun `a codec is asked for no more than it declares`() {
        assertEquals(120, TvClipRules.operatingRate(120.9))
        assertEquals(1000, TvClipRules.operatingRate(4000.0))
        assertNull(TvClipRules.operatingRate(null))
        assertNull(TvClipRules.operatingRate(0.0))
    }

    @Test
    fun `the clip has to fit twice`() {
        // 10 s at 12 Mbit/s with its sound: 15.24 MB.
        assertEquals(15_240_000L, TvClipRules.bytes(12_000_000, 10_000))
        assertTrue(TvClipRules.fits(65L shl 20, 12_000_000, 10_000))
        assertFalse(TvClipRules.fits(60L shl 20, 12_000_000, 10_000))
    }
}
