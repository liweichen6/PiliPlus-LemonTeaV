package com.example.piliplus.tv.exo

import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * What 截图 makes of an HDR frame (`M20.20`): an SDR picture, and the gain by
 * which it becomes the frame's light again, the two halves of an Ultra HDR
 * JPEG. Numbers only, for the JVM tests; [TvExoShot.Phone] has the bitmaps.
 *
 * Light is counted in SDR's white, 203 nits (BT.2408, and Android's own
 * figure). A frame's pixel has 10 bits each of red, green and blue from the
 * lowest bit up, by PQ or [hlg], in BT.2020's colors.
 *
 * The curve is a C¹-smooth knee on the strongest of a pixel's three colors:
 * 1:1 up to [KNEE] (152 nits), then a rational roll-off
 * `KNEE + SPAN * t * (1 + t * white) / (SPAN + t)` (where `t = x - KNEE`,
 * `SPAN = 1 - KNEE`, `white = SPAN / (peak - KNEE)²`) to `1.0` at [peak].
 * Replaced Reinhard (`x (1 + x / peak²) / (1 + x)`) on 2026-12-27 after
 * `<phone>` and `<phone-2>` gallery measurements: Reinhard darkened every
 * SDR midtone (up to ~48% at 175 nits on a 10,000-nit frame), while the knee
 * keeps SDR tones at 1:1 with exact zero gain below [KNEE]. All three colors
 * get the same factor, so the hue stays, and that factor is all the gain has
 * to hold. The frame's [peak] becomes white, and a frame with nothing over
 * SDR's white stays as it is.
 *
 * One frame each, on one thread: [draw] looks at the whole frame first. The
 * gain has one point for [part] by [part] pixels.
 */
class TvExoShotHdr(private val part: Int = 1, private val hlg: Boolean = false) {
    /** The frame and its two pictures, a few rows at a time. */
    interface Strips {
        /** Rows [y] to [y] + [rows] of the frame. */
        fun read(y: Int, rows: Int, pixels: IntArray)

        /**
         * The SDR picture's same rows, as `ARGB_8888` in Display P3's colors,
         * and the gain's for them, grey, from its row [y] / [part].
         */
        fun write(y: Int, rows: Int, pixels: IntArray, gain: IntArray)
    }

    /** The frame's strongest light, at least 1. */
    var peak = 1f
        private set

    /** The first look's pixels over SDR's white, by [steps] of their light. */
    private val counts = IntArray(DOUBLINGS * 256)
    private var cut = 0

    /**
     * How many times SDR's white a screen has to give to show the whole gain
     * (`Gainmap.displayRatioForFullHdr`). One that gives less leaves out a part
     * of it all over the picture, so by the [peak] a few points at PQ's end
     * halved the light of the rest. It's the light that only [CUT] in a hundred
     * pixels are over: those a weaker screen cuts off. It's no less than
     * [LEAST], as Android raises a screen's light from 1 up and the picture's
     * should come with it, capped at [MOST] so galleries show the full
     * midtone boost within typical phone headroom (replaced uncapped 97th
     * percentile on 2026-12-27), and never over the [peak].
     */
    val full by lazy(LazyThreadSafetyMode.NONE) {
        var step = counts.size
        var over = 0
        while (step > 0 && over <= cut) over += counts[--step]
        min(peak, min(MOST, max(LEAST, value(step).toFloat())))
    }

    private val linear = if (hlg) HLG else PQ
    private val gains by lazy(LazyThreadSafetyMode.NONE) { gainCodes(peak) }

    /** The gain's size for one of the picture's: the last point may have fewer pixels. */
    fun parts(size: Int) = (size + part - 1) / part

    /**
     * The whole frame, [strip] rows at a time, a multiple of [part]. Twice:
     * the curve needs the peak before the first pixel.
     */
    fun draw(width: Int, height: Int, strips: Strips, strip: Int = STRIP) {
        val pixels = IntArray(width * strip)
        val gain = IntArray(parts(width) * parts(strip))
        cut = width * height * CUT / 100
        for (y in 0 until height step strip) {
            val rows = min(strip, height - y)
            strips.read(y, rows, pixels)
            look(pixels, width * rows)
        }
        for (y in 0 until height step strip) {
            val rows = min(strip, height - y)
            strips.read(y, rows, pixels)
            tone(pixels, width, rows, gain)
            strips.write(y, rows, pixels, gain)
        }
    }

    private fun look(pixels: IntArray, count: Int) {
        val most = if (hlg) HLG_MOST else PQ_MOST
        for (i in 0 until count) {
            val pixel = pixels[i]
            val code = max(pixel and 1023, max(pixel ushr 10 and 1023, pixel ushr 20 and 1023))
            // Most pixels can't be over SDR's white.
            if (most[code] > 1) {
                light(pixel) { red, green, blue ->
                    val strongest = max(red, max(green, blue))
                    if (strongest > 1) counts[steps(strongest)]++
                    peak = max(peak, strongest)
                }
            }
        }
    }

    /** [pixels] become the SDR picture's, and [gain] theirs. */
    private fun tone(pixels: IntArray, width: Int, rows: Int, gain: IntArray) {
        val wide = parts(width)
        val lit = FloatArray(wide)
        val shown = FloatArray(wide)
        val p = peak - KNEE
        val white = SPAN / (p * p)
        val gains = gains
        for (y in 0 until rows) {
            for (x in 0 until width) {
                val i = y * width + x
                light(pixels[i]) { red, green, blue ->
                    val strongest = max(red, max(green, blue))
                    val factor = if (strongest <= KNEE || peak <= 1f) {
                        1f
                    } else {
                        val t = strongest - KNEE
                        (KNEE + SPAN * t * (1f + t * white) / (SPAN + t)) / strongest
                    }
                    pixels[i] = OPAQUE or (srgb(red * factor) shl 16) or
                        (srgb(green * factor) shl 8) or srgb(blue * factor)
                    lit[x / part] += strongest
                    shown[x / part] += strongest * factor
                }
            }
            if ((y + 1) % part == 0 || y == rows - 1) {
                for (x in 0 until wide) {
                    val ratio = if (shown[x] > 0) max(1f, lit[x] / shown[x]) else 1f
                    val code = if (ratio <= 1f) 0 else gains[min(steps(ratio), gains.size - 1)].toInt() and 255
                    gain[y / part * wide + x] = OPAQUE or (code * 0x010101)
                    lit[x] = 0f
                    shown[x] = 0f
                }
            }
        }
    }

    /**
     * [pixel]'s light in Display P3's colors, none under 0: a color outside
     * P3 goes toward the grey of its own luminance until it's inside, where
     * a cut would change its hue. Inline, for its 8 million calls.
     */
    private inline fun light(pixel: Int, use: (red: Float, green: Float, blue: Float) -> Unit) {
        var r = linear[pixel and 1023]
        var g = linear[pixel ushr 10 and 1023]
        var b = linear[pixel ushr 20 and 1023]
        var luminance = 0.2627002f * r + 0.6779981f * g + 0.0593017f * b
        if (hlg) {
            val system = SYSTEM[min(max(steps(luminance) + SYSTEM_FROM, 0), SYSTEM.size - 1)]
            r *= system
            g *= system
            b *= system
            luminance *= system
        }
        var red = 1.3435783f * r - 0.2821797f * g - 0.0613986f * b
        var green = -0.0652975f * r + 1.0757880f * g - 0.0104905f * b
        var blue = 0.0028218f * r - 0.0195985f * g + 1.0167767f * b
        val least = min(red, min(green, blue))
        if (least < 0) {
            val keep = luminance / (luminance - least)
            red = luminance + (red - luminance) * keep
            green = luminance + (green - luminance) * keep
            blue = luminance + (blue - luminance) * keep
        }
        use(red, green, blue)
    }

    companion object {
        /** `ColorSpace.Named.BT2020_PQ`, `BT2020_HLG` and `Gainmap` came with Android 14. */
        const val SDK = 34

        const val STRIP = 32

        private const val WHITE_NITS = 203.0
        private const val HLG_NITS = 1000.0
        private const val OPAQUE = 0xFF shl 24

        // For the Knee(0.75) curve and [full], updated 2026-12-27 (`PLAN.md`, `M20.20`).
        private const val KNEE = 0.75f
        private const val SPAN = 1f - KNEE
        private const val CUT = 3
        private const val LEAST = 2f
        private const val MOST = 4f

        /** PQ's end is 66 times SDR's white in P3's red: under 7 doublings. */
        private const val DOUBLINGS = 7

        /** PQ's (ST 2084) light for a signal from 0 to 1. */
        fun pq(signal: Double): Double {
            val p = signal.pow(1 / 78.84375)
            val nits = 10000 * (max(p - 0.8359375, 0.0) / (18.8515625 - 18.6875 * p)).pow(1 / 0.1593017578125)
            return nits / WHITE_NITS
        }

        /** HLG's (BT.2100) scene light, 0 to 1, for a signal from 0 to 1. */
        fun hlg(signal: Double): Double = when {
            signal <= 0.5 -> signal * signal / 3
            else -> (exp((signal - 0.55991073) / 0.17883277) + 0.28466892) / 12
        }

        /**
         * What HLG's scene light is multiplied by for a screen of 1000 nits,
         * by its own [luminance] (BT.2100's system gamma, 1.2; starting point
         * for `M20.22` device measurements on `<phone-2>` and `<phone>`).
         */
        fun system(luminance: Double): Double = HLG_NITS / WHITE_NITS * luminance.pow(0.2)

        private val PQ = FloatArray(1024) { pq(it / 1023.0).toFloat() }
        private val HLG = FloatArray(1024) { hlg(it / 1023.0).toFloat() }

        // The most light a pixel can have by its highest code: BT.2020's red
        // alone is 1.3436 of P3's.
        private val PQ_MOST = FloatArray(1024) { 1.344f * PQ[it] }
        private val HLG_MOST = FloatArray(1024) { (1.344 * HLG[it] * system(HLG[it].toDouble())).toFloat() }

        /** sRGB's 8-bit code for light from 0 to 1. */
        private val SRGB = ByteArray(65536) {
            val v = it / 65535.0
            (255 * if (v <= 0.0031308) 12.92 * v else 1.055 * v.pow(1 / 2.4) - 0.055).roundToInt().toByte()
        }

        private fun srgb(light: Float) = SRGB[min((light * 65535 + 0.5f).toInt(), 65535)].toInt() and 255

        // Tables in place of a power and a logarithm for each pixel: by a
        // float's own bits, 256 steps to each doubling, counted from 1.
        private const val ONE = 0x3F800000 shr 15

        private fun steps(value: Float) = (value.toRawBits() shr 15) - ONE

        /** The middle of [step]. */
        private fun value(step: Int) = Float.fromBits((step + ONE shl 15) + (1 shl 14)).toDouble()

        /** From 2^-27, under what one HLG code of blue gives, to 1. */
        private const val SYSTEM_FROM = 27 * 256
        private val SYSTEM = FloatArray(SYSTEM_FROM + 1) { system(value(it - SYSTEM_FROM)).toFloat() }

        /** The gain's 8-bit code by [steps], in equal parts of a doubling up to [peak]. */
        private fun gainCodes(peak: Float) = ByteArray(steps(peak) + 1) {
            if (peak <= 1) 0 else min((255 * ln(value(it)) / ln(peak.toDouble())).roundToInt(), 255).toByte()
        }
    }
}
