package com.example.piliplus.tv.ripper

import android.util.Log
import java.io.BufferedInputStream
import java.io.IOException
import java.io.InputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.security.SecureRandom
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.SynchronousQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.locks.LockSupport
import kotlin.coroutines.cancellation.CancellationException
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.cancel
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.selects.select
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import okhttp3.Connection
import okhttp3.ConnectionPool
import okhttp3.Dns
import okhttp3.EventListener
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Response

/*
 * The thread ripper's range engine and loopback server, in Kotlin
 * (docs/tv/PLAN.md, M18.5): ported from the Dart ripper removed in M18.7,
 * the fork's native download
 * layer after MrTangLuyao/Bilibili-thread-ripper (MIT;
 * docs/licenses/bilibili-thread-ripper.txt). The player reads a track from
 * `http://127.0.0.1:<port>/<token>/<n>`; each of its ranges is fetched as
 * pieces over many connections to Bilibili's nodes, with hedged copies,
 * resumes and the fast answer for a dead link (M23.1), and passed on in file
 * order as the bytes arrive.
 *
 * Why Kotlin: on `<physical-tv>` the Dart proxy's HTTPS took about four
 * times the JVM's CPU per MB, on Flutter's own thread, and capped near
 * 20 Mbit/s (M18.2's B1).
 *
 * Where it differs from the Dart, after M18.5's device check on a route
 * with a long round trip: HTTP through OkHttp with a pool of its own; a
 * connection's pace measured from the head on, and pieces of four waits
 * for a head at least; a track's queue refilled as any piece finishes, up
 * to [AHEAD] bytes ahead ([AUDIO_AHEAD] for audio); a node not
 * measured yet tried by one copy at a time; and, after its second device
 * check, a video's fill paced once the player holds enough ([TvRipperPace]).
 *
 * Threads: the engine's state lives on one thread, [TvRipperThreads.loop],
 * as the Dart's lived on its event loop, so the code between suspensions is
 * as atomic as the Dart's between awaits. Blocking work (connecting,
 * reading a CDN's body) runs on [TvRipperThreads.io]; a body's bytes go
 * straight into the piece's buffer there, and the loop only hears that more
 * arrived. Writes to the player run on [TvRipperThreads.out]. The loop and
 * the writes run ahead of the reads ([TvRipperThreads.URGENT]).
 */

/** The ripper's threads, shared by every session in the process. */
internal object TvRipperThreads {
    /**
     * The loop's and the writes' priority, nice −4 on Android (ART maps
     * Java's 7 to `ANDROID_PRIORITY_NORMAL - 4`), under the UI's threads and
     * over the reads'. On `<physical-tv>` a start keeps all four cores busy;
     * at nice 0, beside 30–46 io threads, the loop waited for a core 84 % of
     * the time it was ready to run, and video it already held reached the
     * player 1–1.5 s late (M18.3's fourth check). It needs about a tenth of
     * a core.
     */
    const val URGENT = Thread.NORM_PRIORITY + 2

    @Volatile private var loopThread: Thread? = null

    /** Failures that reached [survive]; the tests expect none. */
    val uncaught = AtomicInteger()

    // A failure on these threads costs a stream, never the app: Android's
    // default handler would end the process. [TvLiveAccel]'s have it too.
    val survive = Thread.UncaughtExceptionHandler { thread, error ->
        uncaught.incrementAndGet()
        try {
            Log.w("TvRipper", "uncaught on ${thread.name}", error)
        } catch (_: Throwable) {
        }
    }

    private val loopExecutor: ScheduledExecutorService =
        Executors.newSingleThreadScheduledExecutor { task ->
            Thread(task, "tv-ripper").also {
                it.isDaemon = true
                it.priority = URGENT
                it.uncaughtExceptionHandler = survive
                loopThread = it
            }
        }

    /** The engine's thread. */
    val loop = loopExecutor.asCoroutineDispatcher()

    private val count = AtomicInteger()

    /**
     * Connections and the CDNs' bodies; threads end after 30 s idle. A new
     * thread takes its creator's priority, often the loop's, so each is set.
     */
    val io: ExecutorService = pool("tv-ripper-io", Thread.NORM_PRIORITY)

    /** Writes to the players, which wait on them; threads end after 30 s idle. */
    val out: ExecutorService = pool("tv-ripper-out", URGENT)

    private fun pool(name: String, priority: Int): ExecutorService =
        ThreadPoolExecutor(0, Int.MAX_VALUE, 30, TimeUnit.SECONDS, SynchronousQueue()) { task ->
            Thread(task, "$name-${count.incrementAndGet()}").also {
                it.isDaemon = true
                it.priority = priority
                it.uncaughtExceptionHandler = survive
            }
        }

    val onLoop: Boolean get() = Thread.currentThread() === loopThread

    /** [block] on the loop: at once when already on it. */
    fun post(block: () -> Unit) {
        if (onLoop) block() else loopExecutor.execute(guarded(block))
    }

    /** [block] on the loop once the turn it's called from has ended. */
    fun later(block: () -> Unit) {
        loopExecutor.execute(guarded(block))
    }

    // The scheduled executor keeps a task's failure in its future, which no
    // one reads: a failure in a posted block would leave a response waiting
    // without a trace (M18's code review, 2026-12-16).
    private fun guarded(block: () -> Unit) = Runnable {
        try {
            block()
        } catch (error: Throwable) {
            survive.uncaughtException(Thread.currentThread(), error)
        }
    }
}

/**
 * OkHttp [Dns] wrapper that gives up a hanging name lookup after [timeoutMs]
 * and remembers a failed hostname for [failCacheMs] or until [clear] on a
 * network change (M27.11). Concurrent lookups for the same host share one call.
 */
internal class TvRipperDns(
    private val resolver: (String) -> List<InetAddress> = { Dns.SYSTEM.lookup(it) },
    private val timeoutMs: Long = LOOKUP_TIMEOUT_MS,
    private val failCacheMs: Long = FAIL_CACHE_MS,
    private val now: () -> Long = TvRipperClock::millis,
    private val executor: ExecutorService = dnsExecutor,
) : Dns {
    internal class LookupTimeoutException(
        host: String,
        val cached: Boolean = false,
    ) : UnknownHostException(
        if (cached) "DNS lookup recently failed for $host" else "DNS lookup timed out for $host",
    )

    private class Failure(val timedOut: Boolean, val expiresAt: Long)

    private class Pending {
        val done = CountDownLatch(1)
        @Volatile var addresses: List<InetAddress>? = null
        @Volatile var failure: UnknownHostException? = null
    }

    private val generation = AtomicInteger()
    private val failed = ConcurrentHashMap<String, Failure>()
    private val inFlight = ConcurrentHashMap<String, Pending>()

    fun clear() {
        generation.incrementAndGet()
        failed.clear()
        inFlight.clear()
    }

    override fun lookup(hostname: String): List<InetAddress> {
        val key = hostname.lowercase(Locale.ROOT)
        val currentTime = now()
        failed[key]?.let { entry ->
            if (currentTime < entry.expiresAt) {
                if (entry.timedOut) throw LookupTimeoutException(hostname, cached = true)
                throw UnknownHostException("DNS lookup recently failed for $hostname")
            }
            failed.remove(key, entry)
        }

        val gen = generation.get()
        val created = Pending()
        val existing = inFlight.putIfAbsent(key, created)
        val pending = existing ?: created
        if (existing == null) {
            // Re-check after claiming the slot in case a previous timed-out
            // call populated [failed] and removed itself right before us.
            failed[key]?.let { entry ->
                if (now() < entry.expiresAt) {
                    val cached = if (entry.timedOut) {
                        LookupTimeoutException(hostname, cached = true)
                    } else {
                        UnknownHostException("DNS lookup recently failed for $hostname")
                    }
                    pending.failure = cached
                    inFlight.remove(key, pending)
                    pending.done.countDown()
                    throw cached
                }
                failed.remove(key, entry)
            }
            try {
                executor.execute {
                    try {
                        val result = resolver(hostname)
                        if (result.isEmpty()) {
                            throw UnknownHostException("No addresses returned for $hostname")
                        }
                        pending.addresses = result
                    } catch (error: UnknownHostException) {
                        pending.failure = error
                        if (generation.get() == gen) {
                            failed.putIfAbsent(key, Failure(timedOut = false, expiresAt = now() + failCacheMs))
                        }
                    } catch (error: Throwable) {
                        val wrapped = UnknownHostException("DNS lookup failed for $hostname")
                        wrapped.initCause(error)
                        pending.failure = wrapped
                        if (generation.get() == gen) {
                            failed.putIfAbsent(key, Failure(timedOut = false, expiresAt = now() + failCacheMs))
                        }
                    } finally {
                        inFlight.remove(key, pending)
                        pending.done.countDown()
                    }
                }
            } catch (rejected: Throwable) {
                inFlight.remove(key, pending)
                pending.done.countDown()
                val wrapped = UnknownHostException("DNS lookup could not start for $hostname")
                wrapped.initCause(rejected)
                throw wrapped
            }
        }

        val finished = try {
            pending.done.await(timeoutMs, TimeUnit.MILLISECONDS)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            throw LookupTimeoutException(hostname, cached = false)
        }
        if (!finished) {
            if (generation.get() == gen) {
                failed[key] = Failure(timedOut = true, expiresAt = now() + failCacheMs)
            }
            inFlight.remove(key, pending)
            throw LookupTimeoutException(hostname, cached = false)
        }
        pending.addresses?.let { return it }
        throw pending.failure ?: UnknownHostException("DNS lookup failed for $hostname")
    }

    companion object {
        const val LOOKUP_TIMEOUT_MS = 2_500L
        const val FAIL_CACHE_MS = 60_000L

        private val dnsThreadCount = AtomicInteger()
        private val dnsExecutor: ExecutorService =
            ThreadPoolExecutor(0, Int.MAX_VALUE, 30, TimeUnit.SECONDS, SynchronousQueue()) { task ->
                Thread(task, "tv-ripper-dns-${dnsThreadCount.incrementAndGet()}").also {
                    it.isDaemon = true
                    it.uncaughtExceptionHandler = TvRipperThreads.survive
                }
            }
    }
}

/** A loopback ripper session (VOD range proxy or live HLS accelerator). */
internal interface TvRipperSession {
    fun close()
}

/**
 * One loopback session, as the Dart's `RipperRangeProxy`: one per open of
 * the player, closed with it. [auto] is the player's, and outlives it.
 */
class TvRipperProxy(
    concurrency: Int = 8,
    val overseas: Boolean = true,
    val customHosts: List<String> = emptyList(),
    val auto: TvRipperAuto? = null,
    val userAgent: String,
    val referer: String = "https://www.bilibili.com/",
    private val onActiveRequestsChanged: ((Int) -> Unit)? = null,
    private val pace: TvRipperPace = TvRipperPace(),
    private val warmUp: Boolean = true,
    private val nodeTimings: TvRipperNodeTimings? = null,
    private val dns: Dns = sharedDns,
) : TvRipperSession {
    init {
        require(concurrency in 1..128)
    }

    private val httpClient: OkHttpClient by lazy {
        if (dns === sharedDns) client else client.newBuilder().dns(dns).build()
    }

    private val fixedConcurrency = concurrency

    /** Writes to the players, for the tests. */
    internal val writes = AtomicInteger()

    /** Pieces requested after the heads, for the tests. */
    internal val pieces = AtomicInteger()
    val concurrency: Int get() = auto?.threads ?: fixedConcurrency

    /** A Range header the track can't answer: 416. */
    class RangeException(message: String) : IllegalArgumentException(message)

    private open class RipperError(message: String) : IOException(message)

    /** No answer in time: the first byte, or the next part of a body. */
    private class RipperTimeout(message: String) : RipperError(message)

    /** A CDN's refusal of a link (403, 404 or 410), as opposed to a failure. */
    private class Refused(val status: Int) : RipperError("CDN refused the link: HTTP $status")

    /** The track's link is dead: every CDN refuses it (M23.1). */
    private class DeadLink : RipperError("The CDNs refuse this link")

    /** Every copy of a piece sent nothing for [SILENT_MS]; the next nodes get it. */
    private class Silent : RipperError("Every copy is silent")

    private val scope = CoroutineScope(
        SupervisorJob() + TvRipperThreads.loop + CoroutineExceptionHandler { _, error ->
            // A bug here must cost the stream, never the app.
            try {
                Log.w(TAG, "ripper task failed", error)
            } catch (_: RuntimeException) {
                // Not on Android (the JVM tests).
            }
        },
    )

    private val assignments = TvRipperAssignments()
    private var connectionBps = 0.0
    private var pieceMs = 0.0

    // How long a request on this route waits for its response head.
    private var headMs = 0.0
    private val hedgeMs: Int
        get() = if (pieceMs == 0.0) 900 else (pieceMs * 1.5).roundToInt().coerceIn(250, 900)

    private val tracks = HashMap<String, Track>()
    internal val bans = TvRipperBans()
    private val jobs = HashSet<Work>()
    private val waiters = ArrayList<Waiter>()
    private var sequence = 0
    private var active = 0
    private var normalActive = 0
    private val normalLimit: Int
        get() {
            val c = concurrency
            return if (c == 1) 1 else c - max(1, ceil(c / 8.0).toInt()).coerceIn(1, c - 1)
        }
    private var closed = false
    private var server: ServerSocket? = null

    // The session this one replaced, still serving the player until it asks
    // this one. At a switch of quality the player reads the old media until
    // its open swaps it, and a session closed before that refused the reads:
    // the loopback ConnectException at the AV1 switch in M18.5's first and
    // fourth device checks (M18's code review, 2026-12-16).
    private var replaced: TvRipperSession? = null

    // The player's automatic mode reports to one session at a time: the
    // newest, once it starts. A replaced session leaves it alone.
    private val onAutoChanged: () -> Unit = ::drain
    private val ownsAuto: Boolean get() = auto?.onChanged === onAutoChanged

    // The nodes this session has opened connections to ahead of a start.
    private val warmed = HashSet<String>()
    private val token: String = ByteArray(24).also { SecureRandom().nextBytes(it) }
        .joinToString("") { "%02x".format(it.toInt() and 0xff) }

    // Upstream hedgeDue without a playback deadline. The fixed delay alone
    // copied nearly every piece once the link itself was the limit, as each
    // took longer than 900 ms; the copies took a third of the bandwidth and
    // playback stalled. A copy now starts for a first copy that is stopped,
    // slower than this route's connections, or slower than the copy's node;
    // a copy beside one on pace only takes bandwidth from the pieces behind it.
    private fun hedgeDue(first: Receiving, delayMs: Int, copyBps: Double): Boolean {
        val startedAt = first.startedAt
        if (startedAt == 0L) return false
        val ran = (System.nanoTime() - startedAt) / 1_000_000
        if (ran < delayMs) return false
        // A node not measured yet is tried, as the chance of a faster one.
        if (copyBps == 0.0 || connectionBps == 0.0) return true
        // No body yet: heads queue behind the other transfers on a busy link.
        if (first.received == 0L) return ran >= headMs * 1.5
        if (ran - first.lastAt >= delayMs) return true
        // Judge the pace over a whole delay of transfer, not the wait for it.
        val moving = ran - first.firstAt
        if (moving < delayMs) return false
        val rate = first.received * 1000.0 / moving
        return copyBps > rate * 1.5 || rate < connectionBps * .6
    }

    /**
     * Whether every copy of a piece so far is silent: none has a first byte,
     * or each stopped sending [delayMs] ago, and the latest has waited past
     * a usual head. A piece and its one copy both silent on slow mirrors
     * waited for the 5.5 s timeout, while the player waited for them at a
     * start or a seek (M18.3's trace on `<physical-tv>`).
     */
    private fun allSilent(
        receiving: List<Receiving>,
        launched: Set<Int>,
        delayMs: Int,
        allowTrickling: Boolean = true,
    ): Boolean {
        val now = System.nanoTime()
        var latest = 0L
        for (index in launched) {
            val copy = receiving[index]
            val startedAt = copy.startedAt
            // Still waiting for a connection.
            if (startedAt == 0L) return false
            latest = max(latest, startedAt)
            val ran = (now - startedAt) / 1_000_000
            val moving = ran - copy.firstAt
            val trickling = allowTrickling &&
                moving >= max(delayMs, 750) &&
                connectionBps > 0.0 &&
                copy.received * 1000.0 / moving < min(TRICKLE_MAX_BPS, connectionBps * TRICKLE_SHARE)
            if (copy.received > 0 && ran - copy.lastAt < delayMs && !trickling) return false
        }
        return (now - latest) / 1_000_000 >= max(delayMs.toDouble(), headMs * 1.5)
    }

    private fun measure(bytes: Long, elapsedMicros: Long, transferMicros: Long) {
        if (bytes < 48 * 1024 || elapsedMicros <= 0) return
        val ms = elapsedMicros / 1000.0
        // A connection's pace over its transfer, from the head on. The wait
        // for the head is a round trip, not the connection's pace; counted
        // in, it shrank every piece to the floor on a long route (M18.5's
        // device check). [headMs] keeps the wait.
        val bps = bytes * 1_000_000.0 / max(1L, transferMicros)
        connectionBps = if (connectionBps == 0.0) bps else connectionBps * .7 + bps * .3
        pieceMs = if (pieceMs == 0.0) ms else pieceMs * .7 + ms * .3
    }

    private fun minChunk(length: Long, budget: Int, hosts: Int): Long {
        if (connectionBps == 0.0) return 64 * 1024L
        // About 0.6 s of transfer, and four waits for a head at least, so the
        // round trip before a piece costs a fifth of its time or less.
        val seconds = max(.6, 4 * headMs / 1000)
        val target = floor(connectionBps * seconds / (64 * 1024)).toLong() * 64 * 1024
        val spread = ceil(length.toDouble() / max(1, min(max(4, hosts), budget))).toLong()
        return max(64 * 1024L, min(1024 * 1024L, min(target, spread)))
    }

    /** About [HELD_SECONDS] of a connection's transfer, 256 KiB to 1 MiB. */
    private fun heldPiece(): Long {
        val target = floor(connectionBps * HELD_SECONDS / (64 * 1024)).toLong() * 64 * 1024
        return target.coerceIn(256 * 1024L, 1024 * 1024L)
    }

    /** Listens on 127.0.0.1. */
    suspend fun start() = withContext(TvRipperThreads.loop) {
        val server = ServerSocket()
        server.bind(InetSocketAddress(InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1)), 0), 50)
        if (closed) {
            server.close()
            throw IllegalStateException("Download session closed")
        }
        this@TvRipperProxy.server = server
        auto?.newSession()
        auto?.onChanged = onAutoChanged
        TvRipperThreads.io.execute { accept(server) }
    }

    /** The loopback address that plays [urls] (the play API's, for one track). */
    suspend fun register(urls: List<String>, isAudio: Boolean = false): String {
        val originals = urls.mapNotNull(TvRipperUrl::parse).filter(TvRipperHosts::supports)
        val candidates = TvRipperHosts.candidates(urls, overseas, customHosts)
        val custom = customHosts.any { TvRipperHosts.normalizeHost(it) != null }
        return registerCandidates(candidates, if (custom) candidates else originals, isAudio)
    }

    /** Explicit candidates, as the tests' local servers need. */
    suspend fun registerCandidates(
        urls: List<TvRipperUrl>,
        originals: List<TvRipperUrl>? = null,
        isAudio: Boolean = false,
    ): String = withContext(TvRipperThreads.loop) {
        val server = server
        check(!closed && server != null && urls.isNotEmpty()) { "No download session or media candidates" }
        val id = "/$token/${tracks.size}"
        val custom = customHosts.any { TvRipperHosts.normalizeHost(it) != null }
        val track = Track(
            TvRipperResolver(urls, bans, overseas || custom, originals, nodeTimings = nodeTimings),
            isAudio,
            deadlineOf(urls + (originals ?: emptyList())),
        )
        tracks[id] = track
        warm(track)
        "http://127.0.0.1:${server.localPort}$id"
    }

    /**
     * Takes over [old], the player's session before this one: it serves the
     * player until its first request here, or for [REPLACED_MS], and ends
     * with this one at the latest.
     */
    internal fun takeOver(old: TvRipperSession) = TvRipperThreads.post {
        if (closed) {
            old.close()
            return@post
        }
        replaced?.close()
        replaced = old
        scope.launch {
            delay(REPLACED_MS)
            if (replaced === old) endReplaced()
        }
    }

    private fun endReplaced() {
        replaced?.close()
        replaced = null
    }

    /** Ends every download and the listener at once; safe from any thread. */
    override fun close() = TvRipperThreads.post {
        endReplaced()
        if (closed) return@post
        closed = true
        if (ownsAuto) {
            auto?.onChanged = null
            auto?.demand(0, concurrency, 0)
        }
        for (job in jobs.toList()) job.cancel()
        try {
            server?.close()
        } catch (_: IOException) {
        }
        for (waiter in waiters) waiter.ready.completeExceptionally(RipperError("Session closed"))
        waiters.clear()
        tracks.clear()
        scope.cancel()
    }

    /** The player's signals for automatic concurrency, from any thread. */
    fun buffer(ahead: Double, playing: Boolean, cacheFull: Boolean? = null) = TvRipperThreads.post {
        if (closed) return@post
        pace.buffer(ahead, playing)
        auto?.buffer(ahead, playing) { cacheFull == true }
    }

    fun stall() = TvRipperThreads.post {
        if (!closed) auto?.stall()
    }

    /** Flushes any gathered bytes on active lines so a pending seek unblocks without breaking in-buffer seeks. */
    fun nudgeForSeek() = TvRipperThreads.post {
        if (closed) return@post
        for (t in tracks.values) {
            val line = t.line ?: continue
            line.flush = true
            line.writer?.let(LockSupport::unpark)
        }
    }

    /**
     * Cancels any GET request started strictly before [beforeNanos] once Media3
     * entered buffering for a seek (so its ExtractingLoadable already set
     * loadCanceled=true and exits cleanly with onLoadCanceled instead of waiting
     * for the next paced write). When [videoOnly] is true, audio tracks stay open.
     */
    fun abortStaleLoad(beforeNanos: Long, videoOnly: Boolean = false) = TvRipperThreads.post {
        if (closed) return@post
        for (t in tracks.values) {
            if (videoOnly && t.isAudio) continue
            val req = t.request
            if (req != null && t.requestStartedAt > 0L && t.requestStartedAt < beforeNanos) {
                req.cancel()
            }
        }
    }

    private suspend fun slot(job: Work, rescue: Boolean, priority: Int) {
        job.check()
        if (closed) throw RipperError("Download session closed")
        val waiter = Waiter(rescue, priority, sequence++)
        val cancel: () -> Unit = {
            if (waiters.remove(waiter)) waiter.ready.completeExceptionally(RipperError("Download cancelled"))
        }
        job.listeners.add(cancel)
        waiters.add(waiter)
        drain()
        try {
            waiter.ready.await()
        } finally {
            job.listeners.remove(cancel)
        }
    }

    private fun drain() {
        if (closed) return
        waiters.sortWith(compareByDescending<Waiter> { it.priority }.thenBy { it.sequence })
        while (active < concurrency) {
            val index = waiters.indexOfFirst { it.rescue || normalActive < normalLimit }
            if (index < 0) break
            val waiter = waiters.removeAt(index)
            active++
            onActiveRequestsChanged?.invoke(active)
            if (!waiter.rescue) normalActive++
            waiter.ready.complete(Unit)
        }
        if (ownsAuto) auto?.demand(active, concurrency, waiters.size)
    }

    /**
     * Opens connections to the nodes a start races, as the player opens a
     * track. From `<physical-tv>` a new connection to a mirror took about
     * 1 s to answer and a reused one 0.3 s, and a start at a resume position
     * paid that twice: the head's race on 8 new connections, then the pieces
     * after it on 10–11 more. Nearly every copy that stayed silent was on a
     * new connection (M18.3's trace). The player reads the index first, which
     * leaves about a second. Two connections a node serve both tracks' races,
     * whose copies then reuse them. They take no slot: a one-byte request
     * downloads nothing, and in a slot it would wait behind the index read's
     * pieces until too late.
     */
    private fun warm(track: Track) {
        if (!warmUp) return
        track.resolver.originals
            .firstOrNull { it !in track.resolver.urls && !TvRipperHosts.isRelay(it) }
            ?.let { warmOpener(track, it) }
        for (url in track.resolver.warmCandidates(LATE_MS).take(WARM_NODES)) {
            if (warmed.add("${url.host}:${url.port}")) repeat(WARM_PER_NODE) { warmOne(track, url) }
        }
    }

    /**
     * Opens connections to the node whose probe answered first (most often
     * the play API's own node, which the warm-ups above leave out), while
     * the player reads the index. A start at a resume position sends it its
     * head's race and most of its first pieces. On `<physical-tv>` its
     * copies on new connections were the ones that sat silent: at that
     * burst, 15 of 126 copies on new connections (12 %), most of which took
     * 0.5–0.86 s to connect against the usual 0.14 s, and one on a reused
     * connection (M18.3's seventh check).
     */
    private fun warmOpener(track: Track, url: TvRipperUrl) {
        if (!warmUp || !warmed.add("opener ${url.host}:${url.port}")) return
        repeat(WARM_OPENER) { warmOne(track, url) }
    }

    /** One connection: a one-byte request, read so the connection stays open. */
    private fun warmOne(track: Track, url: TvRipperUrl) {
        val job = Work()
        jobs.add(job)
        val call = Call()
        job.calls.add(call)
        scope.launch {
            track.resolver.asked(url, call)
            var watchdog: Job? = null
            try {
                watchdog = scope.launch {
                    delay(WARM_TIMEOUT_MS)
                    call.abort(TIMEOUT)
                }
                val code = blocking({ call.abort(CANCELLED) }) {
                    val code = open(call, url, 0, 0).first
                    // Read only a one-byte answer: a node that ignores the
                    // range would send the whole file. Held as a piece's
                    // read is, so a cancel's close waits for it.
                    synchronized(call) {
                        val body = call.response?.body
                        if (code == 206 && body != null && body.contentLength() in 0..1024) body.bytes()
                    }
                    code
                }
                if (code == 206) track.resolver.answered(url, (call.headAt - call.startedAt) / 1_000_000)
            } catch (error: CancellationException) {
                throw error
            } catch (error: Throwable) {
                // No answer at all: a connect that timed out or a lookup
                // that failed, 8-16 s in on `<physical-tv>`. The wait counts
                // as the node's answer, so it ranks as slow as it was.
                // A cached DNS failure finishes in under a millisecond and
                // must not overwrite that reading with 0 ms (M27.11).
                if (call.headAt == 0L && !(error is TvRipperDns.LookupTimeoutException && error.cached)) {
                    track.resolver.answered(url, call.elapsedMicros() / 1000)
                }
            } finally {
                watchdog?.cancel()
                track.resolver.settled(url, call)
                call.done = true
                TvRipperThreads.io.execute { call.closeResponse() }
                jobs.remove(job)
            }
        }
    }

    private fun release(rescue: Boolean) {
        active--
        onActiveRequestsChanged?.invoke(active)
        if (!rescue) normalActive--
        drain()
    }

    private suspend fun <T> blocking(
        abort: () -> Unit,
        threads: ExecutorService = TvRipperThreads.io,
        block: () -> T,
    ): T =
        suspendCancellableCoroutine { continuation ->
            continuation.invokeOnCancellation { abort() }
            threads.execute {
                val result = try {
                    Result.success(block())
                } catch (error: Throwable) {
                    Result.failure(error)
                }
                continuation.resumeWith(result)
            }
        }

    private suspend fun attempt(
        track: Track,
        url: TvRipperUrl,
        first: Long,
        last: Long,
        job: Work,
        rescue: Boolean,
        priority: Int,
        clip: Boolean = false,
        resume: Resume? = null,
        receiving: Receiving? = null,
        primary: Receiving? = null,
    ): Piece {
        var start = first
        var end = last
        slot(job, rescue, priority)
        val call = Call()
        receiving?.startedAt = call.startedAt
        var watchdog: Job? = null
        var status = 0
        var completed = false
        try {
            job.check()
            if (track.dead) throw DeadLink()
            // Take a snapshot only after obtaining a slot: the primary may
            // have made progress while its backup waited in the queue.
            var prefix: Prefix? = null
            if (receiving != null && resume != null) {
                resume.keep(primary?.snapshot())
                val kept = resume.prefix
                if (kept != null && kept.length >= 32 * 1024 && kept.length < end - start + 1) {
                    prefix = kept
                }
            }
            receiving?.prepare((end - start + 1).toInt(), prefix)
            if (prefix != null) start += prefix.length
            job.calls.add(call)
            // Like upstream, one first-byte timeout covers connecting and the
            // response head together.
            watchdog = scope.launch { watch(call) }
            val requestStart = start
            val requestEnd = end
            track.resolver.asked(url, call)
            val (code, contentRange) = blocking({ call.abort(CANCELLED) }) {
                open(call, url, requestStart, requestEnd)
            }
            track.resolver.settled(url, call)
            receiving?.answeredAt = call.headAt
            val head = call.elapsedMicros() / 1000.0
            headMs = if (headMs == 0.0) head else headMs * .7 + head * .3
            track.resolver.answered(url, head.toLong())
            status = code
            val match = contentRange?.let { CONTENT_RANGE.matchEntire(it) }
            val reportedStart = match?.groupValues?.get(1)?.toLongOrNull()
            val reportedEnd = match?.groupValues?.get(2)?.toLongOrNull()
            val reportedTotal = match?.groupValues?.get(3)?.toLongOrNull()
            if (clip && reportedEnd != null && reportedTotal != null) {
                // A probe may reach past the end of a file shorter than
                // itself; the CDN then sends the bytes that exist.
                val fileEnd = reportedTotal - 1
                if (reportedEnd == fileEnd && fileEnd < end) {
                    end = fileEnd
                    receiving?.prepare((end - start + 1).toInt(), null)
                }
            }
            if (status in REFUSALS) throw Refused(status)
            if (status != 206 || reportedTotal == null || reportedStart != start || reportedEnd != end) {
                throw RipperError("Invalid CDN Range response")
            }
            val total: Long = reportedTotal
            val known = track.total
            if (total <= end || (known != null && total != known)) {
                throw RipperError("Inconsistent CDN resource length")
            }
            // Establish resource identity before retaining a partial response.
            if (known == null) {
                track.total = total
                track.sized.complete(Unit)
                // The node whose probe answered first.
                if (clip) {
                    track.resolver.opener = url
                    warmOpener(track, url)
                }
            }
            val count = (end - start + 1).toInt()
            val dest = receiving?.data ?: ByteArray(count)
            val offset = prefix?.length ?: 0
            blocking({ call.abort(CANCELLED) }) { readBody(call, dest, offset, count, receiving) }
            completed = true
            measure(call.received, call.elapsedMicros(), (System.nanoTime() - call.headAt) / 1000)
            track.resolver.success(url, call.received, call.elapsedMicros())
            return Piece(dest, dest.size, total, url)
        } catch (error: CancellationException) {
            throw error
        } catch (error: Throwable) {
            // No request was made for a link already found dead.
            if (error is DeadLink) throw error
            if (receiving != null) resume?.keep(receiving.snapshot())
            if (!job.cancelled) {
                val elapsedMs = call.elapsedMicros() / 1000
                if (error is TvRipperDns.LookupTimeoutException) {
                    // A slow or timed-out name lookup rests the node without
                    // a ban strike; a cached hit keeps its prior answer time (M27.11).
                    if (error.cached) {
                        track.resolver.rest(url)
                    } else {
                        track.resolver.silent(url, elapsedMs)
                    }
                } else {
                    if (call.received == 0L && call.headAt == 0L) track.resolver.answered(url, elapsedMs)
                    track.resolver.failure(url, status, call.received)
                    if (status == 412 || status == 429) {
                        auto?.pushback()
                    } else if (call.received == 0L && error is RipperTimeout) {
                        auto?.slow()
                    }
                }
            } else if (call.received >= 48 * 1024) {
                track.resolver.sample(url, call.received * 1_000_000.0 / max(1L, call.elapsedMicros()))
            } else if (call.received == 0L && call.elapsedMicros() / 1000 >= max(1000.0, headMs * 3)) {
                // Silent past three usual heads when another copy won, or
                // the player moved on: the next pieces avoid its node for a
                // while, as the start's copies kept going to silent mirrors
                // until their timeouts (M18.3's trace on `<physical-tv>`).
                track.resolver.silent(url, call.elapsedMicros() / 1000)
            }
            throw error
        } finally {
            track.resolver.settled(url, call)
            watchdog?.cancel()
            if (!completed) {
                call.abort(CANCELLED)
                TvRipperThreads.io.execute(call::closeResponse)
            }
            job.calls.remove(call)
            release(rescue)
        }
    }

    /** The first byte within 5.5 s, then no gap of 4 s, and 15 s from connecting. */
    private suspend fun watch(call: Call) {
        while (true) {
            val now = System.nanoTime()
            val connected = call.connectedAt
            var wait = Long.MAX_VALUE
            if (connected != 0L) {
                val since = (now - connected) / 1_000_000
                if (since >= 15_000) {
                    call.abort(DEADLINE)
                    return
                }
                wait = 15_000 - since
            }
            val head = call.headAt
            if (head == 0L) {
                val ran = (now - call.startedAt) / 1_000_000
                if (ran >= 5_500) {
                    call.abort(TIMEOUT)
                    return
                }
                wait = min(wait, 5_500 - ran)
            } else {
                val gap = (now - max(call.lastAt, head)) / 1_000_000
                if (gap >= 4_000) {
                    call.abort(TIMEOUT)
                    return
                }
                wait = min(wait, 4_000 - gap)
            }
            delay(max(1L, wait))
        }
    }

    /** On an io thread: connects, or takes an idle connection, and reads the response head. */
    private fun open(call: Call, url: TvRipperUrl, start: Long, end: Long): Pair<Int, String?> {
        try {
            val request = okhttp3.Request.Builder()
                .url(url.toString())
                .header("Range", "bytes=$start-$end")
                .header("Accept-Encoding", "identity")
                .header("User-Agent", userAgent)
                .header("Referer", referer)
                .tag(Call::class.java, call)
                .build()
            val http = httpClient.newCall(request)
            call.http = http
            if (call.reason != 0) throw IOException("aborted")
            val response = http.execute()
            call.response = response
            if (call.reason != 0) {
                call.closeResponse()
                throw IOException("aborted")
            }
            call.headAt = System.nanoTime()
            return response.code to response.header("Content-Range")
        } catch (error: IOException) {
            throw call.failure(error)
        }
    }

    /** On an io thread: the body, straight into [dest] from [offset]. */
    private fun readBody(call: Call, dest: ByteArray, offset: Int, count: Int, receiving: Receiving?) {
        // The reader holds the call while it reads, so the response is closed
        // on no other thread meanwhile: a close from another thread during a
        // read trips Okio's timeouts (an AssertionError on `<physical-tv>`).
        // Another thread stops a read with call.cancel().
        synchronized(call) { readBodyHeld(call, dest, offset, count, receiving) }
    }

    private fun readBodyHeld(call: Call, dest: ByteArray, offset: Int, count: Int, receiving: Receiving?) {
        try {
            val input = call.response!!.body.byteStream()
            var position = 0
            while (position < count) {
                val n = input.read(dest, offset + position, min(count - position, 64 * 1024))
                if (n < 0) break
                if (n == 0) continue
                position += n
                val now = System.nanoTime()
                call.received += n
                call.lastAt = now
                auto?.activity()
                receiving?.add(offset + position, n, (now - call.startedAt) / 1_000_000)
            }
            if (position < count) throw RipperError("Truncated CDN Range body")
            if (input.read() >= 0) {
                receiving?.clear()
                throw RipperError("Oversized CDN Range body")
            }
            call.done = true
        } catch (error: RipperError) {
            throw error
        } catch (error: IOException) {
            throw call.failure(error)
        } finally {
            // A body read to its end hands the connection back for reuse.
            call.response?.close()
        }
    }

    // Equivalent to startupAttempt / downloadPiece's Promise.any: race the
    // probe's and startup heads' copies at once, and hedge media. Upstream
    // staggers the probe's at 0/120/300 ms; on `<physical-tv>` the second
    // copy won 19 of 24 probes, waiting 0.12-0.20 s for its turn while the
    // player waited for the index (M18.3's fourth check).
    private suspend fun race(
        track: Track,
        urls: List<TvRipperUrl>,
        start: Long,
        end: Long,
        parent: Work,
        priority: Int,
        refused: MutableSet<TvRipperUrl>,
        metadata: Boolean = false,
        startup: Boolean = false,
        hurry: Boolean = false,
        resume: Resume? = null,
        feed: Feed? = null,
        kept: MutableList<Deferred<Unit>>? = null,
        hasUntried: Boolean = false,
    ): Piece {
        val result = CompletableDeferred<Piece>()
        val jobs = ArrayList<Work>()
        val timers = ArrayList<Job>()
        val launched = HashSet<Int>()
        // The copies still running, by their place in [urls], and when each ends.
        val copies = HashMap<Int, Work>()
        val ends = HashMap<Int, CompletableDeferred<Unit>>()
        val receiving = List(urls.size) { Receiving() }
        if (feed != null) receiving.forEach(feed::add)
        var failures = 0
        var refusals = 0
        // Copies trying a node not measured yet.
        val trials = HashSet<Int>()
        fun go(index: Int, trial: Boolean = false) {
            if (result.isCompleted || parent.cancelled || !launched.add(index)) return
            if (trial) {
                track.trying.add(urls[index])
                trials.add(index)
            }
            val job = Work()
            jobs.add(job)
            copies[index] = job
            val ended = CompletableDeferred<Unit>()
            ends[index] = ended
            parent.children.add(job)
            scope.launch(start = CoroutineStart.UNDISPATCHED) {
                try {
                    val piece = attempt(
                        track,
                        urls[index],
                        start,
                        end,
                        job,
                        rescue = index > 0,
                        priority = priority + (if (index > 0 && !metadata) 20 else 0),
                        clip = metadata,
                        resume = resume,
                        receiving = if (metadata && feed == null) null else receiving[index],
                        primary = if (index > 0) receiving.first() else null,
                    )
                    result.complete(piece)
                } catch (error: CancellationException) {
                    throw error
                } catch (error: Throwable) {
                    failures++
                    if (error is Refused) {
                        refusals++
                        refused.add(urls[index])
                    }
                    // A dead link ends the race at once, its other copies too.
                    if (error is DeadLink ||
                        track.dead ||
                        error is Refused && dead(track, refused, wholeRace = refusals == urls.size)
                    ) {
                        result.completeExceptionally(DeadLink())
                        return@launch
                    }
                    if (index == 0 && urls.size > 1 && !metadata) go(1)
                    if (failures == urls.size) result.completeExceptionally(error)
                } finally {
                    copies.remove(index)
                    ended.complete(Unit)
                    if (index in trials) track.trying.remove(urls[index])
                }
            }
        }

        go(0)
        if (metadata || startup) {
            for (i in 1 until urls.size) go(i)
        } else if (urls.size > 1) {
            val delayMs = if (hurry) min(250, hedgeMs) else hedgeMs
            // Checked every 50 ms like upstream, from the first check due,
            // or every 250 ms once the player holds [GATHER_AHEAD] seconds of
            // video, when no copy is urgent. One timer checks every other
            // node: a timer each woke the loop thread 20 times a second for
            // every node of every piece in flight (M18.5, the cost per MiB).
            timers.add(
                scope.launch {
                    delay(delayMs.toLong())
                    val waiting = (1 until urls.size).toMutableList()
                    while (!result.isCompleted && !parent.cancelled) {
                        waiting.removeAll { it in launched }
                        if (waiting.isEmpty()) {
                            // Every node of the race has had a copy. While
                            // the player waits on each piece in line, one
                            // whose copies are all silent goes to the next
                            // nodes ([download]) after [SILENT_MS], not after
                            // their timeouts: on `<physical-tv>` a piece's
                            // two rescues sent nothing until their 5.5 s
                            // timeouts, and 4K stalled 4.7 s (M18.3's fifth
                            // check).
                            // Not while the player holds enough for non-head
                            // pieces, but the loop goes on: it ended here, and
                            // a piece whose copies were silent when the buffer
                            // then fell waited out their limits (M27.5).
                            // For the piece at the head of the line that the
                            // player is waiting on, rescue once all its copies
                            // have sent nothing for [HEAD_SILENT_MS] and
                            // untried nodes remain, so the next nodes take over
                            // before Media3's 8 s read timeout (NS-2).
                            val held = pace.holds(GATHER_AHEAD)
                            val head = feed != null && track.line?.first() === feed
                            val silentLimit = when {
                                !held -> max(SILENT_MS, headMs * 3).toInt()
                                head && hasUntried -> max(HEAD_SILENT_MS, headMs * 3).toInt()
                                else -> 0
                            }
                            if (silentLimit > 0 &&
                                allSilent(
                                    receiving,
                                    launched,
                                    silentLimit,
                                    allowTrickling = !held,
                                )
                            ) {
                                result.completeExceptionally(Silent())
                                break
                            }
                            delay(250L)
                            continue
                        }
                        // A node not measured yet is tried by one copy at a
                        // time, which measures it for the rest; every piece in
                        // flight trying it at once opened a burst of
                        // connections, cancelled as their first copies
                        // finished (M18.5's device check). A piece whose
                        // copies are all silent doesn't wait for that turn.
                        val i = if (launched.size > 1) {
                            waiting.firstOrNull()
                        } else {
                            waiting.firstOrNull {
                                !(track.resolver.speed(urls[it]) == 0.0 && urls[it] in track.trying)
                            }
                        }
                        if (i != null) {
                            val copyBps = track.resolver.speed(urls[i])
                            // The first rescue when upstream's hedgeDue says;
                            // each further copy only once every copy so far
                            // is silent (M18.3).
                            val due = if (launched.size <= 1) {
                                hedgeDue(receiving.first(), delayMs, copyBps)
                            } else {
                                allSilent(receiving, launched, delayMs)
                            }
                            if (due) {
                                // A further copy takes the place of the copy
                                // silent longest, so the piece keeps its
                                // connections and the next copy needn't wait
                                // for one: silent copies held theirs until
                                // their timeouts (M18.3's trace). Only while
                                // two are running: when one has ended, the
                                // new copy takes its place, and a rescue
                                // cancelled then left a piece on one silent
                                // copy for 6.7 s (M18.3's second check).
                                if (copies.size > 1) {
                                    val now = System.nanoTime()
                                    val victim = copies.entries
                                        .filter { receiving[it.key].received == 0L }
                                        .minByOrNull { receiving[it.key].startedAt }
                                        ?: copies.entries.minByOrNull {
                                            val copy = receiving[it.key]
                                            val ran = (now - copy.startedAt) / 1_000_000
                                            copy.received * 1000.0 / max(1L, ran - copy.firstAt)
                                        }
                                    victim?.value?.cancel()
                                }
                                go(i, trial = copyBps == 0.0)
                                waiting.remove(i)
                            }
                        }
                        delay(if (!track.isAudio && pace.holds(GATHER_AHEAD)) 250L else 50L)
                    }
                },
            )
        }
        try {
            return parent.race { result.await() }
        } finally {
            for (timer in timers) timer.cancel()
            // A start's copies that already answered finish their few bytes:
            // their connections then stay open for the pieces after the
            // head, and their speeds spread those pieces over the nodes.
            // Cancelled, each closed its connection, and the pieces opened
            // new ones to the winner's node (M18.3's trace).
            val keep = if (kept != null && !parent.cancelled && result.isCompleted) {
                copies.filter { receiving[it.key].answeredAt != 0L }
            } else {
                emptyMap()
            }
            for (index in keep.keys) kept?.add(ends.getValue(index))
            for (job in jobs) {
                if (keep.containsValue(job)) continue
                job.cancel()
                parent.children.remove(job)
            }
        }
    }

    private suspend fun download(
        track: Track,
        start: Long,
        end: Long,
        job: Work,
        preferred: List<TvRipperUrl> = emptyList(),
        pieceIndex: Int = 0,
        priority: Int = 50,
        metadata: Boolean = false,
        startup: Boolean = false,
        hurry: Boolean = false,
        feed: Feed? = null,
        kept: MutableList<Deferred<Unit>>? = null,
    ): Piece {
        val began = System.nanoTime()
        val resume = Resume(end - start + 1)
        // The candidates that refused this piece, for the dead-link verdict.
        val refused = HashSet<TvRipperUrl>()
        var error: Throwable = RipperError("No available CDN")
        for (round in 0 until 3) {
            job.check()
            if (track.dead) throw DeadLink()
            if (round > 0) {
                if (System.nanoTime() - began > 25_000_000_000L) break
                job.race { delay(500L * (1 shl (round - 1))) }
            }
            if (metadata) {
                var urls = track.resolver.startupCandidates().take(3)
                if (urls.isEmpty() && round > 0) urls = track.resolver.ordered(round).take(3)
                if (urls.isEmpty()) break
                try {
                    return race(track, urls, start, end, job, priority = 220, refused = refused, metadata = true, feed = feed)
                } catch (e: CancellationException) {
                    throw e
                } catch (e: DeadLink) {
                    throw e
                } catch (e: Throwable) {
                    error = e
                }
                continue
            }
            val ordered = track.resolver.pieceCandidates(preferred, pieceIndex, round)
            // While the player holds under [GATHER_AHEAD] seconds it waits
            // on each piece in line, so a piece's other copies go to the
            // nodes quickest to answer. By speed alone they went to mirrors
            // that answered after 1-2.5 s at a start, and two in three
            // waited over 1 s (M18.3's trace on `<physical-tv>`).
            val candidates = if (startup || metadata || pace.holds(GATHER_AHEAD) || ordered.size < 3) {
                ordered
            } else {
                val unknown = if (headMs > 0) headMs else 400.0
                listOf(ordered.first()) + ordered.drop(1).sortedBy { track.resolver.answerMs(it, unknown) }
            }
            val limit = min(8, candidates.size)
            val tried = HashSet<TvRipperUrl>()
            while (tried.size < limit) {
                job.check()
                if (track.dead) throw DeadLink()
                val untried = candidates.filter { it !in tried }
                val allowed = untried.filter(track.resolver.bans::allows)
                // While the player holds under [GATHER_AHEAD] seconds, a
                // start or a seek waits on each piece in line: a third
                // copy, sent once the first two are silent ([allSilent]).
                val width = when {
                    startup -> limit
                    !pace.holds(GATHER_AHEAD) -> 3
                    else -> 2
                }
                val pair = allowed.ifEmpty { untried }.take(min(width, limit - tried.size))
                if (pair.isEmpty()) break
                tried.addAll(pair)
                try {
                    val piece = race(
                        track,
                        pair,
                        start,
                        end,
                        job,
                        priority = priority,
                        refused = refused,
                        startup = startup,
                        hurry = hurry,
                        resume = resume,
                        feed = feed,
                        kept = kept,
                        hasUntried = tried.size < limit,
                    )
                    job.check()
                    auto?.delivered(piece.size.toLong())
                    return piece
                } catch (e: CancellationException) {
                    throw e
                } catch (e: DeadLink) {
                    throw e
                } catch (e: Throwable) {
                    error = e
                }
            }
        }
        job.check()
        throw error
    }

    /** On an io thread: one connection from the player. */
    private fun accept(server: ServerSocket) {
        while (true) {
            val socket = try {
                server.accept()
            } catch (_: IOException) {
                return
            }
            try {
                TvRipperThreads.io.execute { handle(socket) }
            } catch (_: RuntimeException) {
                socket.close()
            }
        }
    }

    private fun handle(socket: Socket) {
        val client = Client(socket)
        val input: InputStream
        val request: Request
        try {
            socket.soTimeout = 10_000
            input = BufferedInputStream(socket.getInputStream())
            request = Request.read(input) ?: throw IOException("No request")
            socket.soTimeout = 0
        } catch (_: IOException) {
            client.destroy()
            return
        }
        val serving = scope.launch { serve(client, request) }
        serving.invokeOnCompletion { if (it != null) client.destroy() }
        // The player closing its side (a seek, a reopen) ends the request's
        // downloads at once.
        try {
            while (input.read() >= 0) {
                // A GET has no body; anything more is ignored.
            }
        } catch (_: IOException) {
        }
        TvRipperThreads.post { client.peerClosed() }
    }

    private suspend fun serve(client: Client, request: Request) {
        // The player has moved to this session.
        endReplaced()
        val track = tracks[request.path]
        if (track == null || closed) {
            respond(client, 404)
            return
        }
        if (request.method != "GET" && request.method != "HEAD") {
            respond(client, 405)
            return
        }
        val job = Work()
        jobs.add(job)
        job.listeners.add(client::destroy)
        if (request.method == "GET") {
            // A player reads a track over one connection. Its next request
            // (a seek or a reopen) arrives before it closes the old one; stop
            // the old one now.
            track.request?.cancel()
            track.paceTimer?.cancel()
            track.paceTimer = null
            track.request = job
            track.requestStartedAt = System.nanoTime()
            // A player only asks again for bytes its cache lacks, i.e.
            // upstream's seek outside the buffer.
            if (track.opened) auto?.newSession()
            track.opened = true
            if (!track.isAudio) pace.restart()
        }
        client.onPeerClosed(job::cancel)
        var sentHeaders = false
        try {
            // A link found dead is refused at once, without the CDNs (M23.1).
            if (track.dead) throw DeadLink()
            val range = request.range
            var probe: Piece? = null
            // The probe as the head, with its bytes as they arrive.
            var probing: Deferred<Piece>? = null
            val probed = Feed(0, PROBE - 1)
            if (track.total == null) {
                // A player opens a track from byte 0. The probe then fetches
                // the first [PROBE] bytes and doubles as the head, saving a
                // round trip.
                val fromStart = range == null || range.startsWith("bytes=0-")
                if (fromStart && request.method == "GET") {
                    // The player reads the index from the first few KiB.
                    // The file's length comes with the probe's first answer,
                    // so the response head can go then, and the bytes as they
                    // arrive: on `<physical-tv>` the 64 KiB took 0.42-0.61 s
                    // from the play API's node, which answered in about 0.22 s
                    // (M18.3). The player then moves on, often before the
                    // 64 KiB are in: the probe finishes them anyway, on work
                    // of its own, so its connection stays open for the next
                    // request instead of closing mid-body.
                    val own = Work()
                    jobs.add(own)
                    val copying = scope.async(start = CoroutineStart.UNDISPATCHED) {
                        try {
                            download(track, 0, PROBE - 1, own, metadata = true, feed = probed)
                        } finally {
                            probed.finish()
                            jobs.remove(own)
                        }
                    }
                    probing = copying
                    job.race {
                        select<Unit> {
                            track.sized.onAwait {}
                            copying.onAwait {}
                        }
                    }
                } else {
                    probe = download(track, 0, if (fromStart) 64 * 1024 - 1L else 0L, job, metadata = true)
                    track.total = probe.total
                }
            }
            val total = track.total!!
            val (start, end) = parseRange(range, total)
            val status = if (range == null) 200 else 206
            val contentRange = if (range == null) null else "bytes $start-$end/$total"
            if (request.method == "HEAD") {
                sentHeaders = true
                job.race {
                    client.write(headBytes(status, end - start + 1, contentRange))
                    client.close()
                }
                return
            }
            // A bounded window keeps a player's open-ended ranges from
            // buffering a whole film in memory: pieces are refilled as each
            // finishes, up to [AHEAD] bytes past what the player has taken,
            // and passed on in file order at the socket's pace. Larger
            // steady pieces amortize overseas latency; the first stays small.
            val headEnd = if (probing != null) min(end, PROBE - 1) else min(end, start + 64 * 1024 - 1)
            val kept = ArrayList<Deferred<Unit>>()
            if (probing != null) {
                sentHeaders = true
                val sent = AtomicLong()
                val first = Line().also { it.add(probed) }
                job.race { client.pass(first, sent, headEnd + 1, head = headBytes(status, end - start + 1, contentRange)) }
                job.check()
                val whole = job.race { probing.await() }
                val at = sent.get()
                if (at <= headEnd) {
                    job.race { client.write(whole.bytes, at.toInt(), (headEnd + 1 - at).toInt()) }
                }
                probe = whole
            }
            val head = if (probe != null && start == 0L && probe.size > headEnd) {
                Piece(probe.bytes, (headEnd + 1).toInt(), total, probe.url)
            } else {
                download(
                    track,
                    start,
                    headEnd,
                    job,
                    preferred = track.resolver.startCandidates(),
                    startup = true,
                    priority = 220,
                    kept = kept,
                )
            }
            job.check()
            if (probing == null) {
                sentHeaders = true
                job.race { client.write(head.bytes, 0, head.size, head = headBytes(status, end - start + 1, contentRange)) }
            }
            if (!track.isAudio) pace.delivered(head.size.toLong())
            // The race's other answered copies end within moments; their
            // nodes are then measured, so the first pieces spread over them
            // and their open connections, instead of all going to the
            // winner's node on new ones.
            if (kept.isNotEmpty()) {
                job.race { withTimeoutOrNull(KEPT_WAIT_MS) { for (copy in kept) copy.await() } }
            }
            var cursor = headEnd + 1
            var index = 1
            fun pieceBudget(): Int {
                val audioBudget = max(1, min(normalLimit, ceil(concurrency / 8.0).toInt()))
                // Two audio pieces in flight let one request's round trip
                // overlap the other's transfer; video keeps its share.
                return if (track.isAudio) max(2, audioBudget) else max(1, normalLimit - audioBudget)
            }

            var budget = pieceBudget()
            var preferred = listOf(head.url)
            var primaries = emptyList<TvRipperUrl>()
            var batchIndex = 0
            var size = 64 * 1024L
            // Passed to the player, by the writer on its out thread.
            val written = AtomicLong(headEnd + 1)
            // The pieces in file order, for the writer.
            val line = Line()
            track.line = line
            var inFlight = 0
            lateinit var fill: () -> Unit
            fun enqueue() {
                if (cursor > end) return
                if (batchIndex >= primaries.size) {
                    val startupBatch = index <= budget
                    // While the player holds under [GATHER_AHEAD] seconds,
                    // as at a start or after a seek, the probe's node stays
                    // among the nodes, weighted by its speed like the rest.
                    var nodes = 0
                    preferred = if (pace.holds(GATHER_AHEAD)) {
                        track.resolver.rangeCandidates().also { nodes = it.size }
                    } else {
                        // A node with a request unanswered for long gets
                        // none of a start's pieces; it stays among their
                        // last copies (M18.3's eighth check).
                        val late = max(LATE_MS, headMs * 3)
                        val all = track.resolver.startCandidates()
                        nodes = all.size
                        all.filter { track.resolver.answerMs(it, 0.0) < late }.ifEmpty { all }
                    }
                    val proven = if (startupBatch || !pace.holds(GATHER_AHEAD)) {
                        listOf(head.url) + preferred.filter { it != head.url && track.resolver.speed(it) > 0 }
                    } else {
                        preferred
                    }
                    // One 64 KiB audio piece per round trip capped audio near
                    // 1 Mbit/s on high-latency routes. Pieces of at least
                    // 256 KiB, larger on fast connections (up to 1 MiB),
                    // amortize it.
                    // Once the player holds [GATHER_AHEAD] seconds, a video
                    // is fetched in pieces of about [HELD_SECONDS] of a
                    // connection's transfer, up to 1 MiB: each piece costs a
                    // request and its own work on the loop thread, as much
                    // as reading its body when pieces are 128 KiB (M18.5's
                    // third device check). The player then holds more than
                    // a piece's time, so none is waited on.
                    // Sized by all the nodes, the late ones too: sized by
                    // the rest, a start's pieces grew from about 0.29 MB to
                    // 0.33-0.5 MB, and resume starts reached their first
                    // frame about 0.4 s later (M18.3's ninth check).
                    val held = !track.isAudio && pace.holds(GATHER_AHEAD)
                    val heldPiece = if (held) heldPiece() else 0L
                    val window = min(
                        end - cursor + 1,
                        when {
                            track.isAudio -> budget * max(256 * 1024L, minChunk(end - cursor + 1, budget, nodes))
                            held -> HELD_PIECES * heldPiece
                            else -> 2 * 1024 * 1024L - 64 * 1024
                        },
                    )
                    val floor = if (held) heldPiece else minChunk(window, budget, nodes)
                    val count = min(budget.toLong(), max(1L, ceil(window.toDouble() / floor).toLong())).toInt()
                    size = ceil(window.toDouble() / count).toLong()
                    primaries = assignments.assign(proven, track.resolver, count)
                    batchIndex = 0
                }
                // A player's requests are open-ended rather than SIDX
                // segments: a bounded 2 MiB video window is split over the
                // piece budget instead of upstream's 64 KiB minimum.
                val from = cursor
                // A paced piece of a very low bitrate is smaller, so the next
                // one's turn comes before the player gives up (M27.5).
                val last = min(end, cursor + (if (track.isAudio) size else min(size, pace.most())) - 1)
                val primary = primaries[batchIndex++]
                if (!track.isAudio) pace.take(last - from + 1)
                val feed = Feed(from, last)
                pieces.incrementAndGet()
                val pieceIndex = index
                val hurry = index <= budget
                val priority = if (index <= budget) 120 - min(30, index) else 55 - min(20, index % budget)
                index++
                val order = listOf(primary) + preferred.filter { it != primary }
                inFlight++
                val result = scope.async(start = CoroutineStart.UNDISPATCHED) {
                    try {
                        download(
                            track,
                            from,
                            last,
                            job,
                            preferred = order,
                            pieceIndex = pieceIndex,
                            hurry = hurry,
                            priority = priority,
                            feed = feed,
                        )
                    } finally {
                        feed.finish()
                        inFlight--
                        // Not inline: a piece of a link found dead fails
                        // before its first suspension, inside this enqueue,
                        // whose cursor hasn't moved yet. An inline fill
                        // requested the same piece again, recursing until
                        // the stack overflowed (M18's code review,
                        // 2026-12-16).
                        if (!job.cancelled) TvRipperThreads.later { fill() }
                    }
                }
                feed.result = result
                // A paced video's next piece may come after the last one in
                // flight is passed on; the writer waits for it.
                line.add(feed)
                cursor = last + 1
            }
            // Up to the budget in flight, whichever pieces finished: Dart's
            // queue refilled only as its first piece was passed on, so one
            // slow piece left the connections behind it idle (M18.5's device
            // check). Finished pieces wait for it in memory. Video waits
            // its turn once the player holds enough ([TvRipperPace]).
            fill = {
                if (!job.cancelled) {
                    budget = pieceBudget()
                    val ahead = if (track.isAudio) AUDIO_AHEAD else AHEAD
                    // A dead link's pieces would fail at once; the one that
                    // found it ends the response.
                    while (inFlight < budget && cursor <= end && cursor - written.get() < ahead && !track.dead) {
                        val wait = if (track.isAudio) 0 else pace.waitMs()
                        if (wait > 0) {
                            // Checked again at least four times a second, so
                            // a buffer that falls below the pace's level gets
                            // full speed back at once.
                            if (track.paceTimer?.isActive != true) {
                                track.paceTimer = scope.launch {
                                    delay(min(wait, 250L))
                                    if (track.request === job) {
                                        track.paceTimer = null
                                        fill()
                                    }
                                }
                            }
                            break
                        }
                        enqueue()
                    }
                }
            }

            fill()
            // Pass on each piece's bytes as they arrive. Waiting for whole
            // pieces that share a slow link with the rest in flight starved
            // playback, audio first: its 64 KiB head lasts about two seconds.
            // Once the player holds [GATHER_AHEAD] seconds, a video's bytes
            // go out [GATHER] at a time: the piece at the head arrives in
            // reads of 8-16 KiB, and one write a read doubled the CPU of the
            // writes, then the loop's (M18.5's third device check). What came
            // by [GATHER_MS] after the last write goes out as it is.
            val gathering = { !track.isAudio && pace.holds(GATHER_AHEAD) }
            val passed: (Int) -> Unit = { if (!track.isAudio) pace.delivered(it.toLong()) }
            // Each piece passed on makes room in the window for another.
            val onPiece = { TvRipperThreads.post { fill() } }
            while (true) {
                job.race { client.pass(line, written, end + 1, gathering = gathering, passed = passed, onPiece = onPiece) }
                job.check()
                if (written.get() > end) break
                // A piece that ended without all its bytes in a copy: its
                // download's error ends the response, or it holds the rest.
                val feed = line.first() ?: continue
                val piece = feed.result!!.await()
                job.check()
                if (piece.total != total) throw RipperError("Resource changed")
                val pieceEnd = feed.start + piece.size
                val at = written.get()
                if (at < pieceEnd) {
                    val skip = (at - feed.start).toInt()
                    job.race { client.write(piece.bytes, skip, piece.size - skip) }
                    written.set(pieceEnd)
                    passed(piece.size - skip)
                }
                line.next()
                fill()
            }
            job.race { client.close() }
        } catch (error: RangeException) {
            try {
                job.race {
                    client.write(headBytes(416, 0, "bytes */${track.total}"))
                    client.close()
                }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Throwable) {
            }
        } catch (error: CancellationException) {
            throw error
        } catch (error: Throwable) {
            // After the headers, the reset in finally makes a truncated byte
            // stream visible to the player instead of pretending it completed.
            // A dead link's next request, the player's retry, then gets the
            // 403 (M23.1).
            if (!sentHeaders) {
                try {
                    job.race {
                        client.write(headBytes(if (track.dead) 403 else 502, 0))
                        client.close()
                    }
                } catch (e: CancellationException) {
                    throw e
                } catch (_: Throwable) {
                }
            }
        } finally {
            job.cancel()
            jobs.remove(job)
            if (track.request === job) {
                track.request = null
                track.requestStartedAt = 0L
                track.line = null
                track.paceTimer?.cancel()
                track.paceTimer = null
            }
        }
    }

    private suspend fun respond(client: Client, status: Int) {
        try {
            client.write(headBytes(status, 0))
            client.close()
        } catch (e: CancellationException) {
            throw e
        } catch (_: IOException) {
            client.destroy()
        }
    }

    /**
     * Whether [track]'s link is dead (M23.1, `R40`): every usable candidate
     * refused this piece, or the link's `deadline` has passed and a whole
     * race, every copy of the piece tried at once, was refused. Refusals from
     * some nodes while others serve, network errors and timeouts keep their
     * retries. From here on the track answers 403 at once, and the player
     * fetches a fresh link (a new registration).
     */
    private fun dead(track: Track, refused: Set<TvRipperUrl>, wholeRace: Boolean): Boolean {
        if (!track.dead &&
            (
                wholeRace && (track.deadline?.let { it < System.currentTimeMillis() } ?: false) ||
                    track.resolver.usable().all { it in refused }
                )
        ) {
            track.dead = true
        }
        return track.dead
    }

    private class Track(val resolver: TvRipperResolver, val isAudio: Boolean, val deadline: Long?) {
        var dead = false
        var total: Long? = null
        var request: Work? = null
        var requestStartedAt = 0L
        var line: Line? = null
        var paceTimer: Job? = null
        var opened = false

        // Completed once [total] is known, from a copy's first answer.
        val sized = CompletableDeferred<Unit>()

        // Nodes not measured yet that a copy is trying now.
        val trying = HashSet<TvRipperUrl>()
    }

    internal class Piece(val bytes: ByteArray, val size: Int, val total: Long, val url: TvRipperUrl)

    /** A verified prefix of a piece: the first [length] bytes of [data], which never change. */
    internal class Prefix(val data: ByteArray, val length: Int)

    private class Resume(val length: Long) {
        var prefix: Prefix? = null

        fun keep(bytes: Prefix?) {
            if (bytes != null && bytes.length > (prefix?.length ?: 0) && bytes.length < length) prefix = bytes
        }
    }

    /**
     * One copy of a piece as it arrives. Its io thread writes the bytes, then
     * publishes them as [visible]; a writer reads up to its length and never
     * past it.
     */
    internal class Receiving {
        // From the moment this copy held a connection: when its first and
        // latest bytes arrived (ms), and how many it received itself (its
        // base excluded).
        @Volatile var startedAt = 0L
        @Volatile var answeredAt = 0L
        @Volatile var firstAt = 0L
        @Volatile var lastAt = 0L
        @Volatile var received = 0L
        @Volatile var data: ByteArray? = null

        /**
         * The bytes so far, array and length as one: the response's writer
         * reads them on another thread, and a probe clipped to a short file
         * replaces the array.
         */
        @Volatile var visible: Prefix? = null

        /** Called with the new length as bytes arrive. */
        @Volatile var onData: ((Int) -> Unit)? = null
        private var base = 0
        private var released = false

        fun prepare(size: Int, prefix: Prefix?) {
            val bytes = ByteArray(size)
            if (prefix != null) System.arraycopy(prefix.data, 0, bytes, 0, prefix.length)
            synchronized(this) {
                base = prefix?.length ?: 0
                released = false
                data = bytes
                visible = Prefix(bytes, base)
            }
        }

        fun add(newLength: Int, count: Int, atMs: Long) {
            if (received == 0L) firstAt = atMs
            lastAt = atMs
            received += count
            val callback = synchronized(this) {
                val bytes = data ?: return
                if (released) return
                visible = Prefix(bytes, newLength)
                onData
            }
            callback?.invoke(newLength)
        }

        fun clear() {
            synchronized(this) {
                visible = if (released) null else data?.let { Prefix(it, base) }
            }
        }

        /** Drops this losing replica's buffer once its piece has ended (M27.11). */
        fun release() {
            synchronized(this) {
                released = true
                data = null
                visible = null
                onData = null
            }
        }

        fun snapshot(): Prefix? = visible
    }

    internal class View(val bytes: ByteArray, val offset: Int, val count: Int)

    /**
     * A piece still downloading, from file offset [start] to [end], readable
     * up to its furthest copy. Every copy holds a verified prefix of the
     * same bytes. The loop adds copies; the response's writer reads them on
     * an out thread.
     */
    internal class Feed(val start: Long, val end: Long) {
        private val replicas = CopyOnWriteArrayList<Receiving>()

        /** Every copy has ended, with the piece or without. */
        @Volatile var done = false

        /** The download, for a piece that ends without all its bytes in a copy. */
        var result: Deferred<Piece>? = null

        /** The length a copy must reach to wake the writer; 0 for any. */
        @Volatile var wake = 0

        /** The writer's thread while it waits for this piece's bytes. */
        @Volatile var reader: Thread? = null

        internal val replicaCount: Int get() = replicas.size

        fun add(replica: Receiving) {
            replicas.add(replica)
            replica.onData = { length ->
                val wake = wake
                if (wake == 0 || length >= wake) reader?.let(LockSupport::unpark)
            }
        }

        fun finish() {
            // Keep only the single longest replica with bytes and free every
            // losing replica's buffer right away (M27.11). Remove losers first
            // so the winner stays visible in [replicas] throughout.
            val snapshot = replicas.toList()
            var winner: Receiving? = null
            var longest = -1
            for (replica in snapshot) {
                val length = replica.visible?.length ?: -1
                if (length > longest) {
                    longest = length
                    winner = replica
                }
            }
            for (replica in snapshot) {
                if (replica !== winner) {
                    replicas.remove(replica)
                    replica.release()
                }
            }
            if (winner != null) {
                winner.onData = null
                if (longest <= 0) {
                    replicas.remove(winner)
                    winner.release()
                }
            }
            done = true
            reader?.let(LockSupport::unpark)
        }

        /** Bytes from file offset [position] on, if any have arrived. */
        fun from(position: Long): View? {
            val offset = (position - start).toInt()
            var best: ByteArray? = null
            var most = offset
            for (replica in replicas) {
                val seen = replica.visible ?: continue
                if (seen.length > most) {
                    most = seen.length
                    best = seen.data
                }
            }
            return best?.let { View(it, offset, most - offset) }
        }
    }

    /**
     * A response's pieces in file order, for its writer ([Client.pass]): the
     * loop adds each piece as it requests it, and the writer takes it off
     * once the player has all its bytes.
     */
    private class Line {
        private val feeds = ConcurrentLinkedQueue<Feed>()

        /** The writer's thread while it passes this line on. */
        @Volatile var writer: Thread? = null

        /** Set by [nudgeForSeek] to flush gathered bytes without waiting for [GATHER]. */
        @Volatile var flush = false

        fun add(feed: Feed) {
            feeds.add(feed)
            writer?.let(LockSupport::unpark)
        }

        fun first(): Feed? = feeds.peek()

        fun next() {
            feeds.poll()
        }
    }

    /** One connection's request to a CDN, which any thread can abort. */
    private class Call {
        val startedAt = System.nanoTime()
        @Volatile var connectedAt = 0L
        @Volatile var headAt = 0L
        @Volatile var lastAt = 0L
        @Volatile var received = 0L
        @Volatile var reason = 0
        @Volatile var done = false
        @Volatile var http: okhttp3.Call? = null
        @Volatile var response: Response? = null

        fun elapsedMicros() = (System.nanoTime() - startedAt) / 1000

        fun abort(why: Int) {
            if (done) return
            if (reason == 0) reason = why
            // Off the loop: closing a socket can wait on its lock. Only
            // cancel() may cross threads; the reader closes the response.
            val http = http ?: return
            TvRipperThreads.io.execute {
                try {
                    http.cancel()
                } catch (_: RuntimeException) {
                }
            }
        }

        /** On an io thread: closes the response once no read holds it. */
        fun closeResponse() {
            synchronized(this) {
                try {
                    response?.close()
                } catch (_: Exception) {
                }
            }
        }

        fun failure(error: IOException): IOException = when (reason) {
            TIMEOUT -> RipperTimeout("No answer from the CDN in time")
            DEADLINE -> RipperError("Range attempt timed out")
            CANCELLED -> RipperError("Download cancelled")
            else -> if (error is SocketTimeoutException) RipperTimeout(error.message ?: "Timed out") else error
        }
    }

    /** Dart's `_Job`: a cancellable unit of work, with its children and requests. */
    private class Work {
        val calls = HashSet<Call>()
        val children = HashSet<Work>()
        val listeners = LinkedHashSet<() -> Unit>()
        var cancelled = false

        /** [block]'s result, unless this work is cancelled first. */
        suspend fun <T> race(block: suspend () -> T): T {
            check()
            val stop = CompletableDeferred<Unit>()
            val listener: () -> Unit = { stop.complete(Unit) }
            listeners.add(listener)
            try {
                return coroutineScope {
                    val operation = async { block() }
                    select {
                        operation.onAwait { it }
                        stop.onAwait {
                            operation.cancel()
                            throw RipperError("Cancelled")
                        }
                    }
                }
            } finally {
                listeners.remove(listener)
            }
        }

        fun check() {
            if (cancelled) throw RipperError("Download cancelled")
        }

        fun cancel() {
            if (cancelled) return
            cancelled = true
            for (listener in listeners.toList()) listener()
            for (call in calls.toList()) call.abort(CANCELLED)
            for (child in children.toList()) child.cancel()
        }
    }

    private class Waiter(val rescue: Boolean, val priority: Int, val sequence: Int) {
        val ready = CompletableDeferred<Unit>()
    }

    /** The player's side of one connection. */
    private inner class Client(private val socket: Socket) {
        private var peerGone = false
        private var onClose: (() -> Unit)? = null

        fun destroy() {
            try {
                socket.close()
            } catch (_: IOException) {
            }
        }

        /** On the loop: the player closed its side. */
        fun peerClosed() {
            peerGone = true
            onClose?.invoke()
        }

        fun onPeerClosed(listener: () -> Unit) {
            onClose = listener
            if (peerGone) listener()
        }

        /** [bytes] on an out thread, after the response's [head] if given, in one hop. */
        suspend fun write(bytes: ByteArray, offset: Int = 0, count: Int = bytes.size, head: ByteArray? = null) {
            writes.incrementAndGet()
            blocking(::destroy, TvRipperThreads.out) {
                val out = socket.getOutputStream()
                if (head != null) out.write(head)
                out.write(bytes, offset, count)
                out.flush()
            }
        }

        /**
         * On an out thread: passes [line]'s pieces to the player as their
         * bytes arrive, from [written] up to [until], after [head] if given.
         * Returns there, or at a piece that ended without all its bytes in a
         * copy, whose result the loop then reads. [gathering] says when to
         * wait for [GATHER] bytes, or a piece's end, before a write, for
         * [GATHER_MS] after the last one at most.
         *
         * Off the loop thread: on `<physical-tv>` a start keeps all four
         * cores busy, and with each write a hop from the loop, a 4K start's
         * video waited 1.1-1.4 s a MiB between arriving and reaching the
         * player, behind the loop's races and timers (M18.3's fifth check).
         */
        suspend fun pass(
            line: Line,
            written: AtomicLong,
            until: Long,
            head: ByteArray? = null,
            gathering: () -> Boolean = { false },
            passed: (Int) -> Unit = {},
            onPiece: () -> Unit = {},
        ) {
            val stopped = AtomicBoolean()
            blocking(
                {
                    stopped.set(true)
                    destroy()
                    line.writer?.let(LockSupport::unpark)
                },
                TvRipperThreads.out,
            ) {
                val me = Thread.currentThread()
                line.writer = me
                var feed: Feed? = null
                try {
                    val out = socket.getOutputStream()
                    if (head != null) {
                        writes.incrementAndGet()
                        out.write(head)
                        out.flush()
                    }
                    var position = written.get()
                    var wroteAt = pace.now()
                    while (position < until) {
                        if (stopped.get()) throw IOException("Cancelled")
                        // The reader is set before the bytes are read, so a
                        // copy's next bytes always wake it.
                        val next = line.first()
                        if (next !== feed) {
                            feed?.reader = null
                            feed = next
                            next?.reader = me
                        }
                        if (feed == null) {
                            LockSupport.parkNanos(line, WAIT_NANOS)
                            continue
                        }
                        val target = min(feed.end + 1, until)
                        // Read before the bytes: a piece that has ended has
                        // all of them in its copies.
                        val ended = feed.done
                        val view = feed.from(position)
                        val count = if (view == null) 0 else min(view.count.toLong(), target - position).toInt()
                        val flush = line.flush
                        // A piece that comes slowly held its bytes back until
                        // the player's 8 s read timeout, and all that was
                        // fetched ahead was fetched again (M27.5). One write
                        // each [GATHER_MS] keeps the player reading.
                        val gather = if (!flush && gathering() && pace.now() - wroteAt < GATHER_MS) {
                            min(GATHER.toLong(), target - position).toInt()
                        } else {
                            1
                        }
                        if (view != null && count > 0 && (count >= gather || ended)) {
                            if (flush) line.flush = false
                            feed.wake = 0
                            writes.incrementAndGet()
                            out.write(view.bytes, view.offset, count)
                            out.flush()
                            wroteAt = pace.now()
                            position += count
                            written.set(position)
                            passed(count)
                            if (position > feed.end) {
                                line.next()
                                onPiece()
                            }
                        } else if (ended) {
                            return@blocking
                        } else {
                            feed.wake = if (gather > 1) (position - feed.start).toInt() + gather else 0
                            LockSupport.parkNanos(feed, WAIT_NANOS)
                        }
                    }
                } finally {
                    feed?.reader = null
                    line.writer = null
                }
            }
        }

        suspend fun close() {
            blocking(::destroy, TvRipperThreads.out) {
                socket.getOutputStream().flush()
                socket.shutdownOutput()
                socket.close()
            }
        }
    }

    /** A player's request: its method, path and Range header. */
    private class Request(val method: String, val path: String, val range: String?) {
        companion object {
            fun read(input: InputStream): Request? {
                val lines = ArrayList<String>()
                val line = StringBuilder()
                var total = 0
                while (true) {
                    val c = input.read()
                    if (c < 0) return null
                    if (++total > 16 * 1024) return null
                    if (c == '\n'.code) {
                        val text = line.toString().trimEnd('\r')
                        line.setLength(0)
                        if (text.isEmpty()) {
                            if (lines.isEmpty()) continue
                            break
                        }
                        lines.add(text)
                    } else {
                        line.append(c.toChar())
                    }
                }
                val parts = lines.first().split(' ')
                if (parts.size < 2) return null
                var target = parts[1]
                if (target.contains("://")) target = target.substringAfter("://").let { "/" + it.substringAfter('/', "") }
                val path = target.substringBefore('?').substringBefore('#')
                var range: String? = null
                for (header in lines.drop(1)) {
                    val colon = header.indexOf(':')
                    if (colon > 0 && header.substring(0, colon).trim().equals("range", ignoreCase = true)) {
                        range = header.substring(colon + 1).trim()
                        break
                    }
                }
                return Request(parts[0], path, range)
            }
        }
    }

    companion object {
        private const val TAG = "TvRipper"

        // The time a request got its connection, new or idle, for the
        // watchdog's 15 s.
        private val connected = object : EventListener() {
            override fun connectionAcquired(call: okhttp3.Call, connection: Connection) {
                call.request().tag(Call::class.java)?.connectedAt = System.nanoTime()
            }
        }

        private val sharedDns = TvRipperDns()

        /** Clears cached failed hostname lookups after a network change (M27.11). */
        internal fun clearDnsCache() {
            sharedDns.clear()
        }

        /**
         * One client for every session, whose pool keeps each idle connection
         * 120 s, as Dart's kept them 15 s. Android's HttpURLConnection keeps 5
         * idle connections for the whole app, a limit set before the app
         * starts, so on `<physical-tv>` most pieces paid a new TLS handshake
         * (M18.5's device check). HTTP/1.1 only: the ripper's speed comes from
         * many connections, which HTTP/2 would fold into one.
         */
        private val client: OkHttpClient by lazy {
            OkHttpClient.Builder()
                .protocols(listOf(Protocol.HTTP_1_1))
                .dns(sharedDns)
                .connectionPool(ConnectionPool(256, 120, TimeUnit.SECONDS))
                .connectTimeout(5_500, TimeUnit.MILLISECONDS)
                .readTimeout(15_000, TimeUnit.MILLISECONDS)
                .eventListener(connected)
                .build()
        }

        /** Shared OkHttp client for live playlists and segments, reusing [client]'s connection pool. */
        internal val liveClient: OkHttpClient by lazy {
            client.newBuilder()
                .connectTimeout(TvLiveAccel.FIRST_BYTE_TIMEOUT_MS, TimeUnit.MILLISECONDS)
                .readTimeout(TvLiveAccel.FIRST_BYTE_TIMEOUT_MS, TimeUnit.MILLISECONDS)
                .followRedirects(true)
                .eventListener(EventListener.NONE)
                .build()
        }
        private const val TIMEOUT = 1
        private const val DEADLINE = 2
        private const val CANCELLED = 3

        // Bytes a track fetches past what its player has taken: Media3's
        // buffer takes the Java heap's room but 64 MB on `<physical-tv>`
        // (M21.7), so the ripper keeps to a few seconds of video and about
        // a minute of audio.
        private const val AHEAD = 12L * 1024 * 1024
        private const val GATHER = 256 * 1024

        // How long gathered bytes wait after the last write. The writer looks
        // every [WAIT_NANOS], so they go out within 3 s.
        private const val GATHER_MS = 2_500L

        // A writer's wait between checks when no bytes wake it.
        private const val WAIT_NANOS = 250_000_000L
        private const val GATHER_AHEAD = 10.0
        private const val HELD_SECONDS = 2.0
        private const val HELD_PIECES = 4
        private const val AUDIO_AHEAD = 2L * 1024 * 1024
        private const val WARM_NODES = 3
        private const val WARM_PER_NODE = 2
        private const val WARM_TIMEOUT_MS = 3_000L

        // Connections opened to the opener; both tracks share them. In the
        // seventh check a start at a resume position used about 20 to it in
        // the first second, 7–9 of them reused.
        private const val WARM_OPENER = 8
        private const val KEPT_WAIT_MS = 300L

        // How long a node's request may wait for an answer before a start's
        // pieces leave the node out, at least.
        private const val LATE_MS = 1500.0

        // How long a replaced session serves the player at most.
        private const val REPLACED_MS = 10_000L

        // The probe of a track opened from byte 0, which doubles as its
        // head. Before it lets go of that request, the player reads a little
        // past the index: 3,412 bytes past 64 KiB for a 1080p video on
        // `<physical-tv>`, so with a 64 KiB probe it waited for the next
        // piece's round trip, 0.14-0.26 s after its head (M18.3's sixth
        // check), where direct lets go 0.12-0.14 s after enabling video.
        private const val PROBE = 128 * 1024L

        // How long every copy of a piece may send nothing, while the player
        // waits on it, before the piece goes to the next nodes.
        private const val SILENT_MS = 2000.0

        // When the player holds GATHER_AHEAD or more, only the head-of-line
        // piece rescues after this silence (if untried nodes remain), so the
        // next nodes take over before Media3's 8 s read timeout (NS-2).
        private const val HEAD_SILENT_MS = 5000.0
        private const val TRICKLE_MAX_BPS = 96 * 1024.0
        private const val TRICKLE_SHARE = 0.15
        private val CONTENT_RANGE = Regex("""bytes (\d+)-(\d+)/(\d+)""")
        private val RANGE = Regex("""bytes=(\d*)-(\d*)""")

        /** The answers by which a CDN refuses a link, as opposed to failing. */
        private val REFUSALS = setOf(403, 404, 410)

        private val REASONS = mapOf(
            200 to "OK",
            206 to "Partial Content",
            403 to "Forbidden",
            404 to "Not Found",
            405 to "Method Not Allowed",
            416 to "Range Not Satisfiable",
            502 to "Bad Gateway",
        )

        private fun headBytes(status: Int, length: Long, contentRange: String? = null): ByteArray = buildString {
            append("HTTP/1.1 ").append(status).append(' ').append(REASONS[status] ?: "Error").append("\r\n")
            append("Content-Type: application/octet-stream\r\n")
            append("Accept-Ranges: bytes\r\n")
            append("Content-Length: ").append(length).append("\r\n")
            if (contentRange != null) append("Content-Range: ").append(contentRange).append("\r\n")
            append("Connection: close\r\n\r\n")
        }.toByteArray(Charsets.US_ASCII)

        /**
         * When a play link stops working: the latest `deadline` (seconds since
         * the epoch) in [urls]' queries, in milliseconds, or null if none names one.
         */
        fun deadlineOf(urls: Iterable<TvRipperUrl>): Long? {
            var latest: Long? = null
            for (url in urls) {
                // A malformed query names no deadline.
                val seconds = url.queryParameters()?.get("deadline")?.trim()?.toLongOrNull()
                if (seconds != null && seconds > (latest ?: 0)) latest = seconds
            }
            return latest?.times(1000)
        }

        /** The bytes a Range header asks of a file of [total] bytes, ends included. */
        fun parseRange(value: String?, total: Long): Pair<Long, Long> {
            if (value == null) return 0L to total - 1
            val match = RANGE.matchEntire(value)
            val from = match?.groupValues?.get(1) ?: ""
            val to = match?.groupValues?.get(2) ?: ""
            if (match == null || (from.isEmpty() && to.isEmpty())) throw RangeException("Invalid Range")
            val start: Long
            val end: Long
            try {
                if (from.isEmpty()) {
                    val suffix = to.toLong()
                    if (suffix <= 0) throw RangeException("Invalid suffix")
                    start = max(0, total - suffix)
                    end = total - 1
                } else {
                    start = from.toLong()
                    end = if (to.isEmpty()) total - 1 else min(to.toLong(), total - 1)
                }
            } catch (_: NumberFormatException) {
                throw RangeException("Invalid Range")
            }
            if (start >= total || end < start) throw RangeException("Unsatisfiable Range")
            return start to end
        }
    }
}
