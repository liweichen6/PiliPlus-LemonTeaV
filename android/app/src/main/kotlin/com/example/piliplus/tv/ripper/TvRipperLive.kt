package com.example.piliplus.tv.ripper

import java.io.BufferedInputStream
import java.io.IOException
import java.io.InputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.SecureRandom
import java.util.concurrent.Executor
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import okhttp3.Request as OkRequest

/*
 * Loopback HLS live acceleration session (docs/tv/PLAN.md, M18.6): serves a
 * room's rewritten HLS playlist and accelerated fMP4 segments over
 * `http://127.0.0.1:<port>/<token>/live/...` so both ExoPlayer and mpv share
 * the same Kotlin live accelerator (`TvLiveAccel`) and OkHttp connection pool
 * (`TvRipperProxy.liveClient`).
 *
 * Pure JVM (no Android or Media3 imports), so `TvRipperLiveTest` runs on the
 * JVM against real loopback sockets.
 */

/** An upstream HLS playlist reply, carrying the final URL after redirects. */
data class TvLivePlaylistResponse(
    val status: Int,
    val finalUrl: String,
    val text: String,
)

class TvRipperLive(
    private val playlistUrl: String,
    customHosts: List<String> = emptyList(),
    private val headers: Map<String, String> = emptyMap(),
    private val now: () -> Long = { System.nanoTime() / 1_000_000 },
    private val playlistFetcher: (url: String, call: TvLiveCall) -> TvLivePlaylistResponse =
        defaultPlaylistFetcher(headers),
    private val segmentFetcher: TvLiveFetcher = TvLiveOkHttp(TvRipperProxy.liveClient, headers, now),
    existingAccel: TvLiveAccel? = null,
    private val log: (String) -> Unit = {},
    private val io: Executor = TvRipperThreads.io,
) : TvRipperSession {
    private val normalizedHosts = normalizeHosts(customHosts)
    private val stateLock = Any()
    private val token: String = ByteArray(24).also { SecureRandom().nextBytes(it) }
        .joinToString("") { "%02x".format(it.toInt() and 0xff) }
    private val prefix = "/$token/live/"

    private var server: ServerSocket? = null
    private var port = 0
    private var closed = false
    private var replaced: TvRipperSession? = null
    private var replacedTimer: ScheduledFuture<*>? = null

    private var accel: TvLiveAccel? = existingAccel ?: TvLiveAccel(
        fetcher = segmentFetcher,
        extraHosts = normalizedHosts,
        now = now,
        log = log,
    )

    // Stable URL <-> ID bi-maps so playlist refreshes keep identical loopback
    // URIs for Media3 and FFmpeg/mpv. Guarded by [stateLock].
    private val segUrlToId = LinkedHashMap<String, Long>()
    private val segIdToUrl = LinkedHashMap<Long, String>()
    private val plUrlToId = LinkedHashMap<String, Long>()
    private val plIdToUrl = LinkedHashMap<Long, String>()
    private var nextSegId = 1L
    private var nextPlId = 1L
    private var pinnedMapUrl: String? = null

    // In-flight upstream calls and threads awaiting [TvLiveAccel.fetch], for
    // clean cancellation on [close]. Guarded by [stateLock].
    private val activeCalls = HashSet<TvLiveCall>()
    private val waitingThreads = HashSet<Thread>()

    /** Binds on 127.0.0.1 and returns the loopback playlist URL. */
    fun start(): String {
        val s = ServerSocket()
        s.bind(InetSocketAddress(InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1)), 0), 50)
        val localPort = synchronized(stateLock) {
            if (closed) {
                try {
                    s.close()
                } catch (_: IOException) {
                }
                throw IllegalStateException("Live session closed")
            }
            server = s
            port = s.localPort
            port
        }
        TvRipperThreads.io.execute { accept(s) }
        return "http://127.0.0.1:$localPort${prefix}index.m3u8"
    }

    /**
     * Takes over [old], closing it on the first request here or after
     * [REPLACED_MS] (immediately if this session is already closed).
     */
    internal fun takeOver(old: TvRipperSession) {
        var closeOldNow = false
        var closePrev: TvRipperSession? = null
        synchronized(stateLock) {
            if (closed) {
                closeOldNow = true
            } else {
                closePrev = replaced?.takeIf { it !== old }
                replaced = old
                replacedTimer?.cancel(false)
                replacedTimer = scheduler.schedule(
                    {
                        val expired = synchronized(stateLock) {
                            if (replaced === old) {
                                replaced = null
                                replacedTimer = null
                                old
                            } else {
                                null
                            }
                        }
                        expired?.close()
                    },
                    REPLACED_MS,
                    TimeUnit.MILLISECONDS,
                )
            }
        }
        closePrev?.close()
        if (closeOldNow) old.close()
    }

    /**
     * Transfers the live accelerator to a reopen of the same stream when
     * normalized [hosts] match, so [close] won't shut it down.
     */
    fun detachAccel(url: String, hosts: List<String>): TvLiveAccel? = synchronized(stateLock) {
        if (closed) return null
        val current = accel ?: return null
        if (normalizeHosts(hosts) != normalizedHosts) return null
        if (!current.serves(url)) return null
        accel = null
        // The next player may be mpv, which never says that it plays.
        current.playing(true)
        current
    }

    /** The player plays, or is paused ([TvLiveAccel.playing]). */
    fun playing(on: Boolean) {
        synchronized(stateLock) { accel }?.playing(on)
    }

    fun stats(): Map<String, Int> = synchronized(stateLock) { accel }?.stats() ?: emptyMap()

    fun hosts(): List<String> = synchronized(stateLock) { accel }?.hosts() ?: emptyList()

    override fun close() {
        val old: TvRipperSession?
        val s: ServerSocket?
        val a: TvLiveAccel?
        val calls: List<TvLiveCall>
        val waiters: List<Thread>
        synchronized(stateLock) {
            replacedTimer?.cancel(false)
            replacedTimer = null
            old = replaced
            replaced = null
            if (closed) {
                s = null
                a = null
                calls = emptyList()
                waiters = emptyList()
            } else {
                closed = true
                s = server
                server = null
                a = accel
                accel = null
                calls = activeCalls.toList()
                activeCalls.clear()
                waiters = waitingThreads.toList()
                waitingThreads.clear()
            }
        }
        old?.close()
        calls.forEach { it.cancel() }
        waiters.forEach { it.interrupt() }
        try {
            s?.close()
        } catch (_: IOException) {
        }
        a?.close()
    }

    private fun endReplaced() {
        val old = synchronized(stateLock) {
            replacedTimer?.cancel(false)
            replacedTimer = null
            replaced.also { replaced = null }
        }
        old?.close()
    }

    private fun isClosed(): Boolean = synchronized(stateLock) { closed }

    private fun accept(server: ServerSocket) {
        while (true) {
            val socket = try {
                server.accept()
            } catch (_: IOException) {
                return
            }
            try {
                io.execute { handle(socket) }
            } catch (e: Throwable) {
                // No memory for a thread costs this request, not the server.
                closeQuietly(socket)
                if (!isClosed()) log("no thread: $e")
            }
        }
    }

    private fun handle(socket: Socket) {
        val input: InputStream
        val request: Request
        try {
            socket.soTimeout = 10_000
            input = BufferedInputStream(socket.getInputStream())
            request = Request.read(input) ?: throw IOException("No request")
            socket.soTimeout = 0
        } catch (_: IOException) {
            closeQuietly(socket)
            return
        }

        if (!request.path.startsWith(prefix)) {
            writeResponse(socket, 404, "text/plain; charset=utf-8")
            return
        }
        val sub = request.path.substring(prefix.length)
        if (request.method != "GET" && request.method != "HEAD") {
            writeResponse(socket, 405, "text/plain; charset=utf-8")
            return
        }

        val isPlaylist: Boolean
        val upstreamUrl: String?
        when {
            sub == "index.m3u8" -> {
                isPlaylist = true
                upstreamUrl = playlistUrl
            }
            sub.startsWith("p/") && sub.endsWith(".m3u8") -> {
                isPlaylist = true
                val id = sub.removePrefix("p/").removeSuffix(".m3u8").toLongOrNull()
                upstreamUrl = if (id == null) null else synchronized(stateLock) { plIdToUrl[id] }
            }
            sub.startsWith("seg/") && sub.endsWith(".m4s") -> {
                isPlaylist = false
                val id = sub.removePrefix("seg/").removeSuffix(".m4s").toLongOrNull()
                upstreamUrl = if (id == null) null else synchronized(stateLock) { segIdToUrl[id] }
            }
            else -> {
                writeResponse(socket, 404, "text/plain; charset=utf-8")
                return
            }
        }

        if (upstreamUrl == null || isClosed()) {
            writeResponse(socket, 404, "text/plain; charset=utf-8")
            return
        }

        val disconnected = AtomicBoolean(false)
        val finished = AtomicBoolean(false)
        val onDisconnect = AtomicReference<(() -> Unit)?>(null)
        try {
            io.execute {
                try {
                    while (!finished.get() && input.read() >= 0) {
                        // Requests have no body; wait for peer close.
                    }
                } catch (_: IOException) {
                }
                if (!finished.get() && disconnected.compareAndSet(false, true)) {
                    onDisconnect.get()?.invoke()
                    closeQuietly(socket)
                }
            }
        } catch (_: Throwable) {
            // Served all the same, with no one to see the player go.
        }

        try {
            if (isPlaylist) {
                servePlaylist(socket, request, upstreamUrl, disconnected, onDisconnect)
            } else {
                serveSegment(socket, request, upstreamUrl, disconnected, onDisconnect)
            }
        } finally {
            finished.set(true)
            closeQuietly(socket)
        }
    }

    private fun servePlaylist(
        socket: Socket,
        request: Request,
        upstreamUrl: String,
        disconnected: AtomicBoolean,
        onDisconnect: AtomicReference<(() -> Unit)?>,
    ) {
        endReplaced()
        val call = TvLiveCall()
        synchronized(stateLock) {
            if (closed || disconnected.get()) return
            activeCalls.add(call)
        }
        val cancelCall: () -> Unit = { call.cancel() }
        onDisconnect.set(cancelCall)
        if (disconnected.get()) call.cancel()

        val fetched = try {
            playlistFetcher(upstreamUrl, call)
        } catch (e: TvLiveFetchException) {
            if (call.cancelled || disconnected.get() || isClosed()) return
            val status = if (e.status in 400..599) e.status else 502
            writeResponse(socket, status, "text/plain; charset=utf-8")
            return
        } catch (_: IOException) {
            if (call.cancelled || disconnected.get() || isClosed()) return
            writeResponse(socket, 502, "text/plain; charset=utf-8")
            return
        } finally {
            onDisconnect.compareAndSet(cancelCall, null)
            synchronized(stateLock) { activeCalls.remove(call) }
        }

        if (call.cancelled || disconnected.get() || isClosed()) return
        if (fetched.status !in 200..299) {
            writeResponse(socket, fetched.status, "text/plain; charset=utf-8")
            return
        }

        val result = TvLiveRules.rewritePlaylist(
            fetched.text,
            fetched.finalUrl,
            mapSegment = { mapSegmentUrl(it, evict = false) },
            mapVariant = ::mapPlaylistUrl,
        )
        val currentAccel = synchronized(stateLock) {
            if (result.accelerated) {
                result.parsed?.mapUrl?.let { pinnedMapUrl = it }
            }
            evictSegmentsLocked()
            accel
        }
        if (result.accelerated) {
            currentAccel?.onPlaylist(fetched.finalUrl, fetched.text)
        }
        if (disconnected.get() || isClosed()) return
        val bytes = result.text.toByteArray(Charsets.UTF_8)
        writeResponse(
            socket = socket,
            status = 200,
            contentType = "application/vnd.apple.mpegurl; charset=utf-8",
            body = bytes,
            cacheControl = "no-store",
            headOnly = request.method == "HEAD",
        )
    }

    private fun serveSegment(
        socket: Socket,
        request: Request,
        upstreamUrl: String,
        disconnected: AtomicBoolean,
        onDisconnect: AtomicReference<(() -> Unit)?>,
    ) {
        endReplaced()
        val isFullGet = request.method == "GET" && request.range == null
        var bytes: ByteArray? = null
        val currentAccel = synchronized(stateLock) { accel }
        if (currentAccel != null && currentAccel.handles(upstreamUrl)) {
            val me = Thread.currentThread()
            val abortWait: () -> Unit = {
                synchronized(stateLock) {
                    if (waitingThreads.contains(me)) me.interrupt()
                }
            }
            onDisconnect.set(abortWait)
            var aborted = false
            try {
                synchronized(stateLock) {
                    if (closed || disconnected.get()) {
                        aborted = true
                    } else {
                        waitingThreads.add(me)
                    }
                }
                if (!aborted) {
                    bytes = currentAccel.fetch(upstreamUrl, consume = isFullGet)
                }
            } catch (_: InterruptedException) {
                aborted = true
            } finally {
                synchronized(stateLock) { waitingThreads.remove(me) }
                onDisconnect.compareAndSet(abortWait, null)
                Thread.interrupted()
            }
            if (aborted || disconnected.get() || isClosed()) return
        }

        if (bytes == null) {
            val call = TvLiveCall()
            synchronized(stateLock) {
                if (closed || disconnected.get()) return
                activeCalls.add(call)
            }
            val cancelCall: () -> Unit = { call.cancel() }
            onDisconnect.set(cancelCall)
            if (disconnected.get()) call.cancel()
            bytes = try {
                segmentFetcher.fetch(upstreamUrl, null, call)
            } catch (e: TvLiveFetchException) {
                if (call.cancelled || disconnected.get() || isClosed()) return
                val status = if (e.status in 400..599) e.status else 502
                writeResponse(socket, status, "text/plain; charset=utf-8")
                return
            } catch (_: IOException) {
                if (call.cancelled || disconnected.get() || isClosed()) return
                writeResponse(socket, 502, "text/plain; charset=utf-8")
                return
            } finally {
                onDisconnect.compareAndSet(cancelCall, null)
                synchronized(stateLock) { activeCalls.remove(call) }
            }
        }

        if (disconnected.get() || isClosed()) return
        val total = bytes.size.toLong()
        val (start, end) = try {
            TvRipperProxy.parseRange(request.range, total)
        } catch (_: TvRipperProxy.RangeException) {
            writeResponse(
                socket = socket,
                status = 416,
                contentType = "video/iso.segment",
                contentRange = "bytes */$total",
                acceptRanges = true,
            )
            return
        }
        val status = if (request.range == null) 200 else 206
        val contentRange = if (request.range == null) null else "bytes $start-$end/$total"
        writeResponse(
            socket = socket,
            status = status,
            contentType = "video/iso.segment",
            body = bytes,
            offset = start.toInt(),
            length = (end - start + 1).toInt(),
            contentRange = contentRange,
            acceptRanges = true,
            headOnly = request.method == "HEAD",
        )
    }

    private fun mapSegmentUrl(upstreamUrl: String, evict: Boolean = true): String = synchronized(stateLock) {
        val existing = segUrlToId[upstreamUrl]
        if (existing != null) return "http://127.0.0.1:$port${prefix}seg/$existing.m4s"
        val id = nextSegId++
        segUrlToId[upstreamUrl] = id
        segIdToUrl[id] = upstreamUrl
        if (evict) evictSegmentsLocked()
        "http://127.0.0.1:$port${prefix}seg/$id.m4s"
    }

    private fun evictSegmentsLocked() {
        while (segIdToUrl.size > MAX_SEGMENTS) {
            val iter = segIdToUrl.entries.iterator()
            var evicted = false
            while (iter.hasNext()) {
                val entry = iter.next()
                if (entry.value != pinnedMapUrl) {
                    iter.remove()
                    segUrlToId.remove(entry.value)
                    evicted = true
                    break
                }
            }
            if (!evicted) break
        }
    }

    private fun mapPlaylistUrl(upstreamUrl: String): String = synchronized(stateLock) {
        val existing = plUrlToId[upstreamUrl]
        if (existing != null) return "http://127.0.0.1:$port${prefix}p/$existing.m3u8"
        val id = nextPlId++
        plUrlToId[upstreamUrl] = id
        plIdToUrl[id] = upstreamUrl
        while (plIdToUrl.size > MAX_PLAYLISTS) {
            val iter = plIdToUrl.entries.iterator()
            val entry = iter.next()
            iter.remove()
            plUrlToId.remove(entry.value)
        }
        "http://127.0.0.1:$port${prefix}p/$id.m3u8"
    }

    private fun writeResponse(
        socket: Socket,
        status: Int,
        contentType: String,
        body: ByteArray? = null,
        offset: Int = 0,
        length: Int = body?.size ?: 0,
        contentRange: String? = null,
        cacheControl: String? = null,
        acceptRanges: Boolean = false,
        headOnly: Boolean = false,
    ) {
        val header = buildString {
            append("HTTP/1.1 ").append(status).append(' ').append(REASONS[status] ?: "Error").append("\r\n")
            append("Content-Type: ").append(contentType).append("\r\n")
            if (cacheControl != null) append("Cache-Control: ").append(cacheControl).append("\r\n")
            if (acceptRanges) append("Accept-Ranges: bytes\r\n")
            append("Content-Length: ").append(length).append("\r\n")
            if (contentRange != null) append("Content-Range: ").append(contentRange).append("\r\n")
            append("Connection: close\r\n\r\n")
        }.toByteArray(Charsets.US_ASCII)

        val task = try {
            TvRipperThreads.out.submit {
                try {
                    val out = socket.getOutputStream()
                    out.write(header)
                    if (!headOnly && body != null && length > 0) {
                        out.write(body, offset, length)
                    }
                    out.flush()
                    try {
                        socket.shutdownOutput()
                    } catch (_: IOException) {
                    }
                } catch (_: IOException) {
                    closeQuietly(socket)
                }
            }
        } catch (_: RuntimeException) {
            closeQuietly(socket)
            return
        }
        try {
            task.get()
        } catch (_: InterruptedException) {
            Thread.interrupted()
            closeQuietly(socket)
        } catch (_: Exception) {
            closeQuietly(socket)
        }
    }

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
        const val MAX_SEGMENTS = 256
        private const val MAX_PLAYLISTS = 64
        const val REPLACED_MS = 10_000L

        private val REASONS = mapOf(
            200 to "OK",
            206 to "Partial Content",
            400 to "Bad Request",
            403 to "Forbidden",
            404 to "Not Found",
            405 to "Method Not Allowed",
            410 to "Gone",
            416 to "Range Not Satisfiable",
            500 to "Internal Server Error",
            502 to "Bad Gateway",
            503 to "Service Unavailable",
            504 to "Gateway Timeout",
        )

        private val scheduler: ScheduledExecutorService =
            Executors.newSingleThreadScheduledExecutor { task ->
                Thread(task, "tv-ripper-live-timer").apply {
                    isDaemon = true
                }
            }

        private fun normalizeHosts(hosts: List<String>): List<String> =
            hosts.map { it.trim().lowercase() }.filter { it.isNotEmpty() }

        private fun closeQuietly(socket: Socket) {
            try {
                socket.close()
            } catch (_: IOException) {
            }
        }

        private fun defaultPlaylistFetcher(
            headers: Map<String, String>,
        ): (String, TvLiveCall) -> TvLivePlaylistResponse = { url, call ->
            if (call.cancelled) throw TvLiveFetchException("cancelled")
            val builder = OkRequest.Builder().url(url)
            for ((k, v) in headers) builder.header(k, v)
            val okCall = TvRipperProxy.liveClient.newCall(builder.build())
            call.onCancel { okCall.cancel() }
            try {
                if (call.cancelled) throw TvLiveFetchException("cancelled")
                okCall.execute().use { response ->
                    TvLivePlaylistResponse(
                        status = response.code,
                        finalUrl = response.request.url.toString(),
                        text = if (response.isSuccessful) response.body.string() else "",
                    )
                }
            } catch (e: TvLiveFetchException) {
                throw e
            } catch (e: IOException) {
                throw TvLiveFetchException(if (call.cancelled) "cancelled" else e.toString(), 0)
            }
        }
    }
}
