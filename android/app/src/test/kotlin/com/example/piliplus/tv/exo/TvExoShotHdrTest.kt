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
        hlg: Boolean = false,
        part: Int = 1,
        strip: Int = TvExoShotHdr.STRIP,
    ): Made {
        val height = frame.size / width
        val hdr = TvExoShotHdr(hlg, part)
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
        for (hlg in listOf(false, true)) {
            val made = make(IntArray(1024, ::grey), hlg = hlg)
            near(if (hlg) 1000 / 203.0 else 10000 / 203.0, made.peak, 0.001)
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

    /** An Android 16 phone's own SDR picture of a frame up to 10,000 nits: the shares it kept of the light. */
    @Test
    fun theCurveIsTheScreens() {
        val measured = mapOf(1.5 to 1.0, 3.0 to 0.985, 14.0 to 0.925, 27.0 to 0.88, 42.0 to 0.82, 62.0 to 0.76, 87.0 to 0.69, 125.0 to 0.61, 175.0 to 0.52)
        val made = make(IntArray(1024, ::grey))
        for ((nits, share) in measured) {
            val i = code(nits)
            near(share, made.light(i)[0] / (TvExoShotHdr.pq(i / 1023.0)), 0.05, "$nits nits")
        }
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
        for (hlg in listOf(false, true)) {
            // A colored picture's, most of them within P3, up to HDR's most.
            val frame = IntArray(40_000) {
                val base = random.nextInt(300, 1024)
                pixel(base, (base - random.nextInt(120)), (base - random.nextInt(160)))
            }
            val made = make(frame, 200, hlg)
            var checked = 0
            for (i in frame.indices) {
                val own = light(frame[i], hlg)
                if (own.max() < 10 / 203.0 || own.min() < 0) continue
                checked++
                // Half a step of 8 bits: more for the weaker colors.
                for ((a, b) in own.zip(made.lit(i))) assertEquals("$own ${made.lit(i)}", a, b, 0.03 * own.max())
                near(own.max(), made.lit(i).max(), 0.045)
            }
            assertTrue("$checked", checked > 20_000)
        }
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
        for (hlg in listOf(false, true)) for (outside in colors) {
            val own = light(outside, hlg)
            assertTrue(own.min() < 0)
            val lit = make(intArrayOf(outside, grey(1023)), hlg = hlg).lit(0)
            val grey = own.zip(LUMINANCE) { a, b -> a * b }.sum()
            near(grey, lit.zip(LUMINANCE) { a, b -> a * b }.sum(), 0.03)
            // On the line from the grey to the color, as far as 0 lets it.
            val keep = grey / (grey - own.min())
            for ((a, b) in own.zip(lit)) assertEquals(grey + (a - grey) * keep, b, 0.03 * own.max())
        }
    }

    /** HLG's dark tones, where its own factor changes most. */
    @Test
    fun darkHlgIsAsDarkAsItShouldBe() {
        val made = make(IntArray(1024, ::grey), hlg = true)
        for (code in 60..500) assertEquals("$code", light(grey(code), true)[0], made.lit(code)[0], 0.005)
        near(light(grey(150), true)[0], made.lit(150)[0], 0.15)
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
        // Up to 1000 nits, a third of it over 700.
        val frame = IntArray(100 * 100) { grey(code(if (it % 3 == 0) 700 + it * 0.03 else 5 + it * 0.05)) }
        val without = make(frame, 100)
        for (i in 0 until 50) frame[i * 173] = grey(1023)
        val with = make(frame, 100)
        near(1000 / 203.0, without.peak, 0.01)
        near(10000 / 203.0, with.peak, 0.001)
        near(without.full, with.full, 0.01)
        assertTrue("${with.full}", with.full in 4.5..without.peak)
    }

    /** Three in a hundred pixels may be brighter than [Made.full], wherever they are, the dark ones counted too. */
    @Test
    fun theWholeGainGoesByTheLightThatThreeInAHundredAreOver() {
        for (dark in listOf(0, 500)) for ((over, nits) in listOf(29 to 800.0, 30 to 800.0, 31 to 4000.0, 1000 to 4000.0)) {
            // As many of 800 nits as makes 500 bright ones, or none.
            val frame = IntArray(1000) {
                val i = it * 7 % 1000
                grey(code(if (i < over) 4000.0 else if (i >= 1000 - dark) 1.0 else 800.0))
            }
            near(nits / 203, make(frame, 40).full, 0.01, "$over over, $dark dark")
        }
        // Colors, by the strongest of the three in P3.
        val random = Random(3)
        for (hlg in listOf(false, true)) {
            val frame = IntArray(20_000) {
                val base = random.nextInt(500, 1024)
                pixel(base - random.nextInt(60), base - random.nextInt(60), base)
            }
            val lights = frame.map { light(it, hlg) }
            assertTrue(lights.all { it.min() >= 0 })
            near(lights.map { it.max() }.sorted()[20_000 * 97 / 100 - 1], make(frame, 200, hlg).full, 0.004)
        }
    }

    /** `Gainmap` takes nothing under 1, and over the peak there's no light to wait for. */
    @Test
    fun theWholeGainStaysWithinItsBounds() {
        // Flat ones, dark to PQ's and HLG's end, one for each color and grey.
        for (hlg in listOf(false, true)) for (code in 0..1023) {
            for (flat in listOf(grey(code), pixel(code, 0, 0), pixel(0, code, 0), pixel(0, 0, code), pixel(code, code / 2, code / 2))) {
                val made = make(IntArray(4) { flat }, 2, hlg)
                assertTrue("$hlg $code ${made.full}", made.full >= 1 && made.full <= made.peak)
                assertEquals("$hlg $code", made.peak > 1, made.full > 1)
                // All of it is the brightest.
                if (made.peak > 1) near(made.peak, made.full, 0.003)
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
