package com.example.piliplus.tv.exo

import android.app.Activity
import android.app.Application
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

    private class FakeActivity(
        private val finishing: Boolean = false,
        private val changingConfig: Boolean = false,
    ) : Activity() {
        override fun isFinishing(): Boolean = finishing
        override fun isChangingConfigurations(): Boolean = changingConfig
    }

    private class OtherActivity : Activity()

    private class RecordingApplication : Application() {
        val registered = mutableListOf<ActivityLifecycleCallbacks>()
        var registerCalls = 0
        var unregisterCalls = 0

        override fun registerActivityLifecycleCallbacks(callback: ActivityLifecycleCallbacks) {
            registerCalls++
            registered += callback
        }

        override fun unregisterActivityLifecycleCallbacks(callback: ActivityLifecycleCallbacks) {
            unregisterCalls++
            registered -= callback
        }
    }

    private class FakeScheduler {
        val pending = linkedMapOf<Runnable, Long>()

        fun postDelayed(runnable: Runnable, delayMs: Long) {
            pending[runnable] = delayMs
        }

        fun removeCallbacks(runnable: Runnable) {
            pending.remove(runnable)
        }

        fun fireDue() {
            val due = pending.keys.toList()
            pending.clear()
            due.forEach(Runnable::run)
        }
    }

    private fun newHeapLog(
        on: Boolean = true,
        app: RecordingApplication = RecordingApplication(),
        scheduler: FakeScheduler = FakeScheduler(),
        lines: MutableList<String> = mutableListOf(),
        bufferBytes: () -> Int = { 0 },
    ): TvExoHeapLog = TvExoHeapLog(
        application = app,
        page = FakeActivity::class.java,
        notes = TvExoNotes(on = on) { lines += it },
        buffer = bufferBytes,
        postDelayed = scheduler::postDelayed,
        removeCallbacks = scheduler::removeCallbacks,
    )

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

    @Test
    fun `start does not register callbacks in a release build`() {
        val app = RecordingApplication()
        val log = newHeapLog(on = false, app = app)

        log.start()

        assertEquals(0, app.registerCalls)
        assertTrue(app.registered.isEmpty())
    }

    @Test
    fun `stop unregisters callbacks cancels timers and is idempotent`() {
        val app = RecordingApplication()
        val scheduler = FakeScheduler()
        val lines = mutableListOf<String>()
        val log = newHeapLog(app = app, scheduler = scheduler, lines = lines)

        log.start()
        assertEquals(listOf<Application.ActivityLifecycleCallbacks>(log), app.registered)

        log.onActivityStopped(FakeActivity())
        assertEquals(listOf(3_000L, 10_000L), scheduler.pending.values.toList())

        log.stop()
        assertTrue(app.registered.isEmpty())
        assertTrue(scheduler.pending.isEmpty())
        assertEquals(1, app.unregisterCalls)

        // Second stop is a safe no-op with no dangling timers.
        log.stop()
        assertTrue(app.registered.isEmpty())
        assertTrue(scheduler.pending.isEmpty())
        assertEquals(2, app.unregisterCalls)

        // settle() cleared `away`, so a stray start after stop logs nothing.
        lines.clear()
        log.onActivityStarted(FakeActivity())
        assertTrue(lines.isEmpty())
    }

    @Test
    fun `leave schedules away checks that read the current buffer and return cancels them`() {
        val scheduler = FakeScheduler()
        val lines = mutableListOf<String>()
        var buffered = mb(42).toInt()
        val log = newHeapLog(scheduler = scheduler, lines = lines) { buffered }
        val activity = FakeActivity()

        log.onActivityStopped(activity)
        assertEquals(1, lines.size)
        assertTrue(lines[0], lines[0].startsWith("m2018 left "))
        assertTrue(lines[0], lines[0].contains("buffer=42MB"))
        assertEquals(listOf(3_000L, 10_000L), scheduler.pending.values.toList())

        buffered = mb(64).toInt()
        scheduler.fireDue()
        assertEquals(3, lines.size)
        assertTrue(lines[1], lines[1].startsWith("m2018 away 3s "))
        assertTrue(lines[1], lines[1].contains("buffer=64MB"))
        assertTrue(lines[2], lines[2].startsWith("m2018 away 10s "))
        assertTrue(lines[2], lines[2].contains("buffer=64MB"))

        // Returning logs `back` once and ignores a repeated start.
        log.onActivityStarted(activity)
        assertEquals(4, lines.size)
        assertTrue(lines[3], lines[3].startsWith("m2018 back "))
        log.onActivityStarted(activity)
        assertEquals(4, lines.size)

        // Leaving and returning before the timers fire cancels them.
        log.onActivityStopped(activity)
        assertEquals(2, scheduler.pending.size)
        log.onActivityStarted(activity)
        assertTrue(scheduler.pending.isEmpty())
    }

    @Test
    fun `other activities are ignored and destroy reports who closed the page`() {
        val scheduler = FakeScheduler()
        val lines = mutableListOf<String>()
        val log = newHeapLog(scheduler = scheduler, lines = lines)
        val other = OtherActivity()

        log.onActivityStopped(other)
        log.onActivityStarted(other)
        log.onActivityDestroyed(other)
        assertTrue(lines.isEmpty())
        assertTrue(scheduler.pending.isEmpty())

        log.onActivityStopped(FakeActivity())
        assertEquals(2, scheduler.pending.size)
        log.onActivityDestroyed(FakeActivity(finishing = false, changingConfig = false))
        assertTrue(scheduler.pending.isEmpty())
        assertTrue(lines.last(), lines.last().startsWith("m2018 page closed by=android "))

        log.onActivityDestroyed(FakeActivity(finishing = true))
        assertTrue(lines.last(), lines.last().startsWith("m2018 page closed by=app "))

        log.onActivityDestroyed(FakeActivity(changingConfig = true))
        assertTrue(lines.last(), lines.last().startsWith("m2018 page closed by=app "))
    }
}
