package com.example.piliplus.tv.exo

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs
import kotlin.math.pow
import kotlin.random.Random

/**
 * `M20.20`: the SDR picture and the gain of [TvExoShotHdr], against light
 * worked out here by the standards' own figures, in doubles and with no table.
 */
class TvExoShotHdrTest {
    private class Made(val width: Int, val sdr: IntArray, val gain: IntArray, val peak: Double, val full: Double) {
        /** The SDR picture's light at [i], 1 being its white. */
        fun light(i: Int) = List(3) { linear(sdr[i] shr (16 - 8 * it) and 255) }

        /** What the gain map makes of it, as Android's `Gainmap` says. */
        fun lit(i: Int, part: Int = 1): List<Double> {
            val x = i % width / part
            val code = gain[i / width / part * ((width + part - 1) / part) + x] and 255
            return light(i).map { it * peak.pow(code / 255.0) }
        }
    }

    private fun make(
        frame: IntArray,
        width: Int = frame.size,
        part: Int = 1,
        hlg: Boolean = false,
        strip: Int = TvExoShotHdr.STRIP,
    ): Made {
        val height = frame.size / width
        val hdr = TvExoShotHdr(part, hlg = hlg)
        val sdr = IntArray(frame.size)
        val wide = hdr.parts(width)
        val gain = IntArray(wide * hdr.parts(height))
        hdr.draw(width, height, object : TvExoShotHdr.Strips {
            override fun read(y: Int, rows: Int, pixels: IntArray) {
                // What a strip has left over from the one before must not matter.
                pixels.fill(-1)
                frame.copyInto(pixels, 0, y * width, (y + rows) * width)
            }

            override fun write(y: Int, rows: Int, pixels: IntArray, gain2: IntArray) {
                pixels.copyInto(sdr, y * width, 0, rows * width)
                gain2.copyInto(gain, y / part * wide, 0, hdr.parts(rows) * wide)
            }
        }, strip)
        return Made(width, sdr, gain, hdr.peak.toDouble(), hdr.full.toDouble())
    }

    private fun pixel(red: Int, green: Int, blue: Int) = 3 shl 30 or (blue shl 20) or (green shl 10) or red

    private fun grey(code: Int) = pixel(code, code, code)

    /** The 10-bit PQ code nearest [nits]. */
    private fun code(nits: Double) = (0..1023).minBy { abs(TvExoShotHdr.pq(it / 1023.0) * 203 - nits) }

    /** The 10-bit HLG code nearest [nits] at BT.2100's 1000-nit system gamma 1.2. */
    private fun hlgCode(nits: Double) = (0..1023).minBy {
        val scene = TvExoShotHdr.hlg(it / 1023.0)
        abs(scene * TvExoShotHdr.system(scene) * 203 - nits)
    }

    /** [pixel]'s light in Display P3's colors, some under 0, with 203 nits as 1. */
    private fun light(pixel: Int, hlg: Boolean = false): List<Double> {
        val signal = List(3) { (pixel shr (10 * it) and 1023) / 1023.0 }
        val bt2020 = if (hlg) {
            val scene = signal.map(TvExoShotHdr::hlg)
            val system = TvExoShotHdr.system(0.2627 * scene[0] + 0.6780 * scene[1] + 0.0593 * scene[2])
            scene.map { it * system }
        } else {
            signal.map(TvExoShotHdr::pq)
        }
        return P3.map { row -> row.zip(bt2020) { a, b -> a * b }.sum() }
    }

    private fun near(expected: Double, actual: Double, share: Double, what: String = "") =
        assertEquals(what, expected, actual, abs(expected) * share)

    @Test
    fun pqAndHlgSignalsAreTheLightTheirStandardsSay() {
        // BT.2100 and BT.2408's table 1.
        for ((signal, nits) in listOf(0.0 to 0.0, 0.5081 to 100.0, 0.5807 to 203.0, 0.7518 to 1000.0, 0.9026 to 4000.0, 1.0 to 10000.0)) {
            near(nits, TvExoShotHdr.pq(signal) * 203, 0.002, "PQ $signal")
        }
        for ((signal, nits) in listOf(0.0 to 0.0, 0.38 to 26.0, 0.75 to 203.0, 1.0 to 1000.0)) {
            val scene = TvExoShotHdr.hlg(signal)
            near(nits, scene * TvExoShotHdr.system(scene) * 203, 0.02, "HLG $signal")
        }
        // Both halves of HLG's curve meet.
        near(TvExoShotHdr.hlg(0.5), TvExoShotHdr.hlg(0.500001), 1e-4)
    }

    @Test
    fun greyStaysGreyAndTheBrightestIsWhite() {
        for ((hlg, nits) in listOf(false to 10000.0, true to 1000.0)) {
            val made = make(IntArray(1024, ::grey), hlg = hlg)
            near(nits / 203.0, made.peak, 0.002, "hlg=$hlg")
            var last = 0
            for (pixel in made.sdr) {
                val (red, green, blue) = List(3) { pixel shr (8 * it) and 255 }
                assertEquals(255, pixel ushr 24)
                assertTrue("$red $green $blue", red == green && green == blue && red >= last)
                last = red
            }
            assertEquals(0, made.sdr[0] and 255)
            assertEquals(255, last)
            // The gain too, from none to the most.
            for (point in made.gain) assertEquals((0xFF shl 24) or ((point and 255) * 0x010101), point)
            assertEquals(listOf(0, 255), listOf(made.gain.first() and 255, made.gain.last() and 255))
        }
    }

    /**
     * `Knee(0.75)` on a 10,000-nit ramp: 1:1 with zero gain up to 152 nits,
     * then a C¹-smooth strictly monotonic rational roll-off to white at peak.
     */
    @Test
    fun theCurveIsTheScreens() {
        val made = make(IntArray(1024, ::grey))
        // <= 152 nits stays 1:1 (within 8-bit sRGB quantization) with exact 0 gain.
        for (nits in listOf(1.5, 3.0, 14.0, 27.0, 42.0, 62.0, 87.0, 125.0, 150.0)) {
            val i = code(nits)
            val expected = TvExoShotHdr.pq(i / 1023.0)
            assertTrue("$nits nits pq=${expected * 203}", expected <= 0.75)
            assertEquals("$nits nits", expected, made.light(i)[0], 0.0045)
            assertEquals("$nits nits gain", 0, made.gain[i] and 255)
        }
        // Above 152 nits, follows Knee(0.75) to 1.0 at peak.
        val above = listOf(203.0 to 0.875, 406.0 to 0.958, 1000.0 to 0.986, 10000.0 to 1.0)
        val peak = 10000.0 / 203.0
        val p = peak - 0.75
        val white = 0.25 / (p * p)
        for ((nits, approx) in above) {
            val i = code(nits)
            val x = TvExoShotHdr.pq(i / 1023.0)
            val t = x - 0.75
            val expected = 0.75 + 0.25 * t * (1.0 + t * white) / (0.25 + t)
            near(approx, expected, 0.005, "$nits nits formula")
            assertEquals("$nits nits", expected, made.light(i)[0], 0.006)
        }
        // Strictly monotonic in linear output above the knee (up to 8-bit quantization)
        // and non-decreasing everywhere.
        val kneeCode = code(152.25)
        for (i in 1..1023) assertTrue("$i", made.light(i)[0] >= made.light(i - 1)[0])
        assertTrue(made.light(code(203.0))[0] > made.light(kneeCode)[0])
        assertTrue(made.light(code(406.0))[0] > made.light(code(203.0))[0])
        assertTrue(made.light(code(1000.0))[0] > made.light(code(406.0))[0])
        assertTrue(made.light(1023)[0] > made.light(code(1000.0))[0])
        // C¹ continuity across the knee (0.75): left and right slopes at ±3 PQ codes both ~1.0.
        val below = kneeCode - 3
        val right = kneeCode + 3
        val leftSlope = (made.light(kneeCode)[0] - made.light(below)[0]) /
            (TvExoShotHdr.pq(kneeCode / 1023.0) - TvExoShotHdr.pq(below / 1023.0))
        val rightSlope = (made.light(right)[0] - made.light(kneeCode)[0]) /
            (TvExoShotHdr.pq(right / 1023.0) - TvExoShotHdr.pq(kneeCode / 1023.0))
        assertEquals("left slope", 1.0, leftSlope, 0.08)
        assertEquals("right slope", leftSlope, rightSlope, 0.05)
    }

    /** HLG uses the same `Knee(0.75)` curve on BT.2100 1000-nit display light. */
    @Test
    fun hlgFollowsKneeWithZeroGainBelowKneeAndCapsFullAtFour() {
        val ramp = IntArray(1024, ::grey)
        val made = make(ramp, hlg = true)
        val peak = 1000.0 / 203.0
        near(peak, made.peak, 0.002)
        // <= 152 nits stays 1:1 with exact zero gain.
        for (nits in listOf(1.5, 14.0, 26.0, 62.0, 100.0, 150.0)) {
            val i = hlgCode(nits)
            val scene = TvExoShotHdr.hlg(i / 1023.0)
            val expected = scene * TvExoShotHdr.system(scene)
            assertTrue("$nits nits hlg=${expected * 203}", expected <= 0.75)
            assertEquals("$nits nits", expected, made.light(i)[0], 0.0045)
            assertEquals("$nits nits gain", 0, made.gain[i] and 255)
        }
        // Above 152 nits rolls off smoothly to 1.0 at peak.
        val p = made.peak - 0.75
        val white = 0.25 / (p * p)
        for (nits in listOf(203.0, 406.0, 700.0, 1000.0)) {
            val i = hlgCode(nits)
            val scene = TvExoShotHdr.hlg(i / 1023.0)
            val x = scene * TvExoShotHdr.system(scene)
            val t = x - 0.75
            val expected = 0.75 + 0.25 * t * (1.0 + t * white) / (0.25 + t)
            assertEquals("$nits nits", expected, made.light(i)[0], 0.006)
        }
        // Over 3% at 1000 nits (4.926x) caps full at MOST = 4.0 while keeping peak.
        val bright = IntArray(1000) { grey(if (it < 40) 1023 else hlgCode(200.0)) }
        val capped = make(bright, 40, hlg = true)
        near(peak, capped.peak, 0.002)
        assertEquals(4.0, capped.full, 0.0)
    }

    /** HLG's SDR picture times its gain matches BT.2100 display light, and strips leave no seam. */
    @Test
    fun hlgSdrPictureTimesTheGainIsTheLightAgain() {
        val random = Random(22)
        val frame = IntArray(40_000) {
            val base = random.nextInt(300, 1024)
            pixel(base, (base - random.nextInt(120)), (base - random.nextInt(160)))
        }
        val made = make(frame, 200, hlg = true)
        var checked = 0
        for (i in frame.indices) {
            val own = light(frame[i], hlg = true)
            if (own.max() < 10 / 203.0 || own.min() < 0) continue
            checked++
            for ((a, b) in own.zip(made.lit(i))) assertEquals("$own ${made.lit(i)}", a, b, 0.03 * own.max())
            near(own.max(), made.lit(i).max(), 0.045)
        }
        assertTrue("$checked", checked > 20_000)
        // Smallest non-zero blue code stays inside SYSTEM table bounds, and strips have no seam.
        val small = IntArray(37 * 65) { if (it == 0) pixel(0, 0, 1) else random.nextInt() }
        val whole = make(small, 37, hlg = true, strip = 128)
        val striped = make(small, 37, hlg = true, strip = 32)
        assertArrayEquals(whole.sdr, striped.sdr)
        assertArrayEquals(whole.gain, striped.gain)
        assertEquals(whole.full, striped.full, 0.0)
    }

    /** Default `TvExoShotHdr(part)` and explicit `hlg = false` produce bit-for-bit identical PQ output. */
    @Test
    fun pqDefaultAndExplicitHlgFalseAreIdentical() {
        val random = Random(2020)
        val frame = IntArray(64 * 32) {
            when {
                it == 0 -> grey(code(100.0))
                it == 1 -> grey(code(150.0))
                it == 2 -> grey(code(203.0))
                it == 3 -> grey(code(1000.0))
                it == 4 -> grey(1023)
                else -> pixel(random.nextInt(1024), random.nextInt(1024), random.nextInt(1024))
            }
        }
        val a = make(frame, 64)
        val b = make(frame, 64, hlg = false)
        assertArrayEquals(a.sdr, b.sdr)
        assertArrayEquals(a.gain, b.gain)
        assertEquals(a.peak, b.peak, 0.0)
        assertEquals(a.full, b.full, 0.0)
    }

    /** Nothing over SDR's white: the light as it is, and no gain. */
    @Test
    fun aDarkFrameStaysAsItIs() {
        val codes = 0..code(200.0)
        val made = make(IntArray(codes.last + 1, ::grey))
        assertEquals(1.0, made.peak, 0.0)
        for (i in codes) assertEquals(TvExoShotHdr.pq(i / 1023.0), made.light(i)[0], 0.0045)
        assertTrue(made.gain.all { it == 0xFF shl 24 })
    }

    @Test
    fun theSdrPictureTimesTheGainIsTheLightAgain() {
        val random = Random(20)
        // A colored picture's, most of them within P3, up to HDR's most.
        val frame = IntArray(40_000) {
            val base = random.nextInt(300, 1024)
            pixel(base, (base - random.nextInt(120)), (base - random.nextInt(160)))
        }
        val made = make(frame, 200)
        var checked = 0
        for (i in frame.indices) {
            val own = light(frame[i])
            if (own.max() < 10 / 203.0 || own.min() < 0) continue
            checked++
            // Half a step of 8 bits: more for the weaker colors.
            for ((a, b) in own.zip(made.lit(i))) assertEquals("$own ${made.lit(i)}", a, b, 0.03 * own.max())
            near(own.max(), made.lit(i).max(), 0.045)
        }
        assertTrue("$checked", checked > 20_000)
    }

    /** The one factor for all three colors: their shares are the light's. */
    @Test
    fun theHueStays() {
        val orange = pixel(code(3000.0), code(900.0), code(200.0))
        for (rest in listOf(0, grey(1023))) {
            val made = make(intArrayOf(orange, rest))
            val own = light(orange)
            val shown = made.light(0)
            for (c in 0..2) assertEquals(own[c] / own.max(), shown[c] / shown.max(), 0.006)
        }
    }

    /**
     * BT.2020's own green has less than no red in P3. Cut off at 0 it would
     * be another hue: it's paler instead, as bright as it was.
     */
    @Test
    fun aColorOutsideP3GoesPalerAndNotToAnotherHue() {
        val colors = listOf(pixel(0, 700, 0), pixel(700, 0, 0), pixel(0, 0, 700), pixel(0, 700, 600), pixel(300, 760, 200))
        for (outside in colors) {
            val own = light(outside)
            assertTrue(own.min() < 0)
            val lit = make(intArrayOf(outside, grey(1023))).lit(0)
            val grey = own.zip(LUMINANCE) { a, b -> a * b }.sum()
            near(grey, lit.zip(LUMINANCE) { a, b -> a * b }.sum(), 0.03)
            // On the line from the grey to the color, as far as 0 lets it.
            val keep = grey / (grey - own.min())
            for ((a, b) in own.zip(lit)) assertEquals(grey + (a - grey) * keep, b, 0.03 * own.max())
        }
    }

    /** The strongest light counts wherever it is, once, by P3's red too. */
    @Test
    fun thePeakIsTheStrongestLightOfTheWholeFrame() {
        val frame = IntArray(64 * 70) { grey(500) }
        frame[64 * 69 + 63] = pixel(800, 700, 700)
        near(light(frame.last()).max(), make(frame, 64).peak, 0.0005)
        frame[3] = pixel(790, 0, 0)
        val red = light(frame[3])
        val luminance = red.zip(LUMINANCE) { a, b -> a * b }.sum()
        val pale = luminance + (red.max() - luminance) * luminance / (luminance - red.min())
        near(maxOf(pale, light(frame.last()).max()), make(frame, 64).peak, 0.0005)
    }

    /** In a gallery, by [Made.full]: a few points at PQ's end don't make the rest dim. */
    @Test
    fun aFewVeryBrightPointsChangeLittleOfTheRest() {
        // Up to 600 nits (below MOST = 4x), a third of it over 500.
        val frame = IntArray(100 * 100) { grey(code(if (it % 3 == 0) 500 + it * 0.01 else 5 + it * 0.04)) }
        val without = make(frame, 100)
        for (i in 0 until 10) frame[i * 997] = grey(1023)
        val with = make(frame, 100)
        near(600 / 203.0, without.peak, 0.01)
        near(10000 / 203.0, with.peak, 0.001)
        assertTrue("${without.full}", without.full < 4.0)
        assertTrue("${with.full}", with.full <= 4.0)
        near(without.full, with.full, 0.01)
        assertTrue("${with.full}", with.full in 2.4..without.peak)
    }

    /** Three in a hundred pixels may be brighter than [Made.full], capped at 4x, the dark ones counted too. */
    @Test
    fun theWholeGainGoesByTheLightThatThreeInAHundredAreOver() {
        for (dark in listOf(0, 500)) for ((over, nits) in listOf(29 to 500.0, 30 to 500.0, 31 to 750.0, 1000 to 750.0)) {
            // As many of 500 nits as makes 500 bright ones, or none.
            val frame = IntArray(1000) {
                val i = it * 7 % 1000
                grey(code(if (i < over) 750.0 else if (i >= 1000 - dark) 1.0 else 500.0))
            }
            near(nits / 203, make(frame, 40).full, 0.01, "$over over, $dark dark")
        }
        // Over 3% at 4000 nits caps full at MOST (4.0).
        for (dark in listOf(0, 500)) {
            val capped = IntArray(1000) {
                val i = it * 7 % 1000
                grey(code(if (i < 31) 4000.0 else if (i >= 1000 - dark) 1.0 else 500.0))
            }
            assertEquals("capped $dark dark", 4.0, make(capped, 40).full, 0.0)
        }
        // Colors below MOST (peak < 4.0 * 203 nits), by the strongest of the three in P3.
        // Keep base below 580 nits so even pure BT.2020 red (1.344× in P3) stays under 4.0.
        val random = Random(3)
        val upper = code(580.0)
        val frame = IntArray(20_000) {
            val base = random.nextInt(500, upper)
            pixel(base - random.nextInt(60), base - random.nextInt(60), base)
        }
        val lights = frame.map(::light)
        assertTrue(lights.all { it.min() >= 0 && it.max() < 4.0 })
        near(lights.map { it.max() }.sorted()[20_000 * 97 / 100 - 1], make(frame, 200).full, 0.004)
    }

    /** `Gainmap` takes nothing under 1, and over [min(peak, 4.0)] there's no need to wait. */
    @Test
    fun theWholeGainStaysWithinItsBounds() {
        // Flat ones, dark to PQ's end, one for each color and grey.
        for (code in 0..1023) {
            for (flat in listOf(grey(code), pixel(code, 0, 0), pixel(0, code, 0), pixel(0, 0, code), pixel(code, code / 2, code / 2))) {
                val made = make(IntArray(4) { flat }, 2)
                assertTrue("$code ${made.full}", made.full >= 1 && made.full <= made.peak)
                assertEquals("$code", made.peak > 1, made.full > 1)
                // All of it is the brightest, capped at MOST = 4.0.
                if (made.peak > 4.0) {
                    assertEquals("$code", 4.0, made.full, 0.0)
                } else if (made.peak > 1) {
                    near(made.peak, made.full, 0.003)
                }
            }
        }
        // Dark all over, and dark with a few lights: the least that isn't a jump.
        val frame = IntArray(1000) { grey(code(0.05 * it)) }
        assertEquals(1.0, make(frame, 40).full, 0.0)
        for (i in 0 until 20) frame[i * 50] = grey(code(3000.0))
        assertEquals(2.0, make(frame, 40).full, 0.0)
        // One a little over SDR's white has no more to give than that.
        frame.fill(0)
        frame[7] = grey(code(250.0))
        val dim = make(frame, 40)
        assertEquals(dim.peak, dim.full, 0.0)
        near(250 / 203.0, dim.full, 0.01)
    }

    @Test
    fun theStripsLeaveNoSeam() {
        val random = Random(7)
        for ((width, height) in listOf(64 to 96, 37 to 65, 5 to 1, 1 to 33)) {
            val frame = IntArray(width * height) { random.nextInt() }
            for (part in 1..2) {
                val whole = make(frame, width, part = part, strip = 128)
                for (strip in listOf(2, 32, 34)) {
                    val made = make(frame, width, part = part, strip = strip)
                    assertArrayEquals("$width x $height by $strip", whole.sdr, made.sdr)
                    assertArrayEquals("$width x $height by $strip, $part", whole.gain, made.gain)
                    assertEquals("$width x $height by $strip", whole.full, made.full, 0.0)
                }
            }
        }
    }

    /** Over 4K, one point for four pixels: their light together. */
    @Test
    fun aPointOfTheGainCanBeForFourPixels() {
        val white = grey(1023)
        val dim = grey(code(100.0))
        // The last column and row have a point of their own.
        val made = make(intArrayOf(white, white, dim, white, white, dim, dim, 0, dim), 3, part = 2)
        assertEquals(4, made.gain.size)
        near(10000 / 203.0, made.lit(0, 2)[0], 0.02)
        for (i in listOf(2, 5, 6, 8)) near(TvExoShotHdr.pq(code(100.0) / 1023.0), made.lit(i, 2)[0], 0.03, "$i")
        val two = make(intArrayOf(white, dim, white, dim), 2, part = 2)
        near(
            List(4) { TvExoShotHdr.pq((if (it % 2 == 0) 1023 else code(100.0)) / 1023.0) }.sum(),
            List(4) { two.lit(it, 2)[0] }.sum(), 0.02,
        )
    }

    private companion object {
        /** From BT.2020's colors to P3's (both D65), from their chromaticities. */
        val P3 = listOf(
            listOf(1.343578, -0.282180, -0.061399),
            listOf(-0.065297, 1.075788, -0.010490),
            listOf(0.002822, -0.019598, 1.016777),
        )

        /** Of P3's three. */
        val LUMINANCE = listOf(0.228975, 0.691739, 0.079287)

        fun linear(code: Int) = (code / 255.0).let { if (it <= 0.04045) it / 12.92 else ((it + 0.055) / 1.055).pow(2.4) }
    }
}
