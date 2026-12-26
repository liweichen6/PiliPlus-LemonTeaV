package com.example.piliplus.tv.clip

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** The file of each clip (`M20.16`). */
class TvClipFilesTest {
    @get:Rule
    val folder = TemporaryFolder()

    @Test
    fun `a clip leaves the one before alone, which is still being saved`() {
        val files = TvClipFiles(File(folder.root, "tv_clip"))
        val saving = files.next().apply { writeText("whole") }
        val next = files.next()
        assertNotEquals(saving, next)
        // Its writer can't make the folder.
        assertTrue(next.parentFile!!.isDirectory)
        assertEquals("whole", saving.readText())
    }

    @Test
    fun `what was left as the app ended goes before the first`() {
        val left = File(folder.newFolder("tv_clip"), "clip3.mp4").apply { writeText("half") }
        val next = TvClipFiles(left.parentFile!!).next()
        assertFalse(left.exists())
        assertTrue(next.parentFile!!.isDirectory)
    }
}
