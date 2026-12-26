package com.example.piliplus.tv.clip

/**
 * Sees a clip whose codecs have stopped answering (`M20.16`), as a hung media
 * service does (`M19.6`). [tick] comes once a second on the main thread, so
 * seconds in which Android has frozen the app count for nothing.
 *
 * [beat] stands still while the network is waited for too ([waiting]), which
 * has time limits of its own.
 */
class TvClipWatch(private val beat: () -> Int, private val waiting: () -> Boolean) {
    enum class Says { GO_ON, STOP, GIVE_UP }

    private var last = -1
    private var still = 0
    private var stopped = 0

    /** [STOP][Says.STOP] once, and [GIVE_UP][Says.GIVE_UP] if it isn't over soon after. */
    fun tick(): Says {
        if (stopped > 0) return if (++stopped > END_S) Says.GIVE_UP else Says.GO_ON
        val now = beat()
        if (now != last || waiting()) {
            last = now
            still = 0
            return Says.GO_ON
        }
        if (++still < STILL_S) return Says.GO_ON
        stopped = 1
        return Says.STOP
    }

    companion object {
        /** A codec at work gives a frame many times a second, and starts in under one. */
        const val STILL_S = 10
        const val END_S = 3
    }
}
