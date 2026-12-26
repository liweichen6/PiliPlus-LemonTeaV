package com.example.piliplus.tv.ripper

import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.Socket
import java.net.URI
import java.util.Collections
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong

/**
 * Loopback HTTP tests for [TvRipperLive] (docs/tv/PLAN.md, M18.6).
 */
class TvRipperLiveTest {
    private val dir = "https://cn-hk-eq-01-01.bilivideo.com/live-bvc/123/live_456_bluray"
    private val rootUrl = "$dir/index.m3u8?expires=1&sign=abc"
    private val sessions = mutableListOf<TvRipperLive>()

    private fun fmp4Playlist(from: Long, to: Long, map: String = "h100.m4s") = buildString {
        appendLine("#EXTM3U")
        appendLine("#EXT-X-VERSION:7")
        appendLine("#EXT-X-START:TIME-OFFSET=0")
        appendLine("#EXT-X-MEDIA-SEQUENCE:$from")
        appendLine("#EXT-X-TARGETDURATION:1")
        appendLine("#EXT-X-MAP:URI=\"$map\"")
        for (n in from..to) {
            appendLine("#EXTINF:1.000,")
            appendLine("$n.m4s")
        }
    }

    private fun track(session: TvRipperLive): TvRipperLive = session.also { sessions += it }

    @After
    fun tearDown() {
        sessions.forEach { it.close() }
        assertEquals(0, TvRipperThreads.uncaught.get())
    }

    private class Reply(val status: Int, val headers: Map<String, String>, val body: ByteArray)

    private fun http(url: String, method: String = "GET", range: String? = null): Reply {
        val uri = URI(url)
        Socket(uri.host, uri.port).use { socket ->
            socket.soTimeout = 10_000
            val req = buildString {
                append("$method ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n")
                if (range != null) append("Range: $range\r\n")
                append("\r\n")
            }
            socket.getOutputStream().write(req.toByteArray(Charsets.US_ASCII))
            socket.getOutputStream().flush()
            val input = BufferedInputStream(socket.getInputStream())
            val lineBuf = ByteArrayOutputStream()
            fun readLine(): String? {
                lineBuf.reset()
                while (true) {
                    val b = input.read()
                    if (b < 0) return if (lineBuf.size() == 0) null else lineBuf.toString("US-ASCII")
                    if (b == '\n'.code) return lineBuf.toString("US-ASCII").trimEnd('\r')
                    lineBuf.write(b)
                }
            }
            val statusLine = readLine() ?: throw IOException("EOF reading status")
            val status = statusLine.split(' ')[1].toInt()
            val headers = mutableMapOf<String, String>()
            while (true) {
                val line = readLine() ?: break
                if (line.isEmpty()) break
                val colon = line.indexOf(':')
                if (colon > 0) headers[line.substring(0, colon).trim().lowercase()] = line.substring(colon + 1).trim()
            }
            val body = ByteArrayOutputStream()
            if (method != "HEAD") {
                val buf = ByteArray(8192)
                while (true) {
                    val n = input.read(buf)
                    if (n < 0) break
                    body.write(buf, 0, n)
                }
            }
            return Reply(status, headers, body.toByteArray())
        }
    }

    private fun waitFor(ms: Long = 3000, check: () -> Boolean) {
        val end = System.currentTimeMillis() + ms
        while (!check()) {
            assertTrue("timed out", System.currentTimeMillis() < end)
            Thread.sleep(10)
        }
    }

    @Test
    fun playlistGetHeadAndStableUrisAcrossRefreshes() {
        val fetches = Collections.synchronizedList(mutableListOf<String>())
        val playlistText = java.util.concurrent.atomic.AtomicReference(fmp4Playlist(1000, 1002))
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, playlistText.get()) },
                segmentFetcher = { url, range, call ->
                    if (range == null) fetches += url
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    if (range != null) ByteArray(64) else "DATA:${url.substringAfterLast('/')}".toByteArray()
                },
            ),
        )
        val loopback = session.start()
        val first = http(loopback)
        assertEquals(200, first.status)
        assertEquals("application/vnd.apple.mpegurl; charset=utf-8", first.headers["content-type"])
        assertEquals("no-store", first.headers["cache-control"])
        val body1 = String(first.body, Charsets.UTF_8)
        assertEquals(first.body.size, first.headers["content-length"]!!.toInt())
        assertTrue(body1.contains("#EXT-X-START:TIME-OFFSET=0"))

        val mapUrl1 = Regex("""#EXT-X-MAP:URI="([^"]+)"""").find(body1)!!.groupValues[1]
        val segs1 = body1.lineSequence().filter { it.startsWith("http://127.0.0.1:") }.toList()
        assertEquals(3, segs1.size)

        val head = http(loopback, method = "HEAD")
        assertEquals(200, head.status)
        assertEquals("no-store", head.headers["cache-control"])
        assertEquals(first.body.size, head.headers["content-length"]!!.toInt())
        assertEquals(0, head.body.size)

        // Refresh window with overlap: map and overlapping segments keep exact same IDs.
        playlistText.set(fmp4Playlist(1001, 1003))
        val body2 = String(http(loopback).body, Charsets.UTF_8)
        val mapUrl2 = Regex("""#EXT-X-MAP:URI="([^"]+)"""").find(body2)!!.groupValues[1]
        val segs2 = body2.lineSequence().filter { it.startsWith("http://127.0.0.1:") }.toList()
        assertEquals(mapUrl1, mapUrl2)
        assertEquals(segs1[1], segs2[0])
        assertEquals(segs1[2], segs2[1])
        assertTrue(segs2[2] !in segs1)
    }

    @Test
    fun evictionBoundsSegmentsAt256WhileAlwaysPinningMapUrl() {
        val playlistText = java.util.concurrent.atomic.AtomicReference(fmp4Playlist(1, 270))
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, playlistText.get()) },
                segmentFetcher = { url, range, call ->
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    if (range != null) ByteArray(64) else "SEG:${url.substringAfterLast('/')}".toByteArray()
                },
            ),
        )
        val loopback = session.start()
        val body = String(http(loopback).body, Charsets.UTF_8)
        val mapUrl = Regex("""#EXT-X-MAP:URI="([^"]+)"""").find(body)!!.groupValues[1]
        val segs = body.lineSequence().filter { it.startsWith("http://127.0.0.1:") }.toList()
        assertEquals(270, segs.size)

        // Init segment (mapUrl) was pinned and never evicted even with >256 segments in one playlist.
        val mapReply = http(mapUrl)
        assertEquals(200, mapReply.status)
        assertEquals("SEG:h100.m4s", String(mapReply.body))

        // Oldest media segments evicted (270 + 1 map - 256 = 15 evicted: segments 1..15).
        assertEquals(404, http(segs.first()).status)
        assertEquals(200, http(segs.last()).status)
    }

    @Test
    fun segmentHeadPartialRangeFullGetAnd416WorkWithoutDoubleFetch() {
        val fetches = Collections.synchronizedList(mutableListOf<String>())
        val segBytes = "0123456789ABCDEF".toByteArray()
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(100, 100)) },
                segmentFetcher = { url, range, call ->
                    if (range == null) fetches += url
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    if (range != null) ByteArray(8) else segBytes
                },
            ),
        )
        val loopback = session.start()
        val body = String(http(loopback).body, Charsets.UTF_8)
        val segUrl = body.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        waitFor { synchronized(fetches) { fetches.any { it.endsWith("/100.m4s") } } }
        Thread.sleep(60)
        val countAfterPrefetch = synchronized(fetches) { fetches.count { it.endsWith("/100.m4s") } }

        val head = http(segUrl, method = "HEAD")
        assertEquals(200, head.status)
        assertEquals("video/iso.segment", head.headers["content-type"])
        assertEquals("bytes", head.headers["accept-ranges"])
        assertEquals(segBytes.size, head.headers["content-length"]!!.toInt())
        assertEquals(0, head.body.size)

        val partial = http(segUrl, range = "bytes=2-5")
        assertEquals(206, partial.status)
        assertEquals("bytes 2-5/16", partial.headers["content-range"])
        assertArrayEquals("2345".toByteArray(), partial.body)

        val openRange = http(segUrl, range = "bytes=0-")
        assertEquals(206, openRange.status)
        assertEquals("bytes 0-15/16", openRange.headers["content-range"])
        assertArrayEquals(segBytes, openRange.body)

        val invalid = http(segUrl, range = "bytes=999-")
        assertEquals(416, invalid.status)
        assertEquals("bytes */16", invalid.headers["content-range"])

        // Still cached: neither HEAD nor partial Range nor 416 consumed it.
        assertEquals(countAfterPrefetch, synchronized(fetches) { fetches.count { it.endsWith("/100.m4s") } })

        // Consuming full GET serves cached bytes, then evicts from cache.
        val full = http(segUrl)
        assertEquals(200, full.status)
        assertEquals("video/iso.segment", full.headers["content-type"])
        assertArrayEquals(segBytes, full.body)
        assertEquals(countAfterPrefetch, synchronized(fetches) { fetches.count { it.endsWith("/100.m4s") } })
    }

    @Test
    fun directFallbackRunsWhenAcceleratorMisses() {
        val fallbackBytes = "FALLBACK".toByteArray()
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(10, 10)) },
                segmentFetcher = { _, range, call ->
                    // Fail every attempt inside TvLiveAccel's worker pool so the
                    // loopback handler falls through to its direct segmentFetcher.
                    if (range == null && Thread.currentThread().name.startsWith("TvLiveAccel-")) {
                        throw TvLiveFetchException("HTTP 503", 503)
                    }
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    fallbackBytes
                },
            ),
        )
        val loopback = session.start()
        val body = String(http(loopback).body, Charsets.UTF_8)
        val segUrl = body.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        val reply = http(segUrl)
        assertEquals(200, reply.status)
        assertArrayEquals(fallbackBytes, reply.body)
        assertTrue((session.stats()["fallback"] ?: 0) >= 1)
    }

    @Test
    fun vodAndTsPassthroughResolveAbsoluteUrlsWithoutAccelerating() {
        val vodSession = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(1, 2) + "#EXT-X-ENDLIST\n") },
                segmentFetcher = { _, _, _ -> error("should not fetch") },
            ),
        )
        val vodBody = String(http(vodSession.start()).body, Charsets.UTF_8)
        assertTrue(vodBody.contains("$dir/1.m4s"))
        assertFalse(vodBody.contains("/live/seg/"))
        assertTrue(vodSession.stats().isEmpty())

        val tsSession = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                playlistFetcher = { url, _ ->
                    TvLivePlaylistResponse(200, url, "#EXTM3U\n#EXTINF:2,\n1.ts\n")
                },
                segmentFetcher = { _, _, _ -> error("should not fetch") },
            ),
        )
        val tsBody = String(http(tsSession.start()).body, Charsets.UTF_8)
        assertTrue(tsBody.contains("$dir/1.ts"))
        assertFalse(tsBody.contains("/live/seg/"))
        assertTrue(tsSession.stats().isEmpty())
    }

    @Test
    fun multivariantPlaylistMapsChildAndAcceleratesChildFmp4() {
        val multi = "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1000000\nchild/index.m3u8\n"
        val child = fmp4Playlist(50, 50)
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ ->
                    TvLivePlaylistResponse(200, url, if (url.contains("/child/")) child else multi)
                },
                segmentFetcher = { url, range, call ->
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    if (range != null) ByteArray(16) else "CHILD:${url.substringAfterLast('/')}".toByteArray()
                },
            ),
        )
        val masterBody = String(http(session.start()).body, Charsets.UTF_8)
        val childLoopback = masterBody.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        assertTrue(childLoopback.contains("/live/p/"))
        val childBody = String(http(childLoopback).body, Charsets.UTF_8)
        val segUrl = childBody.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        assertEquals("CHILD:50.m4s", String(http(segUrl).body))
    }

    @Test
    fun detachAccelAndTakeOverKeepRankedHostsAndCloseOldOnFirstRequest() {
        val segFetches = AtomicInteger()
        val oldSession = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf(" d1--cn-gotcha208.bilivideo.com "),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(200, 200)) },
                segmentFetcher = { url, range, call ->
                    if (range == null) segFetches.incrementAndGet()
                    call.firstByteAt = System.nanoTime() / 1_000_000
                    if (range != null) ByteArray(16) else "REUSED:${url.substringAfterLast('/')}".toByteArray()
                },
            ),
        )
        val oldLoopback = oldSession.start()
        http(oldLoopback)
        waitFor { segFetches.get() >= 2 }
        assertTrue(oldSession.hosts().isNotEmpty())

        // Wrong hosts or stream URL won't detach.
        assertNull(oldSession.detachAccel(rootUrl, listOf("other.bilivideo.com")))
        assertNull(oldSession.detachAccel("https://cn-hk-eq-01-01.bilivideo.com/live-bvc/999/other/index.m3u8", listOf("d1--cn-gotcha208.bilivideo.com")))

        val detached = oldSession.detachAccel(rootUrl, listOf("D1--CN-GOTCHA208.BILIVIDEO.COM"))
        assertNotNull(detached)
        val newSession = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(200, 200)) },
                segmentFetcher = { _, _, _ -> error("should reuse detached accel") },
                existingAccel = detached,
            ),
        )
        newSession.takeOver(oldSession)
        val newLoopback = newSession.start()
        // Old session still answers before newSession gets its first request.
        assertEquals(200, http(oldLoopback).status)
        // First request on newSession closes oldSession, while detached accel stays alive.
        val body = String(http(newLoopback).body, Charsets.UTF_8)
        waitFor {
            try {
                http(oldLoopback)
                false
            } catch (_: IOException) {
                true
            }
        }
        val segUrl = body.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        assertEquals("REUSED:200.m4s", String(http(segUrl).body))

        // takeOver on an already-closed session closes old immediately.
        val alreadyClosed = TvRipperLive(playlistUrl = rootUrl).also { it.close() }
        val other = TvRipperLive(playlistUrl = rootUrl)
        val otherUrl = other.start()
        alreadyClosed.takeOver(other)
        waitFor {
            try {
                http(otherUrl)
                false
            } catch (_: IOException) {
                true
            }
        }
    }

    @Test
    fun wrongTokenUnknownPathAndBadMethodReturn404And405() {
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(1, 1)) },
                segmentFetcher = { _, _, _ -> ByteArray(4) },
            ),
        )
        val loopback = session.start()
        val uri = URI(loopback)
        val badToken = "http://${uri.host}:${uri.port}/wrong/live/index.m3u8"
        val badPath = loopback.replace("/index.m3u8", "/nope.m3u8")
        assertEquals(404, http(badToken).status)
        assertEquals(404, http(badPath).status)
        assertEquals(405, http(loopback, method = "POST").status)
    }

    @Test
    fun clientDisconnectInterruptsAccelWaitAndClearsInterruptFlag() {
        val started = CountDownLatch(1)
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(900, 900)) },
                segmentFetcher = { _, range, call ->
                    if (range == null) {
                        started.countDown()
                        val end = System.currentTimeMillis() + 5000
                        while (System.currentTimeMillis() < end) {
                            if (call.cancelled) throw TvLiveFetchException("cancelled")
                            Thread.sleep(20)
                        }
                    }
                    ByteArray(16)
                },
            ),
        )
        val loopback = session.start()
        val body = String(http(loopback).body, Charsets.UTF_8)
        val segUrl = body.lineSequence().first { it.startsWith("http://127.0.0.1:") }
        val segUri = URI(segUrl)
        Socket(segUri.host, segUri.port).use { s ->
            s.getOutputStream().write("GET ${segUri.rawPath} HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n".toByteArray())
            s.getOutputStream().flush()
            assertTrue(started.await(2, TimeUnit.SECONDS))
        }
        // Give the disconnect watcher a moment to abort the waiting thread, then
        // verify a subsequent request runs cleanly with no leftover interrupt flag.
        Thread.sleep(150)
        val postReply = http(loopback)
        assertEquals(200, postReply.status)
    }

    @Test
    fun aPausedPlayersPlaylistGoesOnWithoutItsSegments() {
        val clock = AtomicLong(1_000_000)
        val last = AtomicLong(1006)
        val fetches = Collections.synchronizedList(mutableListOf<String>())
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = listOf("d1--cn-gotcha208.bilivideo.com"),
                now = clock::get,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(last.get() - 6, last.get())) },
                segmentFetcher = { url, range, _ ->
                    if (range == null) fetches += url.substringAfterLast('/')
                    ByteArray(64)
                },
            ),
        )
        val loopback = session.start()
        fun second(): List<String> {
            clock.addAndGet(1000)
            last.incrementAndGet()
            val segments = String(http(loopback).body, Charsets.UTF_8).lineSequence().filter { it.startsWith("http") }
            return segments.toList()
        }
        assertArrayEquals(ByteArray(64), http(second().last()).body)
        session.playing(false)
        repeat(20) { second() }
        Thread.sleep(80)
        val paused = fetches.size
        repeat(20) { assertEquals(7, second().size) }
        Thread.sleep(80)
        assertEquals(paused, fetches.size)
        // Playing again brings the last four at once, the next playlist one more.
        session.playing(true)
        waitFor { fetches.size == paused + 4 }
        second()
        waitFor { fetches.size == paused + 5 }
        assertEquals((last.get() - 4..last.get()).map { "$it.m4s" }.toSet(), fetches.drop(paused).toSet())
    }

    @Test
    fun aRoomReopenedInAPauseIsFetchedAheadAgain() {
        val clock = AtomicLong(1_000_000)
        val last = AtomicLong(1006)
        val fetches = Collections.synchronizedList(mutableListOf<String>())
        val hosts = listOf("d1--cn-gotcha208.bilivideo.com")
        fun session(existing: TvLiveAccel? = null) = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                customHosts = hosts,
                now = clock::get,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(last.get() - 6, last.get())) },
                segmentFetcher = { url, range, _ ->
                    if (range == null) fetches += url.substringAfterLast('/')
                    ByteArray(64)
                },
                existingAccel = existing,
            ),
        )
        fun aMinuteLater() {
            clock.addAndGet(60_000)
            last.addAndGet(60)
        }
        val old = session()
        http(old.start())
        old.playing(false)
        aMinuteLater()
        // By mpv, which never says that it plays.
        val mpv = session(old.detachAccel(rootUrl, hosts))
        val loopback = mpv.start()
        repeat(2) {
            http(loopback)
            waitFor { "${last.get()}.m4s" in fetches }
            aMinuteLater()
        }
        // By ExoPlayer, paused still: its new buffer has yet to fill.
        mpv.playing(false)
        val exo = session(mpv.detachAccel(rootUrl, hosts))
        exo.playing(false)
        http(exo.start())
        waitFor { "${last.get()}.m4s" in fetches }
    }

    @Test
    fun noMemoryForAThreadCostsARequestNotTheServer() {
        val noThread = AtomicBoolean()
        val failed = AtomicInteger()
        val logs = Collections.synchronizedList(mutableListOf<String>())
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(1, 1)) },
                segmentFetcher = { _, _, _ -> ByteArray(4) },
                log = { logs += it },
                io = Executor { task ->
                    if (noThread.get()) {
                        failed.incrementAndGet()
                        throw OutOfMemoryError("unable to create new native thread")
                    }
                    TvRipperThreads.io.execute(task)
                },
            ),
        )
        val loopback = session.start()
        assertEquals(200, http(loopback).status)
        noThread.set(true)
        val begun = System.currentTimeMillis()
        try {
            http(loopback)
            fail("expected a closed connection")
        } catch (_: IOException) {
        }
        val took = System.currentTimeMillis() - begun
        assertTrue("took $took ms", took < 2000)
        assertEquals(1, failed.get())
        assertTrue(logs.any { it.startsWith("no thread: ") })
        noThread.set(false)
        assertEquals(200, http(loopback).status)
    }

    @Test
    fun aRequestWithNoThreadToWatchItIsServedAllTheSame() {
        val tasks = AtomicInteger()
        val session = track(
            TvRipperLive(
                playlistUrl = rootUrl,
                playlistFetcher = { url, _ -> TvLivePlaylistResponse(200, url, fmp4Playlist(1, 1)) },
                segmentFetcher = { _, _, _ -> ByteArray(4) },
                io = Executor { task ->
                    // Each request's second task watches for the player to go.
                    if (tasks.incrementAndGet() % 2 == 0) throw OutOfMemoryError("test")
                    TvRipperThreads.io.execute(task)
                },
            ),
        )
        val loopback = session.start()
        assertEquals(200, http(loopback).status)
    }
}
