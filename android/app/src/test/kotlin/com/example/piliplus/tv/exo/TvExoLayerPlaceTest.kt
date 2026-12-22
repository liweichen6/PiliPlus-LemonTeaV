package com.example.piliplus.tv.exo

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Where the video layer goes for a rect from Dart (`M20.7`, split out in
 * `M21.3`), on the JVM: `./gradlew :app:testDebugUnitTest` in `android/`.
 */
class TvExoLayerPlaceTest {
    @Test
    fun aRectWithNoLayoutSizeIsLaidOutAtItsOwnSizeAndMoved() {
        // A video page's hole: no pinch zoom, so no `lw` or `lh`.
        val place = TvExoLayerPlace.of(mapOf("l" to 0, "t" to 210, "w" to 1080, "h" to 608), transforms = true)
        assertEquals(TvExoLayerPlace.Transform(1080, 608, 0f, 210f, 1f, 1f), place)
    }

    @Test
    fun aPinchZoomKeepsTheHolesSizeAndScalesToTheRect() {
        // 1.5 × a 1920 × 1080 hole, centred: the surface isn't resized.
        val place = TvExoLayerPlace.of(
            mapOf("l" to -480, "t" to -270, "w" to 2880, "h" to 1620, "lw" to 1920, "lh" to 1080),
            transforms = true,
        )
        assertEquals(TvExoLayerPlace.Transform(1920, 1080, -480f, -270f, 1.5f, 1.5f), place)
    }

    @Test
    fun dartsDoublesAreCutToWholePixels() {
        // Dart may send doubles; `Number.toInt()` cuts them toward zero.
        val place = TvExoLayerPlace.of(
            mapOf("l" to 10.7, "t" to -0.5, "w" to 1279.9, "h" to 720.0, "lw" to 1280.0, "lh" to 720.0),
            transforms = true,
        )
        assertEquals(TvExoLayerPlace.Transform(1280, 720, 10f, 0f, 1279f / 1280, 1f), place)
    }

    @Test
    fun eachAxisFallsBackToTheRectAlone() {
        val place = TvExoLayerPlace.of(
            mapOf("l" to 0, "t" to 0, "w" to 1200, "h" to 600, "lw" to 1000),
            transforms = true,
        )
        assertEquals(TvExoLayerPlace.Transform(1000, 600, 0f, 0f, 1.2f, 1f), place)
    }

    @Test
    fun beforeAndroid7TheRectIsLaidOutWithMargins() {
        // A view's transform doesn't move its surface there.
        val place = TvExoLayerPlace.of(
            mapOf("l" to 40, "t" to 30, "w" to 2880, "h" to 1620, "lw" to 1920, "lh" to 1080),
            transforms = false,
        )
        assertEquals(TvExoLayerPlace.Margins(40, 30, 2880, 1620), place)
    }

    @Test
    fun aHoleWithNoSizeIsLaidOutWithMarginsInsteadOfDividingByZero() {
        assertEquals(
            TvExoLayerPlace.Margins(5, 6, 0, 0),
            TvExoLayerPlace.of(mapOf("l" to 5, "t" to 6, "w" to 0, "h" to 0), transforms = true),
        )
        assertEquals(
            TvExoLayerPlace.Margins(5, 6, 300, 200),
            TvExoLayerPlace.of(mapOf("l" to 5, "t" to 6, "w" to 300, "h" to 200, "lw" to 0, "lh" to 200), transforms = true),
        )
    }
}
