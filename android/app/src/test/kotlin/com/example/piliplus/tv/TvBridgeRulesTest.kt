package com.example.piliplus.tv

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Pure package checks exposed by [TvBridge] on the JVM. */
class TvBridgeRulesTest {
    @Test
    fun isDevPackageMatchesDevAndDebugSuffixesOnly() {
        assertTrue(TvBridge.isDevPackage("com.lemontea.piliplus.tv.dev"))
        assertTrue(TvBridge.isDevPackage("com.lemontea.piliplus.tv.debug"))

        assertFalse(TvBridge.isDevPackage("com.lemontea.piliplus.tv"))
        assertFalse(TvBridge.isDevPackage("com.lemontea.piliplus.tv.dev2"))
        assertFalse(TvBridge.isDevPackage(""))
    }
}
