package com.example.piliplus.tv.exo

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

/** The page that Android closed after leaving a 4K video (`M20.18`). */
class TvExoHeapLogTest {
    private fun mb(value: Int) = value.toLong() shl 20

    @Test
    fun `Android closes a stopped page over three quarters of the heap`() {
        // The TV's normal 192 MB: the heap at the leaves that closed the page.
        assertFalse(TvExoRules.releasesPages(mb(144), mb(192)))
        assertTrue(TvExoRules.releasesPages(mb(144) + 1, mb(192)))
        assertTrue(TvExoRules.releasesPages(mb(180), mb(192)))
        // Its large heap, 512 MB: twice the fullest reading still keeps it.
        assertFalse(TvExoRules.releasesPages(mb(2 * 180), mb(512)))
    }

    @Test
    fun `the app asks Android for the large heap`() {
        // Gradle runs these tests in android/app.
        val manifest = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val application = manifest.getElementsByTagName("application").item(0)
        assertEquals("true", application.attributes.getNamedItem("android:largeHeap")?.nodeValue)
    }

    @Test
    fun `a line says what the heap holds and whether the page would go`() {
        assertEquals(
            "heap=150/192MB closesPage=true buffer=100MB space=2048MB",
            TvExoHeapLog.Reading(mb(150), mb(192), mb(100), mb(2048)).toString(),
        )
        assertEquals(
            "heap=150/512MB closesPage=false buffer=100MB space=-",
            TvExoHeapLog.Reading(mb(150), mb(512), mb(100), null).toString(),
        )
    }

    @Test
    fun `the address space comes from the process's status`() {
        val status = sequenceOf("Name:\tapp", "VmPeak:\t 2200000 kB", "VmSize:\t 2097152 kB", "VmRSS:\t 1 kB")
        assertEquals(mb(2048), TvExoHeapLog.spaceIn(status))
        assertNull(TvExoHeapLog.spaceIn(sequenceOf("Name:\tapp")))
    }
}
