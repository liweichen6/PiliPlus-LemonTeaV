package com.example.piliplus.tv.exo

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.os.Handler
import java.io.File

/**
 * A dev build's log of the app's memory around a leave (`M20.18`), under
 * `m2018`: as the page is left, twice while it's away, at the return, and when
 * the page is closed, by Android or by the app. Android closed it 0.2 to 9.4 s
 * after a leave, when the Java heap was over [TvExoRules.releasesPages]'s
 * limit. `android:largeHeap` in the manifest is what keeps it under.
 *
 * [activity]'s class only: the app's other pages come and go over it.
 */
class TvExoHeapLog internal constructor(
    private val application: Application,
    private val page: Class<out Activity>,
    private val notes: TvExoNotes,
    private val buffer: () -> Int,
    private val postDelayed: (Runnable, Long) -> Unit,
    private val removeCallbacks: (Runnable) -> Unit,
) : Application.ActivityLifecycleCallbacks {
    constructor(
        activity: Activity,
        main: Handler,
        notes: TvExoNotes,
        buffer: () -> Int,
    ) : this(
        application = activity.application,
        page = activity.javaClass,
        notes = notes,
        buffer = buffer,
        postDelayed = { check, ms -> main.postDelayed(check, ms) },
        removeCallbacks = { check -> main.removeCallbacks(check) },
    )

    /** Bytes: the heap in use and its limit, the player's buffer in it, and the address space taken. */
    data class Reading(val used: Long, val limit: Long, val buffer: Long, val space: Long?) {
        override fun toString(): String =
            "heap=${mb(used)}/${mb(limit)}MB closesPage=${TvExoRules.releasesPages(used, limit)} " +
                "buffer=${mb(buffer)}MB space=${space?.let { "${mb(it)}MB" } ?: "-"}"

        private fun mb(bytes: Long) = bytes shr 20
    }

    private var away = false
    private val checks = AWAY_MS.map { ms -> ms to Runnable { note("away ${ms / 1000}s") } }

    /** Nothing in a release build. */
    fun start() {
        if (notes.on) application.registerActivityLifecycleCallbacks(this)
    }

    fun stop() {
        application.unregisterActivityLifecycleCallbacks(this)
        settle()
    }

    override fun onActivityStopped(activity: Activity) {
        if (activity.javaClass != page) return
        away = true
        note("left")
        checks.forEach { (ms, check) -> postDelayed(check, ms) }
    }

    override fun onActivityStarted(activity: Activity) {
        if (activity.javaClass != page || !away) return
        settle()
        note("back")
    }

    override fun onActivityDestroyed(activity: Activity) {
        if (activity.javaClass != page) return
        settle()
        val byApp = activity.isFinishing || activity.isChangingConfigurations
        note("page closed by=${if (byApp) "app" else "android"}")
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityResumed(activity: Activity) {}
    override fun onActivityPaused(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}

    private fun settle() {
        away = false
        checks.forEach { (_, check) -> removeCallbacks(check) }
    }

    private fun note(what: String) = notes.note(TvExoNotes.HEAP) {
        val runtime = Runtime.getRuntime()
        val used = runtime.totalMemory() - runtime.freeMemory()
        "$what ${Reading(used, runtime.maxMemory(), buffer().toLong(), space())}"
    }

    companion object {
        private val AWAY_MS = listOf(3_000L, 10_000L)

        private fun space(): Long? = runCatching {
            File("/proc/self/status").useLines(block = ::spaceIn)
        }.getOrNull()

        /**
         * `VmSize` in the process's status, in bytes. A 32-bit app has 4 GB of
         * addresses at most, and a bigger heap takes its share up front.
         */
        internal fun spaceIn(status: Sequence<String>): Long? = status
            .firstOrNull { it.startsWith("VmSize:") }
            ?.filter(Char::isDigit)?.toLongOrNull()?.times(1024)
    }
}
