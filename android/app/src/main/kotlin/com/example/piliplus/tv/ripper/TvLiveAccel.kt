package com.example.piliplus.tv.ripper

import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.URI
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadFactory
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.min
import kotlin.math.pow

/*
 * Live acceleration for ExoPlayer's live rooms (docs/tv/PLAN.md, M19.2): a
 * port of the live module of MrTangLuyao/Bilibili-thread-ripper
 * (`src/live-core.js` and `src/live-hook.js`, version 2026.12.1.1, MIT;
 * docs/licenses/bilibili-thread-ripper.txt). A room on HLS fMP4 whose stream
 * is faster than one connection from here falls out of Bilibili's
 * seven-second window, since Media3 loads one segment at a time. Here every
 * segment the playlist announces is fetched ahead, three at a time, each on
 * the best of Bilibili's own nodes with a second copy on another node when
 * the first is slow (the hedge), and the player's request is served from
 * that cache. Anything else, and any failure here, goes out as Media3 makes
 * it.
 *
 * Pure JVM (no Android or Media3), so `TvLiveAccelTest` runs on the JVM;
 * `TvRipperLive` serves it over loopback for both ExoPlayer and mpv.
 */

/** The URL rules of BTR's `live-core.js`. */
object TvLiveRules {
    private val LIVE_HOST = Regex("""(?:^|\.)bilivideo\.(?:com|cn|net)$""", RegexOption.IGNORE_CASE)
    private val P2P_HOST = Regex(
        """(?:^|\.)(?:mcdn\.bilivideo\.(?:com|cn|net)|szbdyd\.com|nexusedgeio\.com|ahdohpiechei\.com)$""",
        RegexOption.IGNORE_CASE,
    )
    private val PROXY_WRAP = Regex(
        """^(https?:)//[\w.-]+\.smtcdns\.(?:net|com)/([\w-]+\.bilivideo\.(?:com|cn|net))(/.*)$""",
        RegexOption.IGNORE_CASE,
    )
    private val SEGMENT_NUMBER = Regex("""(\d+)\.m4s$""", RegexOption.IGNORE_CASE)
    private val END_LIST = Regex("""^#EXT-X-ENDLIST\b""", RegexOption.MULTILINE)
    private val VOD_TYPE = Regex("""^#EXT-X-PLAYLIST-TYPE:\s*VOD\b""", setOf(RegexOption.MULTILINE, RegexOption.IGNORE_CASE))
    private val URI_ATTR = Regex("""URI="([^"]+)"""")

    /**
     * Bilibili's own nodes that serve fMP4 live segments for any room, which
     * BTR found by probing (2026-09). The FLV and TS lines' nodes answer 403.
     */
    val KNOWN_FMP4_HOSTS = listOf(
        "d1--cn-gotcha204.bilivideo.com",
        "d1--cn-gotcha208.bilivideo.com",
        "d1--ov-gotcha208.bilivideo.com",
        "d1--ov-gotcha208b.bilivideo.com",
    )

    private fun uri(url: String): URI? = try {
        URI(url)
    } catch (_: Exception) {
        null
    }

    private fun isLive(u: URI?): Boolean =
        u != null && u.scheme.equals("https", true) && LIVE_HOST.containsMatchIn(u.host ?: "")

    /** A live fMP4 segment (or init segment) on a Bilibili node. */
    fun isSegment(url: String): Boolean {
        val u = uri(url)
        val path = u?.rawPath ?: return false
        return isLive(u) && path.contains("/live-bvc/") && path.endsWith(".m4s", true)
    }

    /** A live playlist on a Bilibili node. */
    fun isPlaylist(url: String): Boolean {
        val u = uri(url)
        return isLive(u) && (u?.rawPath ?: "").endsWith(".m3u8", true)
    }

    /** A P2P or PCDN node, which isn't trusted as an origin. */
    fun isP2p(url: String): Boolean {
        val host = uri(url)?.host ?: return false
        return P2P_HOST.containsMatchIn(host) || host.substringBefore('.').contains("302")
    }

    /** A URL wrapped by a relay (`*.smtcdns.net/<node>/…`), unwrapped. */
    fun unwrap(url: String): String {
        val m = PROXY_WRAP.find(url) ?: return url
        return m.groupValues[1] + "//" + m.groupValues[2] + m.groupValues[3]
    }

    /** [url] on [host], its path and query kept, with no port. */
    fun swapHost(url: String, host: String): String {
        val u = URI(url)
        return URI(u.scheme, u.rawUserInfo, host, -1, null, null, null).toString() +
            (u.rawPath ?: "") + (u.rawQuery?.let { "?$it" } ?: "")
    }

    fun hostOf(url: String): String? = uri(url)?.host

    /** The stream a URL belongs to: its host and directory. */
    fun directoryOf(url: String): String? {
        val u = uri(url) ?: return null
        val path = u.rawPath ?: return null
        return "${u.host}${path.substringBeforeLast('/')}/"
    }

    /**
     * A finished recording rather than a live window: the playlist says it
     * ends, or calls itself VOD (BTR 2026.12.1.1). Prefetching "the announced
     * window" of one would queue hours of segments, so it is left alone.
     */
    fun isVodPlaylist(text: String): Boolean = END_LIST.containsMatchIn(text) || VOD_TYPE.containsMatchIn(text)

    /** One segment of a playlist, with the number its name ends in. */
    data class Segment(val url: String, val num: Long)

    data class Playlist(val mapUrl: String?, val segments: List<Segment>) {
        val lastNum: Long get() = segments.lastOrNull()?.num ?: -1
    }

    /** Result of [rewritePlaylist]: rewritten playlist text, whether live fMP4 acceleration applies, and the parsed playlist when so. */
    data class RewriteResult(val text: String, val accelerated: Boolean, val parsed: Playlist?)

    private fun resolveUriAttr(line: String, base: URI, transform: ((String) -> String)? = null): String =
        URI_ATTR.replace(line) { m ->
            val resolved = try {
                base.resolve(m.groupValues[1]).toString()
            } catch (_: Exception) {
                m.groupValues[1]
            }
            val mapped = transform?.invoke(resolved) ?: resolved
            """URI="$mapped""""
        }

    /**
     * Rewrites an HLS playlist fetched from [playlistUrl]:
     * 1. VOD (`#EXT-X-ENDLIST` or `#EXT-X-PLAYLIST-TYPE:VOD`): resolves relative URIs to upstream.
     * 2. Multivariant (`#EXT-X-STREAM-INF`): rewrites variant URI lines via [mapVariant] (or absolute upstream URL) and resolves tag `URI="..."` attributes.
     * 3. Non-fMP4 / unparseable (e.g. TS): resolves relative URIs to upstream.
     * 4. Live fMP4 media playlist: preserves all tags verbatim, maps `#EXT-X-MAP` (when [isSegment] after [unwrap]) and every segment URI line via [mapSegment], and resolves `#EXT-X-KEY`/`#EXT-X-MEDIA` `URI="..."`.
     */
    fun rewritePlaylist(
        text: String,
        playlistUrl: String,
        mapSegment: (String) -> String,
        mapVariant: ((String) -> String)? = null,
    ): RewriteResult {
        val base = uri(playlistUrl) ?: return RewriteResult(text, accelerated = false, parsed = null)
        fun resolve(raw: String): String = try {
            base.resolve(raw).toString()
        } catch (_: Exception) {
            raw
        }

        if (isVodPlaylist(text)) {
            val resolved = text.lineSequence().joinToString("\n") { raw ->
                val line = raw.trim()
                when {
                    line.isEmpty() -> raw
                    line.startsWith("#EXT-X-MAP") ||
                        line.startsWith("#EXT-X-KEY") ||
                        line.startsWith("#EXT-X-MEDIA") -> resolveUriAttr(raw, base)
                    line.startsWith("#") -> raw
                    else -> resolve(line)
                }
            }
            return RewriteResult(resolved, accelerated = false, parsed = null)
        }

        if (text.contains("#EXT-X-STREAM-INF")) {
            var nextIsVariant = false
            val rewritten = text.lineSequence().joinToString("\n") { raw ->
                val line = raw.trim()
                when {
                    line.isEmpty() -> raw
                    line.startsWith("#EXT-X-STREAM-INF") -> {
                        nextIsVariant = true
                        raw
                    }
                    line.startsWith("#EXT-X-MEDIA") ||
                        line.startsWith("#EXT-X-I-FRAME-STREAM-INF") -> resolveUriAttr(raw, base)
                    line.startsWith("#") -> raw
                    nextIsVariant -> {
                        nextIsVariant = false
                        val absUrl = resolve(line)
                        mapVariant?.invoke(absUrl) ?: absUrl
                    }
                    else -> resolve(line)
                }
            }
            return RewriteResult(rewritten, accelerated = false, parsed = null)
        }

        val parsed = parsePlaylist(text, playlistUrl) ?: run {
            val resolved = text.lineSequence().joinToString("\n") { raw ->
                val line = raw.trim()
                when {
                    line.isEmpty() -> raw
                    line.startsWith("#EXT-X-MAP") ||
                        line.startsWith("#EXT-X-KEY") ||
                        line.startsWith("#EXT-X-MEDIA") -> resolveUriAttr(raw, base)
                    line.startsWith("#") -> raw
                    else -> resolve(line)
                }
            }
            return RewriteResult(resolved, accelerated = false, parsed = null)
        }

        val rewritten = text.lineSequence().joinToString("\n") { raw ->
            val line = raw.trim()
            when {
                line.isEmpty() -> raw
                line.startsWith("#EXT-X-MAP") -> resolveUriAttr(raw, base) { absUrl ->
                    if (isSegment(unwrap(absUrl))) mapSegment(absUrl) else absUrl
                }
                line.startsWith("#EXT-X-KEY") ||
                    line.startsWith("#EXT-X-MEDIA") -> resolveUriAttr(raw, base)
                line.startsWith("#") -> raw
                else -> mapSegment(resolve(line))
            }
        }
        return RewriteResult(rewritten, accelerated = true, parsed = parsed)
    }

    /**
     * A live media playlist in fMP4 (an `#EXT-X-MAP` and only `.m4s`
     * segments), its URLs resolved against [playlistUrl]; `null` for a
     * multivariant playlist, TS, or anything that doesn't parse.
     */
    fun parsePlaylist(text: String, playlistUrl: String): Playlist? {
        if (text.contains("#EXT-X-STREAM-INF") || !text.contains("#EXT-X-MAP")) return null
        val base = uri(playlistUrl) ?: return null
        return try {
            var map: String? = null
            val segments = mutableListOf<Segment>()
            for (raw in text.lineSequence()) {
                val line = raw.trim()
                if (line.isEmpty()) continue
                if (line.startsWith("#EXT-X-MAP")) {
                    Regex("""URI="([^"]+)"""").find(line)?.let { map = base.resolve(it.groupValues[1]).toString() }
                    continue
                }
                if (line.startsWith("#")) continue
                val url = base.resolve(line).toString()
                val num = SEGMENT_NUMBER.find(uri(url)?.rawPath ?: "")?.groupValues?.get(1)?.toLongOrNull()
                    ?: return null
                segments += Segment(url, num)
            }
            if (segments.isEmpty()) null else Playlist(map, segments)
        } catch (_: Exception) {
            null
        }
    }

    /**
     * The segment after [last], named by the next number: fetched before the
     * playlist announces it. None when [last] has a query: a signed segment
     * can have a different one for every number (BTR 2026.12.1.1).
     */
    fun nextSegment(last: Segment): String? {
        if (!uri(last.url)?.rawQuery.isNullOrEmpty()) return null
        val name = "${last.num}.m4s"
        val at = last.url.lastIndexOf(name)
        if (at < 0) return null
        return last.url.substring(0, at) + "${last.num + 1}.m4s" + last.url.substring(at + name.length)
    }
}

/**
 * The nodes for one stream, ranked as BTR's: those that answered first, then
 * by first-byte time, then by speed. A failure blocks a node for 3, 6, then
 * 12 s; two failures with no bytes ban it for the stream.
 */
class TvLiveHostPool(private val now: () -> Long) {
    class Host(val name: String) {
        var proven = false
        var fbMs = 0.0
        var bps = 0.0
        var failures = 0
        var blockedUntil = 0L
        var emptyReplies = 0
        var banned = false
    }

    private val hosts = LinkedHashMap<String, Host>()

    @Synchronized
    fun add(name: String, proven: Boolean) {
        val host = hosts.getOrPut(name.lowercase()) { Host(name.lowercase()) }
        if (proven) host.proven = true
    }

    @Synchronized
    fun names(): List<String> = hosts.keys.toList()

    @Synchronized
    fun host(name: String): Host? = hosts[name.lowercase()]

    @Synchronized
    fun unproven(): List<String> = hosts.values.filter { !it.proven && !it.banned }.map { it.name }

    /** The best [n] nodes; blocked or banned ones only when nothing else is left. */
    @Synchronized
    fun pick(n: Int): List<String> {
        val t = now()
        val all = hosts.values.toList()
        val open = all.filter { !it.banned && it.blockedUntil <= t }
        val usable = when {
            open.isNotEmpty() -> open
            all.any { !it.banned } -> all.filter { !it.banned }
            else -> all
        }
        return usable
            .sortedWith(
                compareBy<Host>(
                    { if (it.proven) 0 else 1 },
                    { if (it.fbMs > 0) it.fbMs else 9e9 },
                    { -it.bps },
                ),
            )
            .take(n)
            .map { it.name }
    }

    @Synchronized
    fun success(name: String, fbMs: Double, bps: Double) {
        val h = hosts[name.lowercase()] ?: return
        h.fbMs = if (h.fbMs > 0) h.fbMs * 0.6 + fbMs * 0.4 else fbMs
        if (bps > 0) h.bps = if (h.bps > 0) h.bps * 0.6 + bps * 0.4 else bps
        h.proven = true
        h.failures = 0
        h.blockedUntil = 0
        h.emptyReplies = 0
        h.banned = false
    }

    /** A failure that got [bytes] before it ended. */
    @Synchronized
    fun failure(name: String, bytes: Long) {
        val h = hosts[name.lowercase()] ?: return
        h.failures += 1
        h.blockedUntil = now() + min(20_000.0, 1500.0 * 2.0.pow(min(h.failures, 3))).toLong()
        if (bytes == 0L) {
            h.emptyReplies += 1
            if (h.emptyReplies >= 2) h.banned = true
        }
    }
}

/** One request in flight, which another thread can cancel. */
class TvLiveCall {
    @Volatile
    var cancelled = false
        private set

    /** When the first byte came, by the accelerator's clock; 0 before. */
    @Volatile
    var firstByteAt = 0L

    @Volatile
    private var onCancel: (() -> Unit)? = null

    fun onCancel(action: () -> Unit) {
        onCancel = action
        if (cancelled) action()
    }

    fun cancel() {
        cancelled = true
        onCancel?.invoke()
    }
}

/** A failed request: its HTTP status (0 for none) and the bytes it got. */
class TvLiveFetchException(
    message: String,
    val status: Int = 0,
    val bytes: Long = 0,
) : IOException(message)

/** How the accelerator fetches; [TvLiveOkHttp] on the device, a fake in tests. */
fun interface TvLiveFetcher {
    /**
     * The body of [url], whole; [range] for a probe. Sets [TvLiveCall.firstByteAt]
     * and throws [TvLiveFetchException]. [TvLiveCall.cancel] stops it.
     */
    fun fetch(url: String, range: String?, call: TvLiveCall): ByteArray
}

/** [TvLiveFetcher] over OkHttp, sharing the ripper's connection pool. */
class TvLiveOkHttp(
    private val client: OkHttpClient,
    private val headers: Map<String, String>,
    private val now: () -> Long,
) : TvLiveFetcher {
    override fun fetch(url: String, range: String?, call: TvLiveCall): ByteArray {
        if (call.cancelled) throw TvLiveFetchException("cancelled")
        val builder = Request.Builder().url(url)
        for ((k, v) in headers) builder.header(k, v)
        builder.header("Accept-Encoding", "identity")
        if (range != null) builder.header("Range", range)
        val okCall = client.newCall(builder.build())
        call.onCancel { okCall.cancel() }
        var got = 0L
        try {
            if (call.cancelled) throw TvLiveFetchException("cancelled")
            okCall.execute().use { response ->
                val status = response.code
                if (status != 200 && status != 206) {
                    throw TvLiveFetchException("HTTP $status", status)
                }
                var expected = response.header("Content-Length")?.toLongOrNull() ?: -1L
                if (status == 206 && range == null) {
                    // A whole segment asked for: a part of it isn't one.
                    val m = CONTENT_RANGE.find(response.header("Content-Range") ?: "")
                        ?: throw TvLiveFetchException("206 without Content-Range", status)
                    val (start, end, total) = m.destructured
                    if (start.toLong() != 0L || end.toLong() != total.toLong() - 1) {
                        throw TvLiveFetchException("only part of the segment", status)
                    }
                    expected = total.toLong()
                }
                val out = ByteArrayOutputStream(if (expected in 1..64_000_000) expected.toInt() else 1 shl 20)
                response.body.byteStream().use { input ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        if (got == 0L && n > 0) call.firstByteAt = now()
                        out.write(buffer, 0, n)
                        got += n
                    }
                }
                if (got == 0L) throw TvLiveFetchException("empty", status)
                if (expected >= 0 && got != expected) {
                    throw TvLiveFetchException("got $got of $expected bytes", status, got)
                }
                return out.toByteArray()
            }
        } catch (e: TvLiveFetchException) {
            throw e
        } catch (e: IOException) {
            throw TvLiveFetchException(if (call.cancelled) "cancelled" else e.toString(), 0, got)
        }
    }

    companion object {
        private val CONTENT_RANGE = Regex("""bytes (\d+)-(\d+)/(\d+)""")
    }
}

/**
 * The accelerator for one open of a live room. [onPlaylist] reads each
 * playlist Media3 loads and fetches what it announces; [fetch] answers the
 * player's request for a segment, or `null` to let it go out as it is.
 */
class TvLiveAccel(
    private val fetcher: TvLiveFetcher,
    /** The user's 自定义节点, or BTR's known fMP4 nodes when none of them serves live. */
    extraHosts: List<String>,
    private val now: () -> Long = { System.nanoTime() / 1_000_000 },
    private val log: (String) -> Unit = {},
    private val threads: ThreadFactory = THREADS,
) {
    companion object {
        const val HEDGE_MS = 400L
        const val URGENT_HEDGE_MS = 150L
        const val SPECULATIVE_HEDGE_MS = HEDGE_MS * 3
        const val FIRST_BYTE_TIMEOUT_MS = 2500L
        const val SEGMENT_TIMEOUT_MS = 8000L
        const val PROBE_TIMEOUT_MS = 4000L
        const val PREFETCH = 3
        const val QUEUE_LIMIT = 16
        const val SPECULATIVE_MISSES = 6
        const val CACHE_LIMIT = 32
        const val CACHE_TTL_MS = 45_000L
        const val CACHE_BYTES = 32L shl 20

        /** Segments fetched from the first playlist of a stream: those near its end. */
        const val FIRST_PLAYLIST_SEGMENTS = 4

        /**
         * A paused player that neither asked for a segment nor waited for one
         * this long has its buffer full (`M27.6`), and nothing more is fetched
         * ahead, once its next segment has left the playlist too. While it
         * still fills, it asks for each segment as it's announced, every
         * second or so; the longest gap is the 5 s Media3 waits before a retry.
         */
        const val QUIET_MS = 10_000L

        /**
         * A resume fetches ahead at once from a playlist no older than this.
         * A room starts about three segments before the end, a second each:
         * of an older playlist it would ask for nothing.
         */
        const val FRESH_MS = 3_000L

        /** 自定义节点's mirrors of videos, no live nodes by their name. */
        private const val VIDEO_MIRROR = "upos-"

        private val threadCount = AtomicInteger()

        // The ripper's handler: a failure that gets past a task's own is
        // logged and costs its segment, never the app.
        private val THREADS = ThreadFactory { r ->
            Thread(r, "TvLiveAccel-${threadCount.incrementAndGet()}").apply {
                isDaemon = true
                uncaughtExceptionHandler = TvRipperThreads.survive
            }
        }
    }

    private enum class Mode(val hedgeMs: Long) {
        PREFETCH(HEDGE_MS),
        URGENT(URGENT_HEDGE_MS),
        SPECULATIVE(SPECULATIVE_HEDGE_MS),
    }

    private class Entry(val url: String, val createdAt: Long) {
        private val done = CountDownLatch(1)

        @Volatile
        var bytes: ByteArray? = null

        @Volatile
        var error: Throwable? = null
        val finished: Boolean get() = done.count == 0L

        fun succeed(b: ByteArray) {
            bytes = b
            done.countDown()
        }

        fun fail(e: Throwable) {
            error = e
            done.countDown()
        }

        /** The bytes, or null on a failure or after [ms]. */
        fun await(ms: Long): ByteArray? {
            if (!done.await(ms, TimeUnit.MILLISECONDS)) return null
            return bytes
        }
    }

    private class Context(val key: String, val pool: TvLiveHostPool) {
        val cache = LinkedHashMap<String, Entry>()
        val queue = ArrayDeque<Pair<String, Mode>>()

        /** URLs queued or fetched in this stream, so a later playlist doesn't fetch them again. */
        val known = object : LinkedHashMap<String, Boolean>() {
            override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Boolean>?) = size > 128
        }
        val calls = mutableSetOf<TvLiveCall>()
        var mapUrl: String? = null
        var inflightPrefetch = 0
        var urgentInflight = 0
        var speculativeMisses = 0
        var probed = false

        /** The next playlist fetches only its last few segments: the first one, or the first after [rest]. */
        var fromEdge = true
        var resting = false

        /** The last playlist, and when it came. */
        var latest: TvLiveRules.Playlist? = null
        var latestAt = 0L

        /** The number of the last segment the player asked for. */
        var asked = -1L
    }

    private val extra = extraHosts.map { it.trim().lowercase() }
        .filter { it.isNotEmpty() && !it.startsWith(VIDEO_MIRROR) }
        .ifEmpty { TvLiveRules.KNOWN_FMP4_HOSTS }
    private val executor: ExecutorService = Executors.newCachedThreadPool(threads)
    private val lock = Any()
    private var ctx: Context? = null

    // Whether the player is paused ([playing]), when it last asked for a
    // segment or got one, and the last one it didn't get: asking for that
    // again doesn't count, or a paused player stuck on a segment that's gone
    // would never be quiet. All under [lock].
    private var paused = false
    private var askedAt = 0L
    private var failed: String? = null

    @Volatile
    private var closed = false

    // What happened, for the log and the tests.
    private val counts = java.util.concurrent.ConcurrentHashMap<String, AtomicInteger>()
    private fun count(name: String) = counts.getOrPut(name) { AtomicInteger() }.incrementAndGet()
    fun stats(): Map<String, Int> = counts.mapValues { it.value.get() }

    /** The current stream's nodes, for the tests. */
    internal fun pool(): TvLiveHostPool? = synchronized(lock) { ctx?.pool }

    /** The segments held for the player, for the tests. */
    internal fun held(): Set<String> =
        synchronized(lock) { ctx?.cache?.values.orEmpty().filter { it.bytes != null }.map { it.url }.toSet() }

    /**
     * The player plays, or is paused. ExoPlayer refreshes the playlist all
     * through a pause, so its engine says so. mpv reads neither the playlist
     * nor the segments once its cache is full; it never says, and counts as
     * playing. After a rest, the last segments are fetched at once: a player
     * with little left in its buffer is out of its window before the next
     * playlist comes.
     */
    fun playing(on: Boolean) {
        synchronized(lock) {
            paused = !on
            if (!on) return
            val c = ctx?.takeIf { it.resting && now() - it.latestAt <= FRESH_MS } ?: return
            c.latest?.let { fetchAhead(c, it) }
        }
        pump()
    }

    /**
     * Another player takes the room over. It counts as playing until it says
     * otherwise, and as having asked: opened paused, it has yet to fill.
     */
    fun handOver() {
        synchronized(lock) { askedAt = now() }
        playing(true)
    }

    /** The nodes of the current stream, best first. */
    fun hosts(): List<String> = synchronized(lock) { ctx?.pool?.pick(Int.MAX_VALUE) ?: emptyList() }

    /** A playlist Media3 loaded: fetch the segments it announces. */
    fun onPlaylist(url: String, text: String) {
        if (closed) return
        val playlistUrl = TvLiveRules.unwrap(url)
        if (!TvLiveRules.isPlaylist(playlistUrl)) return
        if (TvLiveRules.isVodPlaylist(text)) {
            count("vod")
            return
        }
        val parsed = TvLiveRules.parsePlaylist(text, playlistUrl) ?: run {
            count("notFmp4")
            return
        }
        val key = TvLiveRules.directoryOf(playlistUrl) ?: return
        var probe: Pair<Context, String>? = null
        synchronized(lock) {
            var c = ctx
            if (c == null || c.key != key) {
                c?.let(::cancelAll)
                val pool = TvLiveHostPool(now)
                val origin = TvLiveRules.hostOf(playlistUrl)
                if (origin != null && !TvLiveRules.isP2p(playlistUrl)) pool.add(origin, true)
                extra.forEach { pool.add(it, false) }
                c = Context(key, pool)
                ctx = c
                askedAt = now()
                log("stream ${pool.names().size} nodes, origin ${if (TvLiveRules.isP2p(playlistUrl)) "P2P (left out)" else origin}")
            }
            parsed.mapUrl?.let { map ->
                if (TvLiveRules.isSegment(map) && c.mapUrl != map) {
                    c.mapUrl = map
                    if (c.cache[map] == null) start(c, map, Mode.URGENT, counted = false)
                }
            }
            c.latest = parsed
            c.latestAt = now()
            // Whether the player could still go on from where it is.
            val inWindow = c.asked + 1 in parsed.segments.first().num..parsed.lastNum
            if (paused && !inWindow && now() - askedAt >= QUIET_MS) rest(c) else fetchAhead(c, parsed)
            if (!c.probed) {
                c.probed = true
                probe = c to parsed.segments.last().url
            }
        }
        probe?.let { (c, sample) -> probe(c, sample) }
        pump()
    }

    /**
     * Whether this accelerator already follows the stream of [playlistUrl], so
     * a reopen of the same room (after it fell behind its window) keeps the
     * nodes it ranked and the segments it fetched.
     */
    fun serves(playlistUrl: String): Boolean {
        if (closed) return false
        val key = TvLiveRules.directoryOf(TvLiveRules.unwrap(playlistUrl)) ?: return false
        return synchronized(lock) { ctx?.key == key }
    }

    /** Whether [fetch] would take this request. */
    fun handles(url: String): Boolean {
        if (closed) return false
        val u = TvLiveRules.unwrap(url)
        if (!TvLiveRules.isSegment(u)) return false
        val key = TvLiveRules.directoryOf(u) ?: return false
        return synchronized(lock) { ctx?.key == key }
    }

    /**
     * The player's request for a segment: from the cache, waiting for a fetch
     * in flight, or fetched now ahead of everything else. `null` when it
     * failed, so the request goes out as it is. When [consume] is false
     * (`HEAD` or partial `Range`), the cached entry stays for a follow-up `GET`.
     */
    @Throws(InterruptedException::class)
    fun fetch(url: String, consume: Boolean = true): ByteArray? {
        if (closed) return null
        val u = TvLiveRules.unwrap(url)
        val key = TvLiveRules.directoryOf(u) ?: return null
        val entry = synchronized(lock) {
            val c = ctx?.takeIf { it.key == key } ?: return null
            if (u != failed) askedAt = now()
            c.latest?.segments?.find { it.url == u }?.let { c.asked = it.num }
            c.known[u] = true
            c.queue.removeAll { it.first == u }
            c.cache[u]?.also { count(if (it.finished) "hit" else "joined") }
                ?: run {
                    count("urgent")
                    start(c, u, Mode.URGENT, counted = false)
                }
        }
        var bytes: ByteArray? = null
        try {
            bytes = entry.await(SEGMENT_TIMEOUT_MS + 1000)
        } finally {
            synchronized(lock) { if (bytes != null) askedAt = now() else failed = u }
        }
        synchronized(lock) {
            val c = ctx
            // Served: the player doesn't ask again for a full GET; the init segment stays.
            if (consume && c != null && bytes != null && u != c.mapUrl) c.cache.remove(u)
        }
        if (bytes == null) {
            count("fallback")
            log("fallback ${u.substringAfterLast('/').substringBefore('?')}: ${entry.error?.message ?: "timeout"}")
        } else {
            count("served")
        }
        return bytes
    }

    fun close() {
        closed = true
        synchronized(lock) {
            ctx?.let(::cancelAll)
            ctx = null
        }
        executor.shutdownNow()
        log("closed ${stats()}")
    }

    // ---- Inside the lock ----

    /** Fetches what [parsed] announces and the player hasn't asked for. */
    private fun fetchAhead(c: Context, parsed: TvLiveRules.Playlist) {
        if (c.resting) {
            c.resting = false
            log("fetching ahead again")
        }
        val fresh = parsed.segments.filter { c.known[it.url] == null }
        // The first playlist reaches back the whole window; Media3 starts
        // near its end, so only the last few are worth fetching. After a
        // rest too: a player out of its window starts there again.
        val wanted = if (c.fromEdge) fresh.takeLast(FIRST_PLAYLIST_SEGMENTS) else fresh
        c.fromEdge = false
        for (segment in fresh) c.known[segment.url] = true
        for (segment in wanted) enqueue(c, segment.url, Mode.PREFETCH)
        if (fresh.isEmpty() && parsed.lastNum > 0 && c.speculativeMisses < SPECULATIVE_MISSES) {
            TvLiveRules.nextSegment(parsed.segments.last())?.let { next ->
                if (c.known[next] == null) {
                    c.known[next] = true
                    enqueue(c, next, Mode.SPECULATIVE)
                }
            }
        }
    }

    /**
     * A paused player with a full buffer: nothing is fetched, and what waits
     * here for it goes. None of it counts as known, so it's fetched again if
     * it's still in the playlist when the player goes on. A fetch still
     * running ends by itself and goes with the next playlist.
     */
    private fun rest(c: Context) {
        val unclaimed = c.cache.values.filter { it.finished && it.url != c.mapUrl }
        if (!c.resting) {
            c.resting = true
            log("paused: fetching nothing ahead, ${bytesOf(unclaimed) shr 10} KB let go")
        }
        c.fromEdge = true
        for (entry in unclaimed) {
            c.cache.remove(entry.url)
            c.known.remove(entry.url)
        }
        for ((url, _) in c.queue) c.known.remove(url)
        c.queue.clear()
    }

    private fun bytesOf(entries: Collection<Entry>): Long = entries.sumOf { (it.bytes?.size ?: 0).toLong() }

    private fun enqueue(c: Context, url: String, mode: Mode) {
        if (c.cache[url] != null || c.queue.any { it.first == url }) return
        c.queue.addLast(url to mode)
        while (c.queue.size > QUEUE_LIMIT) c.queue.removeFirst()
    }

    private fun cancelAll(c: Context) {
        c.calls.toList().forEach { it.cancel() }
        c.calls.clear()
        c.queue.clear()
        c.cache.values.filter { !it.finished }.forEach { it.fail(IOException("stream changed")) }
        c.cache.clear()
    }

    /** Starts a fetch for [url] and caches its entry. */
    private fun start(c: Context, url: String, mode: Mode, counted: Boolean): Entry {
        val entry = Entry(url, now())
        c.cache[url] = entry
        prune(c)
        if (mode == Mode.URGENT) c.urgentInflight++
        if (counted) c.inflightPrefetch++
        val started = spawn {
            try {
                download(c, entry, mode)
            } finally {
                synchronized(lock) {
                    if (mode == Mode.URGENT) c.urgentInflight--
                    if (counted) c.inflightPrefetch--
                    if (entry.bytes == null) c.cache.remove(url)
                }
                // However it ended, the player waiting for it hears so now.
                if (!entry.finished) entry.fail(IOException("failed"))
                pump()
            }
        }
        if (!started) {
            if (mode == Mode.URGENT) c.urgentInflight--
            if (counted) c.inflightPrefetch--
            c.cache.remove(url)
            entry.fail(IOException("not started"))
        }
        return entry
    }

    /**
     * Runs [task] on the pool; false once closed, or with no memory for a
     * thread. A task's failure is logged, never thrown on its thread, where
     * it would end the app. That goes for running out of memory too: a
     * segment is several MB of heap (`M27.6`).
     */
    private fun spawn(task: () -> Unit): Boolean {
        if (closed) return false
        return try {
            executor.execute {
                try {
                    task()
                } catch (e: Throwable) {
                    if (!closed) log("task failed: $e")
                }
            }
            true
        } catch (_: RejectedExecutionException) {
            false
        } catch (e: Throwable) {
            log("no thread: $e")
            false
        }
    }

    private fun prune(c: Context) {
        val t = now()
        val it = c.cache.entries.iterator()
        while (it.hasNext()) {
            val e = it.next().value
            if (e.url != c.mapUrl && e.finished && t - e.createdAt > CACHE_TTL_MS) it.remove()
        }
        while (c.cache.size > CACHE_LIMIT || bytesOf(c.cache.values) > CACHE_BYTES) {
            val oldest = c.cache.values.firstOrNull { it.url != c.mapUrl && it.finished } ?: break
            c.cache.remove(oldest.url)
        }
    }

    private fun pump() {
        if (closed) return
        synchronized(lock) {
            val c = ctx ?: return
            while (c.queue.isNotEmpty()) {
                // One at a time while the player waits for a segment.
                val limit = if (c.urgentInflight > 0) 1 else PREFETCH
                if (c.inflightPrefetch >= limit) break
                val (url, mode) = c.queue.removeFirst()
                if (c.cache[url] != null) continue
                start(c, url, mode, counted = true)
            }
        }
    }

    // ---- Fetching ----

    private sealed class Outcome(val host: String) {
        class Won(host: String, val bytes: ByteArray) : Outcome(host)
        class Lost(host: String, val error: Throwable) : Outcome(host)
    }

    /** One segment, raced over two nodes (BTR's hedge). */
    private fun download(c: Context, entry: Entry, mode: Mode) {
        val hosts = c.pool.pick(2)
        if (hosts.isEmpty()) {
            entry.fail(IOException("no node"))
            return
        }
        val outcomes = LinkedBlockingQueue<Outcome>()
        val calls = mutableListOf<TvLiveCall>()
        fun attempt(host: String) {
            val call = TvLiveCall()
            calls += call
            synchronized(lock) { c.calls += call }
            val started = spawn {
                val begun = now()
                try {
                    val bytes = fetcher.fetch(TvLiveRules.swapHost(entry.url, host), null, call)
                    val end = now()
                    val fb = (if (call.firstByteAt > 0) call.firstByteAt else end) - begun
                    c.pool.success(host, fb.toDouble().coerceAtLeast(1.0), bytes.size * 1000.0 / (end - begun).coerceAtLeast(1))
                    outcomes.offer(Outcome.Won(host, bytes))
                } catch (e: Throwable) {
                    val status = (e as? TvLiveFetchException)?.status ?: 0
                    // A cancelled loser isn't the node's fault, nor is a segment
                    // that doesn't exist yet, nor this app out of memory.
                    if (!call.cancelled && status != 404 && e !is Error) {
                        c.pool.failure(host, (e as? TvLiveFetchException)?.bytes ?: 0)
                    }
                    outcomes.offer(Outcome.Lost(host, e))
                    if (e is Error) log("fetch failed: $e")
                } finally {
                    synchronized(lock) { c.calls -= call }
                }
            }
            if (!started) outcomes.offer(Outcome.Lost(host, IOException("closed")))
        }

        val deadline = now() + SEGMENT_TIMEOUT_MS
        var hedged = hosts.size < 2
        val hedgeAt = now() + mode.hedgeMs
        var pending = 1
        var lastError: Throwable? = null
        try {
            attempt(hosts[0])
            while (true) {
                if (closed) throw IOException("closed")
                val t = now()
                if (!hedged && t >= hedgeAt) {
                    hedged = true
                    pending++
                    count("hedge")
                    attempt(hosts[1])
                    continue
                }
                val wait = (if (!hedged) hedgeAt else deadline) - t
                if (wait <= 0) throw IOException("timeout after ${SEGMENT_TIMEOUT_MS} ms")
                when (val o = outcomes.poll(wait, TimeUnit.MILLISECONDS)) {
                    null -> continue
                    is Outcome.Won -> {
                        if (o.host != hosts[0]) count("hedgeWon")
                        if (mode == Mode.SPECULATIVE) synchronized(lock) { c.speculativeMisses = 0 }
                        entry.succeed(o.bytes)
                        return
                    }
                    is Outcome.Lost -> {
                        pending--
                        lastError = o.error
                        if (!hedged) {
                            // The first copy failed: start the second at once.
                            hedged = true
                            pending++
                            count("hedge")
                            attempt(hosts[1])
                        } else if (pending == 0) {
                            throw o.error
                        }
                    }
                }
            }
        } catch (e: Throwable) {
            if (mode == Mode.SPECULATIVE) synchronized(lock) { c.speculativeMisses++ }
            entry.fail(if (e is InterruptedException) IOException("interrupted") else lastError ?: e)
        } finally {
            calls.forEach { it.cancel() }
        }
    }

    /** Asks each node not yet heard from for 2 KB of [sample], to rank it early. */
    private fun probe(c: Context, sample: String) {
        for (host in c.pool.unproven()) {
            spawn {
                val call = TvLiveCall()
                val timer = threads.newThread {
                    try {
                        Thread.sleep(PROBE_TIMEOUT_MS)
                        call.cancel()
                    } catch (_: InterruptedException) {
                    }
                }.apply { start() }
                val begun = now()
                try {
                    fetcher.fetch(TvLiveRules.swapHost(sample, host), "bytes=0-2047", call)
                    val fb = (if (call.firstByteAt > 0) call.firstByteAt else now()) - begun
                    c.pool.success(host, fb.toDouble().coerceAtLeast(1.0), 0.0)
                } catch (e: Exception) {
                    val status = (e as? TvLiveFetchException)?.status ?: 0
                    if (status != 404) c.pool.failure(host, (e as? TvLiveFetchException)?.bytes ?: 0)
                    log("probe $host failed: ${e.message}")
                } finally {
                    timer.interrupt()
                }
            }
        }
    }
}
