package com.example.piliplus.tv.ripper

import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.SocketTimeoutException
import java.net.URI
import java.net.UnknownHostException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.max

/**
 * The thread ripper's engine and loopback server in Kotlin (docs/tv/PLAN.md,
 * M18.5): loopback cases ported from the Dart ripper tests removed in M18.7,
 * against a local CDN.
 */
class TvRipperProxyTest {
    private lateinit var cdn: FakeCdn
    private lateinit var proxy: TvRipperProxy
    private val pool = Executors.newCachedThreadPool { Thread(it).apply { isDaemon = true } }

    private fun source(size: Int, pattern: (Int) -> Int = { (it * 37) % 251 }) =
        ByteArray(size) { pattern(it).toByte() }

    @Before
    fun setUp() {
        cdn = FakeCdn(source(1_100_000))
        proxy = newProxy(4)
    }

    @After
    fun tearDown() {
        proxy.close()
        cdn.close()
        pool.shutdownNow()
    }

    private fun newProxy(
        concurrency: Int = 8,
        auto: TvRipperAuto? = null,
        onActive: ((Int) -> Unit)? = null,
        warmUp: Boolean = true,
        pace: TvRipperPace = TvRipperPace(),
    ): TvRipperProxy {
        val proxy = TvRipperProxy(
            concurrency,
            auto = auto,
            userAgent = "test",
            onActiveRequestsChanged = onActive,
            pace = pace,
            warmUp = warmUp,
        )
        runBlocking { proxy.start() }
        return proxy
    }

    private fun replace(proxy: TvRipperProxy) {
        this.proxy.close()
        this.proxy = proxy
    }

    /** A first fetch in the process, so a test that times its own isn't timing class loading. */
    private fun warmTheJvm() {
        assertArrayEquals(cdn.source, fetch(register("/warm")).body)
    }

    private fun endpoint(path: String) = TvRipperUrl.parse("http://127.0.0.1:${cdn.port}$path")!!

    private fun register(vararg paths: String, isAudio: Boolean = false) =
        runBlocking { proxy.registerCandidates(paths.map(::endpoint), isAudio = isAudio) }

    private class Reply(val status: Int, val headers: Map<String, String>, val body: ByteArray, val cut: Boolean)

    /** One request over a plain socket, read to the server's close. */
    private fun fetch(url: String, range: String? = null, method: String = "GET"): Reply {
        val uri = URI(url)
        Socket(uri.host, uri.port).use { socket ->
            socket.soTimeout = 30_000
            val request = buildString {
                append("$method ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n")
                if (range != null) append("Range: $range\r\n")
                append("\r\n")
            }
            socket.getOutputStream().write(request.toByteArray())
            val input = BufferedInputStream(socket.getInputStream())
            val lines = readHead(input)
            val status = lines.first().split(' ')[1].toInt()
            val headers = lines.drop(1).associate {
                it.substringBefore(':').trim().lowercase() to it.substringAfter(':').trim()
            }
            val body = ByteArrayOutputStream()
            var cut = false
            try {
                val buffer = ByteArray(65536)
                while (true) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    body.write(buffer, 0, n)
                }
            } catch (_: IOException) {
                cut = true
            }
            val length = headers["content-length"]?.toInt()
            if (method == "GET" && length != null && body.size() < length) cut = true
            return Reply(status, headers, body.toByteArray(), cut)
        }
    }

    private fun async(block: () -> Reply): Future<Reply> = pool.submit(block)

    private fun slice(from: Int, to: Int = cdn.source.size) = cdn.source.copyOfRange(from, to)

    @Test
    fun openBoundedSuffixAndInvalidDownstreamRanges() {
        assertEquals(0L to 99L, TvRipperProxy.parseRange(null, 100))
        assertEquals(20L to 99L, TvRipperProxy.parseRange("bytes=20-", 100))
        assertEquals(20L to 99L, TvRipperProxy.parseRange("bytes=20-999", 100))
        assertEquals(90L to 99L, TvRipperProxy.parseRange("bytes=-10", 100))
        for (value in listOf("bytes=100-", "bytes=20-10", "bytes=-0", "bytes=1-2,4-5", "bytes=-")) {
            try {
                TvRipperProxy.parseRange(value, 100)
                fail(value)
            } catch (_: TvRipperProxy.RangeException) {
            }
        }
    }

    @Test
    fun parallelChunksArriveInExactFileOrderWithSharedConnectionLimit() {
        // A node's warm-ups take no slot, so they could lift the peak past
        // the limit for a moment (M18.3).
        replace(newProxy(4, warmUp = false))
        // Two tracks: a newer request on the same track replaces the older one.
        val whole = async { fetch(register("/good")) }
        val part = async { fetch(register("/good"), range = "bytes=3-800000") }
        assertEquals(200, whole.get().status)
        assertArrayEquals(cdn.source, whole.get().body)
        assertEquals(206, part.get().status)
        assertArrayEquals(slice(3, 800001), part.get().body)
        assertTrue(cdn.peak.get() > 1)
        assertTrue(cdn.peak.get() <= 4)
    }

    @Test
    fun aRequestFromTheFileStartNeedsNoSeparateProbe() {
        // A separate probe would be a one-byte request, as a node's warm-up
        // is (M18.3).
        replace(newProxy(4, warmUp = false))
        assertArrayEquals(cdn.source, fetch(register("/good")).body)
        assertEquals(Triple("/good", 0L, 128 * 1024L - 1), cdn.requests.first())
        assertTrue(cdn.requests.none { it.second == 0L && it.third == 0L })
    }

    @Test
    fun theFirstBytesFromTheFileStartReachThePlayerAsTheyArrive() {
        // The player reads the index from a track's first few KiB. The probe
        // fetches 64 KiB, which took 0.42-0.61 s on `<physical-tv>` from a
        // node that answered in about 0.22 s (M18.3). Here 64 KiB take 1 s.
        KeepAliveCdn(source(1 shl 20), connectionBps = 64 * 1024).use { slow ->
            replace(newProxy(4, warmUp = false))
            val url = runBlocking { proxy.registerCandidates(listOf(slow.endpoint("/v"))) }
            val uri = URI(url)
            Socket(uri.host, uri.port).use { socket ->
                socket.soTimeout = 30_000
                val began = System.nanoTime()
                socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                val input = BufferedInputStream(socket.getInputStream())
                readHead(input)
                val index = ByteArray(4096)
                var read = 0
                while (read < index.size) read += input.read(index, read, index.size - read).also { check(it > 0) }
                val took = (System.nanoTime() - began) / 1_000_000
                assertArrayEquals(slow.source.copyOfRange(0, 4096), index)
                assertTrue("the first 4 KiB took $took ms", took < 500)
                // The rest of the head follows, the same bytes.
                val rest = ByteArray(64 * 1024 - 4096)
                read = 0
                while (read < rest.size) read += input.read(rest, read, rest.size - read).also { check(it > 0) }
                assertArrayEquals(slow.source.copyOfRange(4096, 64 * 1024), rest)
            }
        }
    }

    @Test
    fun theFewBytesThePlayerReadsPastTheIndexComeWithTheProbe() {
        // Before it lets go of its first request, the player reads a little
        // past the index: 3,412 bytes past 64 KiB for a 1080p video on
        // `<physical-tv>`, which with a 64 KiB probe waited for the next
        // piece's round trip (M18.3's sixth check). Here every head takes
        // 400 ms.
        warmTheJvm()
        KeepAliveCdn(source(4 shl 20), headMs = 400).use { slow ->
            replace(newProxy(4, warmUp = false))
            val url = runBlocking { proxy.registerCandidates(listOf(slow.endpoint("/v"))) }
            val uri = URI(url)
            Socket(uri.host, uri.port).use { socket ->
                socket.soTimeout = 30_000
                val began = System.nanoTime()
                socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                val input = BufferedInputStream(socket.getInputStream())
                readHead(input)
                val index = ByteArray(68_948)
                var read = 0
                while (read < index.size) read += input.read(index, read, index.size - read).also { check(it > 0) }
                val took = (System.nanoTime() - began) / 1_000_000
                assertArrayEquals(slow.source.copyOfRange(0, index.size), index)
                // One head (0.4 s) with a 128 KiB probe; two (0.8 s) with
                // a 64 KiB one.
                assertTrue("the index took $took ms", took < 600)
            }
        }
    }

    @Test
    fun theProbesCopiesRaceAtOnce() {
        // Upstream staggers the probe's copies at 0/120/300 ms. On
        // `<physical-tv>` the second won 19 of 24 probes, after waiting for
        // its turn while the player waited for the index (M18.3). Here the
        // first two nodes answer after a second, the third at once.
        warmTheJvm()
        KeepAliveCdn(source(1 shl 20), headMs = 1000).use { a ->
            KeepAliveCdn(source(1 shl 20), headMs = 1000).use { b ->
                KeepAliveCdn(source(1 shl 20)).use { quick ->
                    replace(newProxy(4, warmUp = false))
                    val url = runBlocking {
                        proxy.registerCandidates(listOf(a.endpoint("/v"), b.endpoint("/v"), quick.endpoint("/v")))
                    }
                    val uri = URI(url)
                    Socket(uri.host, uri.port).use { socket ->
                        socket.soTimeout = 30_000
                        val began = System.nanoTime()
                        socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                        val input = BufferedInputStream(socket.getInputStream())
                        readHead(input)
                        val index = ByteArray(4096)
                        var read = 0
                        while (read < index.size) read += input.read(index, read, index.size - read).also { check(it > 0) }
                        val took = (System.nanoTime() - began) / 1_000_000
                        assertArrayEquals(quick.source.copyOfRange(0, 4096), index)
                        // The third copy went out 300 ms in.
                        assertTrue("the first 4 KiB took $took ms", took < 250)
                    }
                }
            }
        }
    }

    @Test
    fun theLoopAndTheWritesToThePlayerRunAheadOfTheReads() {
        // On `<physical-tv>` a start keeps all four cores busy. At the reads'
        // priority the loop waited for a core 84 % of the time it was ready
        // to run, and bytes it held reached the player late (M18.3). A new
        // thread takes its creator's priority, often the loop's, so the
        // reads' threads set theirs.
        val url = register("/good")
        assertArrayEquals(cdn.source, fetch(url).body)
        val threads = Thread.getAllStackTraces().keys
        assertEquals(TvRipperThreads.URGENT, threads.single { it.name == "tv-ripper" }.priority)
        val out = threads.filter { it.name.startsWith("tv-ripper-out-") }
        val io = threads.filter { it.name.startsWith("tv-ripper-io-") }
        assertTrue("no thread wrote to the player", out.isNotEmpty())
        assertTrue("no thread read from the CDN", io.isNotEmpty())
        for (thread in out) assertEquals(thread.name, TvRipperThreads.URGENT, thread.priority)
        for (thread in io) assertEquals(thread.name, Thread.NORM_PRIORITY, thread.priority)
        assertTrue(TvRipperThreads.URGENT > Thread.NORM_PRIORITY)
    }

    @Test
    fun aFileShorterThanTheProbeIsServedWhole() {
        cdn.source = source(1000) { it % 251 }
        val url = register("/good")
        val whole = fetch(url)
        assertEquals(200, whole.status)
        assertArrayEquals(cdn.source, whole.body)
        assertArrayEquals(slice(10, 100), fetch(url, range = "bytes=10-99").body)
    }

    @Test
    fun headSuffixOpenEndedSeekAnd416Responses() {
        val url = register("/good")
        val head = fetch(url, method = "HEAD")
        assertEquals(cdn.source.size.toString(), head.headers["content-length"])
        assertEquals(0, head.body.size)
        assertArrayEquals(slice(cdn.source.size - 19), fetch(url, range = "bytes=-19").body)
        assertArrayEquals(slice(1_099_900), fetch(url, range = "bytes=1099900-").body)
        assertEquals(416, fetch(url, range = "bytes=2000000-").status)
    }

    @Test
    fun rejectsBadAnswersAndRetriesAnotherCdnWithoutCorruptingBytes() {
        for (bad in listOf("/forbidden", "/ignored", "/wrong", "/short", "/large", "/changed")) {
            replace(newProxy(4))
            cdn.paths.clear()
            val result = fetch(register(bad, "/good"))
            assertEquals(bad, 200, result.status)
            assertArrayEquals(bad, cdn.source, result.body)
            assertTrue(bad, bad in cdn.paths)
            assertTrue(bad, "/good" in cdn.paths)
        }
    }

    @Test
    fun aSlowFirstResponseIsHedgedBeforeItsFirstByteTimeout() {
        val began = System.nanoTime()
        val result = fetch(register("/slow", "/good"), range = "bytes=0-100")
        assertArrayEquals(slice(0, 101), result.body)
        assertTrue(System.nanoTime() - began < 3_000_000_000L)
    }

    @Test
    fun allInvalidUpstreamResponsesProduce502NeverFakeMediaBytes() {
        val result = fetch(register("/wrong"))
        assertEquals(502, result.status)
        assertEquals(0, result.body.size)
    }

    @Test
    fun aLinkEveryHostRefusesGetsA403WithinASecond() {
        val began = System.nanoTime()
        val url = register(*listOf("", "-b", "-c", "-d", "-e").map { "/forbidden$it" }.toTypedArray())
        val result = fetch(url)
        assertEquals(403, result.status)
        assertEquals(0, result.body.size)
        assertTrue(System.nanoTime() - began < 1_500_000_000L)
        // A seek's or a retry's request gets it too, without the CDNs.
        val count = cdn.paths.size
        assertEquals(403, fetch(url, range = "bytes=500000-").status)
        assertEquals(403, fetch(url, method = "HEAD").status)
        assertEquals(count, cdn.paths.size)
    }

    @Test
    fun refusalsWhileAnotherHostServesPlayOnPastTheDeadlineToo() {
        val result = fetch(register("/forbidden?deadline=1", "/forbidden-b?deadline=1", "/good?deadline=1"))
        assertEquals(200, result.status)
        assertArrayEquals(cdn.source, result.body)
    }

    @Test
    fun pastItsDeadlineTheFirstRefusedRoundIsFinal() {
        val began = System.nanoTime()
        val result = fetch(
            register("/forbidden?deadline=1", "/forbidden-b?deadline=1", "/forbidden-c?deadline=1", "/hang?deadline=1"),
        )
        assertEquals(403, result.status)
        assertTrue(System.nanoTime() - began < 1_000_000_000L)
        assertFalse("/hang" in cdn.paths)
    }

    @Test
    fun beforeItsDeadlineAHostNotYetTriedIsStillTried() {
        val answered = AtomicBoolean()
        val url = register(
            *listOf("/forbidden", "/forbidden-b", "/forbidden-c", "/hang")
                .map { "$it?deadline=${1L shl 40}" }.toTypedArray(),
        )
        pool.execute {
            try {
                fetch(url)
            } catch (_: IOException) {
                // The local CDN closes at the test's end.
            } finally {
                answered.set(true)
            }
        }
        Thread.sleep(2000)
        assertTrue("/hang" in cdn.paths)
        assertFalse(answered.get())
    }

    @Test
    fun aTimeoutKeepsItsRetries() {
        val answered = AtomicBoolean()
        val url = register("/hang?deadline=1", "/forbidden?deadline=1")
        pool.execute {
            try {
                fetch(url)
            } catch (_: IOException) {
                // The local CDN closes at the test's end.
            } finally {
                answered.set(true)
            }
        }
        Thread.sleep(2000)
        assertTrue("/hang" in cdn.paths && "/forbidden" in cdn.paths)
        assertFalse(answered.get())
    }

    @Test
    fun aNetworkErrorKeepsItsRetriesThenA502() {
        val result = fetch(register("/forbidden?deadline=1", "/reset?deadline=1"))
        assertEquals(502, result.status)
        assertTrue(cdn.paths.count { it == "/reset" } > 1)
    }

    @Test
    fun aLinkThatDiesMidResponseIsCutAndTheRetryGetsA403() {
        val began = System.nanoTime()
        val url = register("/expire")
        val response = fetch(url)
        assertEquals(200, response.status)
        assertTrue(response.cut)
        assertTrue(response.body.size < cdn.source.size)
        assertTrue(System.nanoTime() - began < 1_000_000_000L)
        // The pieces after the head go out together, and the CDN may log
        // one sent before the link was found dead after the player saw the
        // cut.
        val count = settledRequests()
        assertEquals(403, fetch(url, range = "bytes=${response.body.size}-").status)
        assertEquals(count, settledRequests())
    }

    @Test
    fun aLinkThatDiesOnALongFileRequestsNoPieceAgain() {
        // A piece of a link already found dead failed inside the request
        // for it, whose fill asked for the same piece again until the stack
        // overflowed: on 40 MiB, 6,374 requests for pieces over 13 starts in
        // 1.5 s of the loop's time (M18's code review, 2026-12-16). The
        // 1.1 MB file above asks for all its pieces at once.
        cdn.source = ByteArray(40 shl 20) { (it % 251).toByte() }
        val uncaught = TvRipperThreads.uncaught.get()
        val began = System.nanoTime()
        val response = fetch(register("/expire"))
        val took = (System.nanoTime() - began) / 1_000_000
        assertTrue(response.cut)
        assertArrayEquals(cdn.source.copyOfRange(0, response.body.size), response.body)
        assertTrue("$took ms", took < 1000)
        Thread.sleep(200)
        assertTrue("${proxy.pieces.get()} pieces", proxy.pieces.get() <= 8)
        assertEquals(uncaught, TvRipperThreads.uncaught.get())
    }

    @Test
    fun aSessionThatReplacesAnotherKeepsItServingUntilThePlayerAsksTheNewOne() {
        // At a switch of quality the player reads the old media until its
        // open swaps it. A session closed first refused those reads: the
        // loopback ConnectException at the AV1 switch (M18's code review).
        val auto = TvRipperAuto()
        replace(newProxy(4, auto = auto))
        val old = proxy
        val oldUrl = register("/good")
        val next = newProxy(4, auto = auto)
        try {
            next.takeOver(old)
            val newUrl = runBlocking { next.registerCandidates(listOf(endpoint("/good"))) }
            // The player still reads the old media.
            val before = fetch(oldUrl, range = "bytes=0-1023")
            assertEquals(206, before.status)
            assertArrayEquals(cdn.source.copyOfRange(0, 1024), before.body)
            // It asks the new session: the old one ends.
            assertEquals(206, fetch(newUrl, range = "bytes=0-1023").status)
            val uri = URI(oldUrl)
            val deadline = System.nanoTime() + 2_000_000_000L
            var refused = false
            while (!refused && System.nanoTime() < deadline) {
                try {
                    Socket(uri.host, uri.port).close()
                    Thread.sleep(20)
                } catch (_: java.net.ConnectException) {
                    refused = true
                }
            }
            assertTrue("the old session still listens", refused)
            // The player's automatic mode stays with the new session.
            assertNotNull(auto.onChanged)
        } finally {
            next.close()
        }
    }

    /** How many requests the CDN has logged, once none has come for 200 ms. */
    private fun settledRequests(): Int {
        var last = cdn.paths.size
        var since = System.nanoTime()
        val deadline = since + 3_000_000_000L
        while (System.nanoTime() < deadline) {
            Thread.sleep(20)
            val now = cdn.paths.size
            if (now != last) {
                last = now
                since = System.nanoTime()
            } else if (System.nanoTime() - since > 200_000_000L) {
                break
            }
        }
        return last
    }

    @Test
    fun aLinksDeadlineIsTheLatestInItsUrlsQueries() {
        fun urls(vararg text: String) = text.map { TvRipperUrl.parse(it)!! }
        assertEquals(
            1_733_700_000_000L,
            TvRipperProxy.deadlineOf(urls("https://a.example/v.m4s?e=x&deadline=1733700000")),
        )
        assertEquals(
            9000L,
            TvRipperProxy.deadlineOf(
                urls("https://a.example/v.m4s?deadline=5", "https://b.example/v.m4s?deadline=9", "https://c.example/v.m4s"),
            ),
        )
        assertNull(TvRipperProxy.deadlineOf(urls("https://a.example/v.m4s", "https://a.example/v.m4s?deadline=soon")))
    }

    @Test
    fun sessionCloseCancelsActiveAndQueuedRangesPromptly() {
        val url = register("/slow")
        val pending = pool.submit<Any> {
            try {
                fetch(url)
            } catch (error: IOException) {
                error
            }
        }
        Thread.sleep(100)
        proxy.close()
        pending.get(1, TimeUnit.SECONDS)
        val count = cdn.paths.size
        Thread.sleep(100)
        assertEquals(count, cdn.paths.size)
    }

    @Test
    fun unknownPathsCannotTurnTheListenerIntoAnArbitraryUrlProxy() {
        val url = URI(register("/good"))
        val result = fetch("http://${url.host}:${url.port}/https://example.com")
        assertEquals(404, result.status)
        // Only the registered node's one-byte warm-ups (M18.3) reached the CDN.
        assertTrue(cdn.requests.all { it == Triple("/good", 0L, 0L) })
    }

    @Test
    fun aSeekDisconnectStopsOldWorkAndNewRangesRemainUsable() {
        // Several windows long: work that outlived the disconnect would go on
        // to request ranges past the first window.
        cdn.source = source(6 * 1024 * 1024)
        val url = URI(register("/seek"))
        Socket(url.host, url.port).use { socket ->
            socket.getOutputStream().write("GET ${url.rawPath} HTTP/1.1\r\nHost: ${url.host}\r\n\r\n".toByteArray())
            socket.getInputStream().read(ByteArray(1024))
        }
        Thread.sleep(500)
        val oldCount = cdn.paths.size
        Thread.sleep(100)
        assertEquals(oldCount, cdn.paths.size)
        assertTrue(cdn.requests.all { it.second < 2 * 1024 * 1024 })
        assertArrayEquals(slice(900_000, 901_000), fetch(url.toString(), range = "bytes=900000-900999").body)
    }

    @Test
    fun aNewerRequestForATrackReplacesTheOlderOne() {
        val url = URI(register("/seek"))
        Socket(url.host, url.port).use { older ->
            older.soTimeout = 5000
            older.getOutputStream().write("GET ${url.rawPath} HTTP/1.1\r\nHost: ${url.host}\r\n\r\n".toByteArray())
            val input = older.getInputStream()
            var received = input.read(ByteArray(65536)).toLong()
            assertTrue(received > 0)
            // Like a player's seek: the new range is requested while the old
            // connection is still open.
            val next = fetch(url.toString(), range = "bytes=900000-900999")
            assertArrayEquals(slice(900_000, 901_000), next.body)
            val began = System.nanoTime()
            try {
                val buffer = ByteArray(65536)
                while (true) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    received += n
                }
            } catch (_: IOException) {
            }
            assertTrue(System.nanoTime() - began < 1_000_000_000L)
            assertTrue(received < cdn.source.size)
        }
    }

    private class CountingAuto : TvRipperAuto() {
        var sessions = 0

        override fun newSession() {
            sessions++
            super.newSession()
        }
    }

    @Test
    fun aTrackAskedAgainForBytesStartsANewSession() {
        val auto = CountingAuto()
        replace(newProxy(auto = auto))
        assertEquals(1 to 16, auto.sessions to auto.threads)
        val video = register("/good")
        val audio = register("/good")
        fetch(video, range = "bytes=0-1023")
        fetch(audio, range = "bytes=0-1023")
        fetch(audio, method = "HEAD")
        assertEquals(1, auto.sessions)
        val seek = fetch(video, range = "bytes=500000-500999")
        assertArrayEquals(slice(500_000, 501_000), seek.body)
        assertEquals(2, auto.sessions)
    }

    @Test
    fun eightThreadSaturationStillLeavesAConnectionForRescue() {
        cdn.source = ByteArray(3 * 1024 * 1024)
        val inFlightPeak = AtomicInteger()
        replace(newProxy(8, onActive = { count -> inFlightPeak.updateAndGet { max(it, count) } }))
        // Separate tracks each start with an unresponsive primary. Together
        // they fill all ordinary slots; no ordinary connection will finish in 3 s.
        val began = System.nanoTime()
        val results = List(8) { async { fetch(register("/primary", "/rescue"), range = "bytes=0-262143") } }
        for (result in results) {
            val reply = result.get(max(1L, 3_000 - (System.nanoTime() - began) / 1_000_000), TimeUnit.MILLISECONDS)
            assertEquals(206, reply.status)
            assertArrayEquals(slice(0, 262_144), reply.body)
        }
        assertTrue(inFlightPeak.get() <= 8)
        assertTrue("/rescue" in cdn.paths)
    }

    /** The CDN's requests for media, without the warm-ups' one-byte ones. */
    private fun mediaRequests() = cdn.requests.count { !(it.second == 0L && it.third == 0L) }

    @Test
    fun twoMibOfMediaDoesNotBecomeDozensOfTinyRoundTrips() {
        cdn.source = ByteArray(2 * 1024 * 1024)
        replace(newProxy(8))
        assertArrayEquals(cdn.source, fetch(register("/good")).body)
        assertTrue(mediaRequests() <= 10)
    }

    @Test
    fun audioIsNotFetchedAs64KibRoundTrips() {
        cdn.source = ByteArray(2 * 1024 * 1024)
        assertArrayEquals(cdn.source, fetch(register("/good", isAudio = true)).body)
        assertTrue(mediaRequests() <= 10)
    }

    @Test
    fun aPieceReachesThePlayerWhileItIsStillArriving() {
        val url = URI(register("/trickle"))
        Socket(url.host, url.port).use { socket ->
            socket.soTimeout = 30_000
            socket.getOutputStream().write("GET ${url.rawPath} HTTP/1.1\r\nHost: ${url.host}\r\n\r\n".toByteArray())
            val input = BufferedInputStream(socket.getInputStream())
            readHead(input)
            val began = System.nanoTime()
            val body = ByteArrayOutputStream()
            var early = -1L
            val buffer = ByteArray(65536)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                body.write(buffer, 0, n)
                // The head plus part of the first piece, which completes after 3 s.
                if (early < 0 && body.size() > 65536 + 100_000) early = System.nanoTime() - began
            }
            assertTrue(early in 0 until 2_000_000_000L)
            assertArrayEquals(cdn.source, body.toByteArray())
        }
    }

    @Test
    fun bytesThatHaveArrivedReachThePlayerWhileTheLoopIsBusy() {
        // On `<physical-tv>` a start keeps all four cores busy, and each
        // write waited for the loop, behind its races and timers: a 4K
        // start's video waited 1.1-1.4 s a MiB between arriving and reaching
        // the player (M18.3's fifth check). Here the loop is held for 1.5 s
        // while the first piece after the head arrives at 256 KiB/s.
        KeepAliveCdn(source(2 shl 20), connectionBps = 256 * 1024).use { slow ->
            replace(newProxy(4, warmUp = false))
            val url = runBlocking { proxy.registerCandidates(listOf(slow.endpoint("/v"))) }
            val uri = URI(url)
            Socket(uri.host, uri.port).use { socket ->
                socket.soTimeout = 30_000
                socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                val input = BufferedInputStream(socket.getInputStream())
                readHead(input)
                val body = ByteArrayOutputStream()
                val buffer = ByteArray(65536)
                fun read(): Int {
                    val n = try {
                        input.read(buffer)
                    } catch (_: SocketTimeoutException) {
                        return 0
                    }
                    if (n > 0) body.write(buffer, 0, n)
                    return n
                }
                // Past the head, the probe, into the first piece.
                while (body.size() < 128 * 1024 + 16 * 1024) check(read() > 0)
                val busy = CountDownLatch(1)
                TvRipperThreads.post {
                    busy.countDown()
                    Thread.sleep(1500)
                }
                busy.await()
                val from = body.size()
                val began = System.nanoTime()
                socket.soTimeout = 50
                while (System.nanoTime() - began < 1_000_000_000L) check(read() >= 0)
                val during = body.size() - from
                socket.soTimeout = 30_000
                while (read() >= 0) {
                    // The rest, to the end.
                }
                assertTrue("$during bytes while the loop was busy", during >= 128 * 1024)
                assertArrayEquals(slow.source, body.toByteArray())
            }
        }
    }

    @Test
    fun piecesArrivingAtTheUsualSpeedGetNoSecondCopy() {
        cdn.source = source(3 shl 20) { it % 251 }
        replace(newProxy(8))
        assertArrayEquals(cdn.source, fetch(register("/pace", "/pace-b")).body)
        // A copy asks for the same piece end as its first copy.
        val ends = cdn.requests.filter { it.second >= 65536 }.map { it.third }
        assertTrue("${ends.size - ends.toSet().size} copies", ends.size - ends.toSet().size <= 3)
    }

    @Test
    fun interruptedVerifiedPiecesResumeWithoutDroppingOrRepeatingBytes() {
        replace(newProxy(8))
        assertArrayEquals(cdn.source, fetch(register("/resume")).body)
        val pieces = cdn.requests.filter { it.second >= 65536 }
        assertTrue(pieces.any { a -> pieces.any { b -> a.third == b.third && b.second == a.second + 65536 } })
    }

    @Test
    fun aHedgeResumesTheLivePrimaryPrefixOnADifferentNode() {
        val began = System.nanoTime()
        assertArrayEquals(cdn.source, fetch(register("/resume-primary", "/resume-backup")).body)
        assertTrue(System.nanoTime() - began < 3_000_000_000L)
        val originals = cdn.requests.filter { it.first == "/resume-primary" && it.second >= 65536 }
        assertTrue(
            originals.any { a ->
                cdn.requests.any { b -> b.first == "/resume-backup" && b.third == a.third && b.second == a.second + 65536 }
            },
        )
    }

    // M18.5's device check: what the Kotlin engine does past the Dart's,
    // against a CDN that keeps its connections open.

    @Test
    fun connectionsStayOpenForTheNextPieces() {
        // Without warm-ups: they take no slot, so how many connections each
        // session holds at its peak, and so how many the next finds idle,
        // would depend on their timing (M18.3).
        KeepAliveCdn(source(6 shl 20)).use { far ->
            replace(newProxy(8, warmUp = false))
            val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v"))) }
            assertArrayEquals(far.source, fetch(url).body)
            val accepts = far.accepts.get()
            val requests = far.requests.size
            // Android's HttpURLConnection kept 5 idle connections for the app,
            // so most pieces paid a new TLS handshake on the TV.
            assertTrue("$accepts connections for $requests requests", requests >= 2 * accepts)
            // The next session takes the same idle connections.
            replace(newProxy(8, warmUp = false))
            val again = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/w"))) }
            assertArrayEquals(far.source, fetch(again).body)
            assertTrue("${far.accepts.get() - accepts} new connections", far.accepts.get() - accepts <= 2)
        }
    }

    @Test
    fun aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead() {
        // On `<physical-tv>` a new connection to a mirror answered in about
        // 1 s and a reused one in 0.3 s, and a start at a resume position
        // paid for new ones twice: the head's race, then the pieces after it
        // (M18.3's trace). Here a new connection costs 500 ms more. Without
        // the warm-ups such a start took 0.5-0.7 s here, and 0.4 s once the
        // probe's copies raced at once, each leaving a connection open.
        fun start(warmUp: Boolean): Pair<Long, Int> {
            val cdns = List(3) { KeepAliveCdn(source(16 shl 20), headMs = 30, connectionBps = 4 shl 20, connectMs = 500) }
            try {
                replace(newProxy(16, warmUp = warmUp))
                val url = runBlocking { proxy.registerCandidates(cdns.map { it.endpoint("/v") }) }
                // The player reads the index from byte 0, then asks for the
                // resume position.
                val uri = URI(url)
                Socket(uri.host, uri.port).use { socket ->
                    socket.soTimeout = 30_000
                    socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    var read = 0
                    val buffer = ByteArray(4096)
                    while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                }
                Thread.sleep(700)
                val accepts = cdns.sumOf { it.accepts.get() }
                val began = System.nanoTime()
                val reply = fetch(url, range = "bytes=${8 shl 20}-${(10 shl 20) - 1}")
                val took = (System.nanoTime() - began) / 1_000_000
                assertArrayEquals(cdns[0].source.copyOfRange(8 shl 20, 10 shl 20), reply.body)
                return took to cdns.sumOf { it.accepts.get() } - accepts
            } finally {
                cdns.forEach { it.close() }
            }
        }
        warmTheJvm()
        val (warm, warmConnections) = start(warmUp = true)
        assertTrue("$warm ms", warm < 400)
        assertEquals("new connections", 0, warmConnections)
    }

    @Test
    fun aStartAtAResumePositionRacesTheNodeThatServedTheIndex() {
        // The play API's own node (`mirrorakam` on `<physical-tv>`) answered
        // a new connection in about 0.24 s, and the mirrors in about 1 s.
        // A start from byte 0 already took its first pieces from it through
        // the probe; a start at a resume position only raced the mirrors
        // (M18.3). Here each mirror's answer takes 600 ms.
        KeepAliveCdn(source(16 shl 20), headMs = 600, connectionBps = 4 shl 20).use { a ->
            KeepAliveCdn(source(16 shl 20), headMs = 600, connectionBps = 4 shl 20).use { b ->
                KeepAliveCdn(source(16 shl 20), connectionBps = 4 shl 20).use { original ->
                    replace(newProxy(16, warmUp = false))
                    val url = runBlocking {
                        proxy.registerCandidates(
                            listOf(a.endpoint("/v"), b.endpoint("/v")),
                            listOf(original.endpoint("/v")),
                        )
                    }
                    val uri = URI(url)
                    Socket(uri.host, uri.port).use { socket ->
                        socket.soTimeout = 30_000
                        socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                        val input = BufferedInputStream(socket.getInputStream())
                        readHead(input)
                        var read = 0
                        val buffer = ByteArray(4096)
                        while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                    }
                    val began = System.nanoTime()
                    val reply = fetch(url, range = "bytes=${8 shl 20}-${(10 shl 20) - 1}")
                    val took = (System.nanoTime() - began) / 1_000_000
                    assertArrayEquals(a.source.copyOfRange(8 shl 20, 10 shl 20), reply.body)
                    val served = original.requests.count { it.first >= (8 shl 20) }
                    assertTrue("the original served $served pieces", original.requests.any { it.first == 8L shl 20 })
                    // A mirror's head alone takes 600 ms.
                    assertTrue("$took ms", took < 600)
                }
            }
        }
    }

    @Test
    fun aStartAtAResumePositionUsesConnectionsToTheIndexsNodeOpenedWhileTheIndexIsRead() {
        // The node that served the index, the play API's own on
        // `<physical-tv>`, takes most of a resume start's first copies. Its
        // copies on new connections were the ones that sat silent: 15 of 126
        // (12 %) at that burst, against one on a reused connection (M18.3's
        // seventh check). Here a new connection to it costs 500 ms, and each
        // mirror's answer 600 ms.
        warmTheJvm()
        KeepAliveCdn(source(16 shl 20), headMs = 600, connectionBps = 4 shl 20).use { a ->
            KeepAliveCdn(source(16 shl 20), headMs = 600, connectionBps = 4 shl 20).use { b ->
                KeepAliveCdn(source(16 shl 20), connectionBps = 4 shl 20, connectMs = 500).use { original ->
                    replace(newProxy(16))
                    val url = runBlocking {
                        proxy.registerCandidates(
                            listOf(a.endpoint("/v"), b.endpoint("/v")),
                            listOf(original.endpoint("/v")),
                        )
                    }
                    val uri = URI(url)
                    Socket(uri.host, uri.port).use { socket ->
                        socket.soTimeout = 30_000
                        socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                        val input = BufferedInputStream(socket.getInputStream())
                        readHead(input)
                        var read = 0
                        val buffer = ByteArray(4096)
                        while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                    }
                    // The player sets up its decoders.
                    Thread.sleep(1200)
                    val accepts = original.accepts.get()
                    val began = System.nanoTime()
                    val reply = fetch(url, range = "bytes=${8 shl 20}-${(10 shl 20) - 1}")
                    val took = (System.nanoTime() - began) / 1_000_000
                    val opened = original.accepts.get() - accepts
                    assertArrayEquals(a.source.copyOfRange(8 shl 20, 10 shl 20), reply.body)
                    // 0.6 s with 3 new connections to it without its
                    // warm-ups; 0.15 s with none.
                    assertEquals("new connections to the original", 0, opened)
                    assertTrue("$took ms", took < 400)
                }
            }
        }
    }

    @Test
    fun aStartsPiecesSkipMirrorsThatHaveNotAnsweredTheirWarmUps() {
        // Three of 34 starts on `<physical-tv>` stalled on pieces whose
        // copies went to mirrors that never answered, their warm-ups waiting
        // since the open, while the index's node sat idle: a node with no
        // answer yet ranked as the session's average, ahead of it (M18.3's
        // eighth check). Here two mirrors take connections and never
        // answer, and a new connection to the index's node costs 400 ms.
        warmTheJvm()
        val silent = List(2) { KeepAliveCdn(source(24 shl 20), headMs = 30_000) }
        try {
            KeepAliveCdn(source(24 shl 20), connectionBps = 1 shl 20, connectMs = 400).use { original ->
                replace(newProxy(16))
                val url = runBlocking {
                    proxy.registerCandidates(silent.map { it.endpoint("/v") }, listOf(original.endpoint("/v")))
                }
                val uri = URI(url)
                Socket(uri.host, uri.port).use { socket ->
                    socket.soTimeout = 30_000
                    socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    var read = 0
                    val buffer = ByteArray(4096)
                    while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                }
                // The player sets up its decoders.
                Thread.sleep(1200)
                val began = System.nanoTime()
                val reply = fetch(url, range = "bytes=${8 shl 20}-${(16 shl 20) - 1}")
                val took = (System.nanoTime() - began) / 1_000_000
                assertArrayEquals(original.source.copyOfRange(8 shl 20, 16 shl 20), reply.body)
                // Pieces after the head that went to the silent mirrors.
                val asked = silent.sumOf { cdn -> cdn.requests.count { it.first > (8 shl 20) } }
                assertTrue("$took ms, $asked pieces asked of the silent mirrors", took < 1400)
            }
        } finally {
            silent.forEach { it.close() }
        }
    }

    @Test
    fun aStartsPiecesKeepTheirSizeWhenMirrorsAreLeftOut() {
        // Sized by the nodes that were left, a start's pieces grew from
        // about 0.29 MB to 0.33-0.5 MB on `<physical-tv>`, and resume starts
        // reached their first frame about 0.4 s later (M18.3's ninth check).
        // Here two of six mirrors never answer.
        warmTheJvm()
        val silent = List(2) { KeepAliveCdn(source(24 shl 20), headMs = 30_000) }
        val answering = List(4) { KeepAliveCdn(source(24 shl 20), connectionBps = 1 shl 20, connectMs = 400) }
        try {
            KeepAliveCdn(source(24 shl 20), connectionBps = 1 shl 20, connectMs = 400).use { original ->
                replace(newProxy(16))
                val url = runBlocking {
                    proxy.registerCandidates((silent + answering).map { it.endpoint("/v") }, listOf(original.endpoint("/v")))
                }
                val uri = URI(url)
                Socket(uri.host, uri.port).use { socket ->
                    socket.soTimeout = 30_000
                    socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    var read = 0
                    val buffer = ByteArray(4096)
                    while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                }
                Thread.sleep(1200)
                val reply = fetch(url, range = "bytes=${8 shl 20}-${(16 shl 20) - 1}")
                assertArrayEquals(original.source.copyOfRange(8 shl 20, 16 shl 20), reply.body)
                val pieces = (answering + original).flatMap { cdn -> cdn.requests.map { it.first to it.second } }
                    .filter { it.first in (8 shl 20) + 1 until (10 shl 20) }
                    .distinct()
                    .sortedBy { it.first }
                val largest = pieces.maxOf { it.second - it.first + 1 }
                assertTrue("a start's piece of $largest bytes", largest <= 300_000)
            }
        } finally {
            (silent + answering).forEach { it.close() }
        }
    }

    @Test
    fun aSlowPieceDoesNotHoldTheOnesBehindIt() {
        // The piece at 1 MiB waits 1.5 s before its body; one node, so no copy.
        KeepAliveCdn(source(8 shl 20), stallAt = 1L shl 20, stallMs = 1500).use { far ->
            replace(newProxy(8))
            val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v"))) }
            assertArrayEquals(far.source, fetch(url).body)
            val released = far.releasedAt
            val before = far.requests.filter { it.third < released }.maxOf { it.second }
            // Dart's queue stopped near 3 MiB, a budget of pieces past it.
            assertTrue("requested up to $before while it waited", before >= (6L shl 20))
        }
    }

    @Test
    fun closingMidBodyLeavesNothingUncaught() {
        // Bodies at 64 KiB/s, so a close finds many of them mid-read. A
        // response closed on another thread during a read tripped Okio's
        // timeouts on `<physical-tv>`.
        KeepAliveCdn(source(16 shl 20), connectionBps = 64 * 1024).use { far ->
            val before = TvRipperThreads.uncaught.get()
            repeat(4) { round ->
                replace(newProxy(16))
                val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v$round"))) }
                val reading = pool.submit {
                    try {
                        fetch(url)
                    } catch (_: IOException) {
                    }
                }
                Thread.sleep(1500)
                proxy.close()
                reading.get(10, TimeUnit.SECONDS)
            }
            Thread.sleep(500)
            assertEquals(before, TvRipperThreads.uncaught.get())
        }
    }

    @Test
    fun piecesGrowOnALongRoute() {
        // A 250 ms wait for every head, then 320 KiB/s on each connection, at
        // 64 connections, where a 2 MiB window's pieces could be 64 KiB.
        KeepAliveCdn(source(12 shl 20), headMs = 250, connectionBps = 320 * 1024).use { far ->
            replace(newProxy(64))
            val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v"))) }
            assertArrayEquals(far.source, fetch(url).body)
            val sizes = far.requests.drop(far.requests.size / 2).map { it.second - it.first + 1 }.sorted()
            val median = sizes[sizes.size / 2]
            // Counting the wait in the pace kept them at the 64 KiB floor.
            assertTrue("median piece $median of ${sizes.size}", median >= 192 * 1024)
        }
    }

    @Test
    fun aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough() {
        // 8 connections at 280 KiB/s each, for a video of 256 KiB a second:
        // full speed fills about 7.7 seconds a second. A pace from 2 s ahead
        // (20 s in the app) is reached within the rate's first 4 s.
        KeepAliveCdn(source(40 shl 20), connectionBps = 280 * 1024).use { far ->
            replace(TvRipperProxy(8, userAgent = "test", pace = TvRipperPace(from = 2.0)).also { runBlocking { it.start() } })
            val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v"))) }
            val bps = 256 * 1024.0
            val read = java.util.concurrent.atomic.AtomicLong()
            val wrong = AtomicInteger()
            val low = AtomicBoolean()
            val stop = AtomicBoolean()
            val uri = URI(url)
            val reader = pool.submit {
                Socket(uri.host, uri.port).use { socket ->
                    socket.getOutputStream().write("GET ${uri.path} HTTP/1.1\r\nRange: bytes=0-\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    val buffer = ByteArray(65536)
                    while (!stop.get()) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        val at = read.getAndAdd(n.toLong()).toInt()
                        for (i in 0 until n) if (buffer[i] != far.source[at + i]) wrong.incrementAndGet()
                    }
                }
            }
            val started = System.nanoTime()
            val signals = pool.submit {
                while (!stop.get()) {
                    val playing = (System.nanoTime() - started) / 1e9
                    // Below the pace's level the fill is at full speed again.
                    val ahead = if (low.get()) 0.5 else read.get() / bps - playing
                    proxy.buffer(ahead, true)
                    Thread.sleep(100)
                }
            }
            fun rate(seconds: Long): Double {
                val from = read.get()
                Thread.sleep(seconds * 1000)
                return (read.get() - from) / seconds.toDouble()
            }
            // The player takes in-order bytes, which a slow piece holds back
            // and lets go together; the requests show the pace itself.
            Thread.sleep(6000)
            val from = System.nanoTime()
            val writes = proxy.writes.get()
            val delivered = read.get()
            Thread.sleep(8000)
            val to = System.nanoTime()
            val perWrite = (read.get() - delivered) / max(1, proxy.writes.get() - writes)
            val window = far.requests.filter { it.third in from until to }
            val paced = window.sumOf { it.second - it.first + 1 } / 8.0
            val largest = window.maxOfOrNull { it.second - it.first + 1 } ?: 0L
            low.set(true)
            Thread.sleep(500)
            val full = rate(3)
            stop.set(true)
            proxy.close()
            signals.get(5, TimeUnit.SECONDS)
            reader.get(5, TimeUnit.SECONDS)
            // 1.25 times the video's rate, give or take a piece.
            assertTrue("paced at $paced B/s", paced in bps * 1.05..bps * 1.5)
            assertTrue("full speed $full B/s against $paced", full > 3 * paced)
            // The CDN sends 16 KiB at a time; held 10 s, they go out together.
            assertTrue("$perWrite bytes a write", perWrite >= 96 * 1024)
            // Held 10 s, pieces of about 2 s of a connection's transfer
            // (512 KiB here, against 330 KiB before): a request each cost as
            // much as its body at 128 KiB.
            assertTrue("pieces of $largest bytes", largest >= 512 * 1024)
            assertEquals(0, wrong.get())
        }
    }

    @Test
    fun aPieceWhoseTwoCopiesAreSilentGetsAThirdAtAStart() {
        // Two fast nodes stop answering from 1 MiB on; the third is slower,
        // so a piece's first copy goes to the other silent node. At a start
        // the player waits for each piece in line: a third copy comes once
        // both are silent, in place of the one silent longest, not after the
        // 4 s gap that ends them.
        val bytes = source(8 shl 20)
        val stallAt = 1L shl 20
        KeepAliveCdn(bytes, connectionBps = 1 shl 20, stallAt = stallAt, stallMs = 10_000, stallEvery = true).use { a ->
            KeepAliveCdn(bytes, connectionBps = 1 shl 20, stallAt = stallAt, stallMs = 10_000, stallEvery = true).use { b ->
                KeepAliveCdn(bytes, connectionBps = 256 * 1024).use { c ->
                    replace(newProxy(8))
                    val url = runBlocking {
                        proxy.registerCandidates(listOf(a.endpoint("/v"), b.endpoint("/v"), c.endpoint("/v")))
                    }
                    val began = System.nanoTime()
                    val result = fetch(url, range = "bytes=0-${(3 shl 20) - 1}")
                    val seconds = (System.nanoTime() - began) / 1e9
                    assertArrayEquals(bytes.copyOfRange(0, 3 shl 20), result.body)
                    val silent = (a.requests + b.requests).count { it.first >= stallAt }
                    assertTrue("no copy went to a silent node", silent > 0)
                    // 12.7 s with two copies a piece, each silent until the
                    // gap's timeout; 8.2 s with a third copy that waited for a
                    // connection; about 3.9 s in place of a silent one.
                    assertTrue("3 MiB took $seconds s", seconds < 6.0)
                }
            }
        }
    }

    @Test
    fun aFurtherCopyKeepsTheRescueWhenTheFirstCopyHasEnded() {
        // From 1 MiB on, the fastest node ends every body halfway, a slower
        // one answers after 1.5 s, and the slowest after 10 s. A piece whose
        // first copy ended and whose rescue is still silent gets a third
        // copy beside the rescue, not in its place: on `<physical-tv>` the
        // third took the rescue's place and hung alone 6.7 s (M18.3).
        val bytes = source(8 shl 20)
        val from = 1L shl 20
        KeepAliveCdn(bytes, connectionBps = 4 shl 20, cutFrom = from).use { a ->
            KeepAliveCdn(bytes, connectionBps = 2 shl 20, stallAt = from, stallMs = 1500, stallEvery = true).use { b ->
                KeepAliveCdn(bytes, connectionBps = 1 shl 20, stallAt = from, stallMs = 10_000, stallEvery = true).use { c ->
                    replace(newProxy(8, warmUp = false))
                    val url = runBlocking {
                        proxy.registerCandidates(listOf(a.endpoint("/v"), b.endpoint("/v"), c.endpoint("/v")))
                    }
                    val began = System.nanoTime()
                    val result = fetch(url, range = "bytes=0-${(3 shl 20) - 1}")
                    val seconds = (System.nanoTime() - began) / 1e9
                    assertArrayEquals(bytes.copyOfRange(0, 3 shl 20), result.body)
                    // Each piece past 1 MiB waits at most for the slower
                    // node's 1.5 s; one left on the slowest waits for its
                    // 5.5 s timeout.
                    assertTrue("3 MiB took $seconds s", seconds < 4.5)
                }
            }
        }
    }

    @Test
    fun aPieceWhoseCopiesAreAllSilentGoesToTheNextNodes() {
        // Three fast nodes answer every request from 1 MiB on and then send
        // nothing; a fourth, slower, works. A piece whose copies all went to
        // silent nodes moves on after 2 s, not after their timeouts: on
        // `<physical-tv>` a piece's two rescues sent nothing until their
        // 5.5 s timeouts, and 4K stalled 4.7 s (M18.3's fifth check).
        val bytes = source(8 shl 20)
        val stallAt = 1L shl 20
        fun silent() = KeepAliveCdn(bytes, connectionBps = 2 shl 20, stallAt = stallAt, stallMs = 10_000, stallEvery = true)
        silent().use { a ->
            silent().use { b ->
                silent().use { c ->
                    KeepAliveCdn(bytes, connectionBps = 512 * 1024).use { d ->
                        replace(newProxy(8, warmUp = false))
                        val url = runBlocking {
                            proxy.registerCandidates(listOf(a, b, c, d).map { it.endpoint("/v") })
                        }
                        val began = System.nanoTime()
                        val result = fetch(url, range = "bytes=0-${(2 shl 20) - 1}")
                        val seconds = (System.nanoTime() - began) / 1e9
                        assertArrayEquals(bytes.copyOfRange(0, 2 shl 20), result.body)
                        val silent = (a.requests + b.requests + c.requests).count { it.first >= stallAt }
                        assertTrue("no copy went to a silent node", silent >= 3)
                        // 7.0 s waiting for the copies' timeouts; 3.5 s
                        // moving on after 2 s.
                        assertTrue("2 MiB took $seconds s", seconds < 5.5)
                    }
                }
            }
        }
    }

    @Test
    fun aStalledPieceIsStillCopiedOnceThePlayerHoldsEnough() {
        // Held 10 s, the copies are checked four times a second. A node that
        // stops sending from 6 MiB on still has each of its pieces copied
        // from the other within about a second, not once the stalled call
        // times out (5.5 s in here).
        val bytes = source(40 shl 20)
        val stallAt = 6L shl 20
        KeepAliveCdn(bytes, connectionBps = 512 * 1024, stallAt = stallAt, stallMs = 10_000, stallEvery = true).use { stuck ->
            KeepAliveCdn(bytes, connectionBps = 512 * 1024).use { good ->
                replace(TvRipperProxy(8, userAgent = "test", pace = TvRipperPace(from = 2.0)).also { runBlocking { it.start() } })
                val url = runBlocking { proxy.registerCandidates(listOf(stuck.endpoint("/v"), good.endpoint("/v"))) }
                val bps = 256 * 1024.0
                val read = java.util.concurrent.atomic.AtomicLong()
                val wrong = AtomicInteger()
                val stop = AtomicBoolean()
                val uri = URI(url)
                val reader = pool.submit {
                    Socket(uri.host, uri.port).use { socket ->
                        socket.getOutputStream().write("GET ${uri.path} HTTP/1.1\r\nRange: bytes=0-\r\n\r\n".toByteArray())
                        val input = BufferedInputStream(socket.getInputStream())
                        readHead(input)
                        val buffer = ByteArray(65536)
                        while (!stop.get()) {
                            val n = try {
                                input.read(buffer)
                            } catch (_: IOException) {
                                -1
                            }
                            if (n < 0) break
                            val at = read.getAndAdd(n.toLong()).toInt()
                            for (i in 0 until n) if (buffer[i] != bytes[at + i]) wrong.incrementAndGet()
                        }
                    }
                }
                val started = System.nanoTime()
                val signals = pool.submit {
                    while (!stop.get()) {
                        proxy.buffer(read.get() / bps - (System.nanoTime() - started) / 1e9, true)
                        Thread.sleep(100)
                    }
                }
                Thread.sleep(14_000)
                val cutoff = System.nanoTime() - 3_000_000_000L
                stop.set(true)
                proxy.close()
                signals.get(5, TimeUnit.SECONDS)
                reader.get(5, TimeUnit.SECONDS)
                // The stuck node's own pieces, not its copies of the other's.
                val stalled = stuck.requests.filter { (start, end, at) ->
                    start >= stallAt && at < cutoff && good.requests.none { it.second == end && it.third < at }
                }
                assertTrue("no piece stalled", stalled.isNotEmpty())
                for ((start, end, at) in stalled) {
                    val copy = good.requests.firstOrNull { it.second == end && it.third >= at }
                    assertNotNull("$start-$end was not copied", copy)
                    val after = (copy!!.third - at) / 1e6
                    assertTrue("$start-$end copied after $after ms", after < 2500)
                }
                assertTrue("read ${read.get()}", read.get() > stallAt + (1L shl 20))
                assertEquals(0, wrong.get())
            }
        }
    }

    @Test
    fun aPacedVideoWaitsForItsTurnWithoutEndingTheResponse() {
        // Pieces of about 340 KiB take 0.7 s at 512 KiB/s, and paced at
        // 160 KiB/s the next comes about 2 s after the last: every piece in
        // flight is passed on before the next one's turn.
        KeepAliveCdn(source(40 shl 20), connectionBps = 512 * 1024).use { far ->
            replace(TvRipperProxy(8, userAgent = "test", pace = TvRipperPace(from = 2.0)).also { runBlocking { it.start() } })
            val url = runBlocking { proxy.registerCandidates(listOf(far.endpoint("/v"))) }
            val bps = 128 * 1024.0
            val read = java.util.concurrent.atomic.AtomicLong()
            val ended = AtomicBoolean()
            val stop = AtomicBoolean()
            val uri = URI(url)
            val reader = pool.submit {
                Socket(uri.host, uri.port).use { socket ->
                    socket.getOutputStream().write("GET ${uri.path} HTTP/1.1\r\nRange: bytes=0-\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    val buffer = ByteArray(65536)
                    while (!stop.get()) {
                        val n = try {
                            input.read(buffer)
                        } catch (_: IOException) {
                            -1
                        }
                        if (n < 0) {
                            ended.set(true)
                            break
                        }
                        read.addAndGet(n.toLong())
                    }
                }
            }
            val started = System.nanoTime()
            val signals = pool.submit {
                while (!stop.get()) {
                    proxy.buffer(read.get() / bps - (System.nanoTime() - started) / 1e9, true)
                    Thread.sleep(100)
                }
            }
            Thread.sleep(6000)
            val before = read.get()
            Thread.sleep(8000)
            val after = read.get()
            val endedEarly = ended.get()
            stop.set(true)
            proxy.close()
            signals.get(5, TimeUnit.SECONDS)
            reader.get(5, TimeUnit.SECONDS)
            assertFalse("the response ended at $after of ${far.source.size}", endedEarly)
            // Paced, still: 1.25 times the video's rate, give or take a piece.
            assertTrue("${(after - before) / 8} B/s", (after - before) / 8.0 in bps * .8..bps * 2.2)
        }
    }

    @Test
    fun warmUpTimesOutHangingMirrorsAndExcludesThemAtStart() {
        // Hanging mirrors whose warm-ups never answer are aborted by the 3 s
        // watchdog and recorded with ~3 s latency; answerMs keeps them
        // excluded from start pieces even after settled() clears asking.
        warmTheJvm()
        val silent = List(2) { KeepAliveCdn(source(24 shl 20), headMs = 30_000) }
        try {
            KeepAliveCdn(source(24 shl 20), connectionBps = 2 shl 20, connectMs = 200).use { original ->
                replace(newProxy(16))
                val url = runBlocking {
                    proxy.registerCandidates(silent.map { it.endpoint("/v") }, listOf(original.endpoint("/v")))
                }
                val uri = URI(url)
                Socket(uri.host, uri.port).use { socket ->
                    socket.soTimeout = 30_000
                    socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\n\r\n".toByteArray())
                    val input = BufferedInputStream(socket.getInputStream())
                    readHead(input)
                    var read = 0
                    val buffer = ByteArray(4096)
                    while (read < 4096) read += input.read(buffer, 0, 4096 - read).also { check(it > 0) }
                }
                // Wait past the 3 s warm-up watchdog so settled() has cleared asking.
                Thread.sleep(3500)
                val began = System.nanoTime()
                val reply = fetch(url, range = "bytes=${8 shl 20}-${(16 shl 20) - 1}")
                val took = (System.nanoTime() - began) / 1_000_000
                assertArrayEquals(original.source.copyOfRange(8 shl 20, 16 shl 20), reply.body)
                assertTrue("warm-up never ran", silent.all { cdn -> cdn.requests.any { it.first == 0L && it.second == 0L } })
                val primarySilent = silent.sumOf { cdn ->
                    cdn.requests.count { req ->
                        req.first > (8 shl 20) &&
                            original.requests.none { orig ->
                                orig.first <= req.first && orig.second == req.second && orig.third <= req.third
                            }
                    }
                }
                assertEquals("silent mirrors chosen as primary after warm-up timeout", 0, primarySilent)
                assertTrue("$took ms", took < 2000)
            }
        } finally {
            silent.forEach { it.close() }
        }
    }

    @Test
    fun aStartWarmsThePlayApisOwnNodeAtRegistration() {
        // A non-relay originals URL outside urls is warmed at
        // registerCandidates(), before the player's first GET; relays in
        // originals are skipped, and the probe's later warmOpener deduplicates.
        warmTheJvm()
        KeepAliveCdn(source(2 shl 20), connectionBps = 2 shl 20).use { mirror ->
            KeepAliveCdn(source(2 shl 20), connectionBps = 2 shl 20).use { relay ->
                KeepAliveCdn(source(2 shl 20), connectionBps = 2 shl 20).use { original ->
                    replace(newProxy(8))
                    val url = runBlocking {
                        proxy.registerCandidates(
                            listOf(mirror.endpoint("/v")),
                            listOf(relay.endpoint("/v?os=mcdn"), original.endpoint("/v")),
                        )
                    }
                    val deadline = System.nanoTime() + 2_000_000_000L
                    while (original.requests.count { it.first == 0L && it.second == 0L } < 8 && System.nanoTime() < deadline) {
                        Thread.sleep(20)
                    }
                    assertEquals(8, original.requests.count { it.first == 0L && it.second == 0L })
                    assertEquals(0, relay.requests.size)
                    assertArrayEquals(original.source, fetch(url).body)
                    assertEquals(8, original.requests.count { it.first == 0L && it.second == 0L })
                }
            }
        }
    }

    @Test
    fun aStartSendsNoTrialPieceToUnmeasuredMirrorsBeforeHoldingEnough() {
        // Batches beyond the first budget stay off unmeasured mirrors while
        // !pace.holds(GATHER_AHEAD), and resume exploring once the player
        // signals it holds enough.
        warmTheJvm()
        val bytes = source(28 shl 20)
        KeepAliveCdn(bytes, connectionBps = 6 shl 20).use { original ->
            KeepAliveCdn(bytes, headMs = 400, connectionBps = 6 shl 20).use { m1 ->
                KeepAliveCdn(bytes, headMs = 400, connectionBps = 6 shl 20).use { m2 ->
                    replace(newProxy(8, warmUp = false))
                    val url = runBlocking {
                        proxy.registerCandidates(
                            listOf(original.endpoint("/v"), m1.endpoint("/v"), m2.endpoint("/v")),
                            listOf(original.endpoint("/v")),
                        )
                    }
                    val uri = URI(url)
                    Socket(uri.host, uri.port).use { socket ->
                        socket.soTimeout = 30_000
                        socket.getOutputStream().write(
                            "GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\nRange: bytes=0-\r\n\r\n".toByteArray(),
                        )
                        val input = BufferedInputStream(socket.getInputStream())
                        readHead(input)
                        val out = ByteArrayOutputStream()
                        val buf = ByteArray(65536)
                        while (out.size() < (1 shl 20)) {
                            val n = input.read(buf, 0, minOf(buf.size, (1 shl 20) - out.size()))
                            check(n > 0)
                            out.write(buf, 0, n)
                        }
                        // Past TvRipperPace.SETTLE_MS (500 ms) while AHEAD (12 MiB) fills.
                        Thread.sleep(700)
                        val fillDeadline = System.nanoTime() + 2_000_000_000L
                        while ((original.requests.maxOfOrNull { it.second } ?: 0L) < (12L shl 20) && System.nanoTime() < fillDeadline) {
                            Thread.sleep(20)
                        }
                        assertEquals(
                            "unmeasured mirrors asked before holding enough",
                            0,
                            (m1.requests + m2.requests).count { it.first > 0 },
                        )
                        proxy.buffer(12.0, true)
                        Thread.sleep(100)
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            out.write(buf, 0, n)
                        }
                        assertArrayEquals(bytes, out.toByteArray())
                        assertTrue(
                            "unmeasured mirrors never explored after holding enough",
                            (m1.requests + m2.requests).any { it.first >= (12L shl 20) },
                        )
                    }
                }
            }
        }
    }

    @Test
    fun aPieceWhoseCopiesTrickleGetsAThirdCopyAndEscapesAtAStart() {
        // Two fast nodes trickle at 24 KiB/s from 1 MiB on (still answering
        // every ~42 ms so they are not silent); allSilent detects the trickle
        // against the 1 MiB/s route, replaces the slower trickling copy, and
        // launches a 3rd copy on c so the start finishes fast.
        val bytes = source(8 shl 20)
        val trickleFrom = 1L shl 20
        KeepAliveCdn(bytes, connectionBps = 1 shl 20, trickleFrom = trickleFrom, trickleBps = 24 * 1024).use { a ->
            KeepAliveCdn(bytes, connectionBps = 1 shl 20, trickleFrom = trickleFrom, trickleBps = 24 * 1024).use { b ->
                KeepAliveCdn(bytes, connectionBps = 512 * 1024).use { c ->
                    replace(newProxy(8))
                    val url = runBlocking {
                        proxy.registerCandidates(listOf(a.endpoint("/v"), b.endpoint("/v"), c.endpoint("/v")))
                    }
                    val began = System.nanoTime()
                    val result = fetch(url, range = "bytes=0-${(3 shl 20) - 1}")
                    val seconds = (System.nanoTime() - began) / 1e9
                    assertArrayEquals(bytes.copyOfRange(0, 3 shl 20), result.body)
                    assertTrue("no copy went to a trickling node", (a.requests + b.requests).any { it.first >= trickleFrom })
                    assertTrue("3rd copy never tried c", c.requests.any { it.first >= trickleFrom })
                    assertTrue("3 MiB took $seconds s", seconds < 6.0)
                }
            }
        }
    }

    @Test
    fun nudgeForSeekFlushesGatheredBytesImmediatelyWithoutBreakingDelivery() {
        warmTheJvm()
        val bytes = source(4 shl 20)
        KeepAliveCdn(bytes, connectionBps = 2 shl 20, trickleFrom = 512 * 1024L, trickleBps = 32 * 1024).use { cdn ->
            replace(newProxy(4, warmUp = false))
            val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
            val uri = URI(url)
            Socket(uri.host, uri.port).use { socket ->
                socket.soTimeout = 30_000
                socket.getOutputStream().write(
                    "GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\nRange: bytes=0-\r\n\r\n".toByteArray(),
                )
                val input = BufferedInputStream(socket.getInputStream())
                readHead(input)
                val buf = ByteArray(65536)
                var totalRead = 0
                while (totalRead < 512 * 1024) {
                    val n = input.read(buf, 0, minOf(buf.size, 512 * 1024 - totalRead))
                    check(n > 0)
                    totalRead += n
                }
                // Past TvRipperPace.SETTLE_MS (500 ms) so buffer(30.0, true) engages GATHER_AHEAD.
                Thread.sleep(600)
                proxy.buffer(30.0, true)
                // Drain any bytes sent before gathering kicked in until the writer parks on GATHER (256 KiB).
                socket.soTimeout = 50
                while (true) {
                    val n = try {
                        input.read(buf)
                    } catch (_: SocketTimeoutException) {
                        break
                    }
                    check(n > 0)
                    totalRead += n
                }
                // Let < 256 KiB trickle into the proxy, confirming it stays held by gathering.
                Thread.sleep(200)
                try {
                    val n = input.read(buf)
                    fail("expected bytes < 256 KiB to stay gathered, but read $n bytes")
                } catch (_: SocketTimeoutException) {
                }

                // nudgeForSeek() must flush the gathered bytes in < 200 ms with no IOException.
                socket.soTimeout = 200
                val nudgeAt = System.nanoTime()
                proxy.nudgeForSeek()
                val flushed = input.read(buf)
                val tookMs = (System.nanoTime() - nudgeAt) / 1_000_000
                assertTrue("expected gathered bytes after nudgeForSeek(), got $flushed", flushed > 0)
                assertTrue("expected < 256 KiB flushed, got $flushed", flushed < 256 * 1024)
                assertTrue("nudgeForSeek took $tookMs ms", tookMs < 200)
                assertArrayEquals(bytes.copyOfRange(totalRead, totalRead + flushed), buf.copyOfRange(0, flushed))
                totalRead += flushed

                // Subsequent delivery continues uninterrupted without IOException.
                socket.soTimeout = 5_000
                proxy.buffer(0.0, true)
                val next = input.read(buf)
                assertTrue("expected uninterrupted subsequent delivery, got $next", next > 0)
                assertArrayEquals(bytes.copyOfRange(totalRead, totalRead + next), buf.copyOfRange(0, next))
            }
        }
    }

    /** A player's open request, whose bytes are checked against [source] as they are read. */
    private inner class Reading(url: String, private val source: ByteArray) : AutoCloseable {
        private val uri = URI(url)
        private val socket = Socket(uri.host, uri.port)
        private val input = BufferedInputStream(socket.getInputStream())
        private val buffer = ByteArray(65536)
        @Volatile var total = 0

        init {
            socket.getOutputStream().write("GET ${uri.rawPath} HTTP/1.1\r\nRange: bytes=0-\r\n\r\n".toByteArray())
            socket.soTimeout = 10_000
            readHead(input)
        }

        /** The bytes of one read, or 0 when none came for [ms]. */
        fun read(ms: Int): Int {
            socket.soTimeout = ms
            val n = try {
                input.read(buffer)
            } catch (_: SocketTimeoutException) {
                return 0
            }
            check(n > 0) { "the response ended at $total" }
            assertArrayEquals(source.copyOfRange(total, total + n), buffer.copyOf(n))
            total += n
            return n
        }

        /** Every byte that comes until none did for [ms]. */
        fun drain(ms: Int): Int {
            val from = total
            while (read(ms) > 0) Unit
            return total - from
        }

        override fun close() = socket.close()
    }

    @Test
    fun aSlowPiecesBytesGoOutOnceThePlayerWaitedLongEnough() {
        // From 512 KiB on the only node sends 32 KiB a second, so 256 KiB
        // take the 8 s after which the player gives up. The clock is the
        // test's own: it stands still but where it is moved.
        warmTheJvm()
        val bytes = source(4 shl 20)
        val clock = AtomicLong()
        KeepAliveCdn(bytes, connectionBps = 2 shl 20, trickleFrom = 512 * 1024L, trickleBps = 32 * 1024).use { cdn ->
            replace(
                TvRipperProxy(4, userAgent = "test", pace = TvRipperPace(now = clock::get), warmUp = false)
                    .also { runBlocking { it.start() } },
            )
            val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
            Reading(url, bytes).use { player ->
                while (player.total < 512 * 1024) player.read(5_000)
                clock.addAndGet(TvRipperPace.SETTLE_MS)
                proxy.buffer(30.0, true)
                // The rest of the piece before, 256 KiB each 0.13 s.
                player.drain(400)
                repeat(3) { turn ->
                    // Held, as they aren't 256 KiB yet, however many reads
                    // they came in.
                    clock.addAndGet(2_400)
                    assertEquals("turn $turn, 2.4 s after the last write", 0, player.read(700))
                    val writes = proxy.writes.get()
                    clock.addAndGet(100)
                    val sent = player.drain(500)
                    assertTrue("turn $turn: $sent bytes 2.5 s after the last write", sent in 16 * 1024 until 256 * 1024)
                    // All of them in one write, and the next are held again.
                    assertEquals("turn $turn: writes", 1, proxy.writes.get() - writes)
                }
            }
        }
    }

    @Test
    fun bytesSentEarlyStayRightWhenAnotherCopyEndsThePiece() {
        // From 512 KiB on one node trickles, and the other ends its pieces
        // from the bytes it left off at. On a clock 25 times as fast, what
        // came goes out every 0.1 s, so pieces are passed on from both.
        warmTheJvm()
        val bytes = source(8 shl 20)
        val began = System.nanoTime()
        val fast = { (System.nanoTime() - began) / 40_000 }
        KeepAliveCdn(bytes, connectionBps = 2 shl 20, trickleFrom = 512 * 1024L, trickleBps = 64 * 1024).use { a ->
            KeepAliveCdn(bytes, connectionBps = 1 shl 20).use { b ->
                replace(
                    TvRipperProxy(8, userAgent = "test", pace = TvRipperPace(now = fast), warmUp = false)
                        .also { runBlocking { it.start() } },
                )
                val url = runBlocking { proxy.registerCandidates(listOf(a.endpoint("/v"), b.endpoint("/v"))) }
                val stop = AtomicBoolean()
                val signals = pool.submit {
                    while (!stop.get()) {
                        proxy.buffer(30.0, false)
                        Thread.sleep(20)
                    }
                }
                Reading(url, bytes).use { player ->
                    while (player.total < 6 shl 20) check(player.read(8_000) > 0) { "stopped at ${player.total}" }
                }
                stop.set(true)
                signals.get(5, TimeUnit.SECONDS)
                val shared = a.requests.count { (start, end, _) ->
                    start >= 512 * 1024 && b.requests.any { it.second == end && it.first > start }
                }
                assertTrue("no piece came from both nodes", shared > 0)
            }
        }
    }

    @Test
    fun aVeryLowBitratesNextPieceComesWithinFourSeconds() {
        // 0.4 Mbit/s, with 30 s held: 1 MiB took 16.8 s to be made up for at
        // 1.25 times that, and the player gave up after 8 s. The clock is the
        // test's own.
        warmTheJvm()
        val bytes = source(24 shl 20)
        val clock = AtomicLong()
        val pace = TvRipperPace(now = clock::get)
        repeat(60) {
            clock.addAndGet(100)
            pace.delivered(5_000)
            pace.buffer(25.0, playing = true)
        }
        assertEquals(50_000.0, pace.rate, 1_000.0)
        KeepAliveCdn(bytes, connectionBps = 1 shl 20).use { cdn ->
            replace(TvRipperProxy(8, userAgent = "test", pace = pace, warmUp = false).also { runBlocking { it.start() } })
            val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
            Reading(url, bytes).use { player ->
                while (player.total < 512 * 1024) player.read(5_000)
                clock.addAndGet(TvRipperPace.SETTLE_MS)
                proxy.buffer(30.0, false)
                // What was asked for at full speed, and the first paced piece.
                player.drain(1_500)
                repeat(4) { turn ->
                    val asked = cdn.requests.size
                    clock.addAndGet(3_900)
                    assertEquals("turn $turn, 3.9 s after the last piece", 0, player.drain(700))
                    assertEquals(asked, cdn.requests.size)
                    clock.addAndGet(100)
                    val came = player.drain(1_000)
                    assertEquals("turn $turn: pieces", 1, cdn.requests.size - asked)
                    // Four seconds' worth, so the pace is still 1.25 times.
                    assertEquals("turn $turn: bytes", 250_000.0, came.toDouble(), 5_000.0)
                }
            }
        }
    }

    @Test
    fun aPieceSilentAsTheBufferFallsGoesToTheNextNodes() {
        // Two fast nodes answer every request from 8 MiB on and then send
        // nothing; two slower ones work. The player holds 30 s while both
        // copies of a piece go to the silent two, and then under 10 s: the
        // piece moves on 2 s after its latest copy, not at that one's 4 s
        // limit.
        val bytes = source(40 shl 20)
        val stallAt = 8L shl 20
        fun silent() = KeepAliveCdn(bytes, connectionBps = 1 shl 20, stallAt = stallAt, stallMs = 20_000, stallEvery = true)
        fun works() = KeepAliveCdn(bytes, connectionBps = 512 * 1024)
        silent().use { a ->
            silent().use { b ->
                works().use { c ->
                    works().use { d ->
                        val nodes = listOf(a, b, c, d)
                        val peak = AtomicInteger()
                        replace(newProxy(8, onActive = { now -> peak.updateAndGet { max(it, now) } }, warmUp = false))
                        val url = runBlocking { proxy.registerCandidates(nodes.map { it.endpoint("/v") }) }
                        val held = AtomicReference(30.0)
                        val stop = AtomicBoolean()
                        val signals = pool.submit {
                            while (!stop.get()) {
                                proxy.buffer(held.get(), false)
                                Thread.sleep(50)
                            }
                        }
                        fun asked(node: KeepAliveCdn, end: Long) =
                            node.requests.filter { it.first >= stallAt && it.second == end }.map { it.third }
                        Reading(url, bytes).use { player ->
                            val reader = pool.submit {
                                while (!stop.get()) check(player.read(12_000) > 0) { "stopped at ${player.total}" }
                            }
                            // The pieces whose two copies are both silent.
                            fun silentPieces() = a.requests.filter { it.first >= stallAt }.map { it.second }.distinct()
                                .filter { asked(b, it).isNotEmpty() }
                            val limit = System.nanoTime() + 10_000_000_000L
                            while (silentPieces().isEmpty() && System.nanoTime() < limit) Thread.sleep(20)
                            Thread.sleep(500)
                            val stuck = silentPieces()
                            assertTrue("no piece had both its copies silent", stuck.isNotEmpty())
                            for (end in stuck) assertTrue(asked(c, end).isEmpty() && asked(d, end).isEmpty())
                            held.set(5.0)
                            Thread.sleep(6_000)
                            stop.set(true)
                            reader.get(15, TimeUnit.SECONDS)
                            for (end in stuck) {
                                val latest = (asked(a, end) + asked(b, end)).max()
                                val moved = (asked(c, end) + asked(d, end)).minOrNull()
                                assertNotNull("the piece to $end never moved on", moved)
                                val after = (moved!! - latest) / 1_000_000
                                assertTrue("the piece to $end moved on after $after ms", after in 1_500..3_200)
                            }
                            assertTrue("read ${player.total}", player.total > stuck.min())
                        }
                        signals.get(5, TimeUnit.SECONDS)
                        // No storm: a node is asked once for a piece, and the
                        // connections stay within their number.
                        val copies = nodes.flatMap { node -> node.requests.filter { it.first >= stallAt } }
                            .groupingBy { it.second }.eachCount()
                        assertTrue("$copies", copies.values.all { it <= 4 })
                        assertTrue("${peak.get()} at once", peak.get() <= 8)
                    }
                }
            }
        }
    }

    @Test
    fun aNodeThatIsOnlySlowGetsNoMoreCopiesAsTheBufferFalls() {
        // Every node sends 128 KiB a second. The player holds 30 s for the
        // first pieces and then under 10 s, with pieces of 2 s on their way:
        // none is silent, so none moves on.
        val bytes = source(16 shl 20)
        fun slow() = KeepAliveCdn(bytes, connectionBps = 128 * 1024)
        slow().use { a ->
            slow().use { b ->
                slow().use { c ->
                    replace(newProxy(8, warmUp = false))
                    val url = runBlocking { proxy.registerCandidates(listOf(a, b, c).map { it.endpoint("/v") }) }
                    val held = AtomicReference(30.0)
                    val stop = AtomicBoolean()
                    val signals = pool.submit {
                        while (!stop.get()) {
                            proxy.buffer(held.get(), false)
                            Thread.sleep(50)
                        }
                    }
                    Reading(url, bytes).use { player ->
                        while (player.total < 2 shl 20) check(player.read(8_000) > 0)
                        held.set(5.0)
                        val from = System.nanoTime()
                        while (player.total < 5 shl 20) check(player.read(8_000) > 0)
                        val pieces = (a.requests + b.requests + c.requests).filter { it.third >= from - 2_000_000_000L }
                            .groupBy { it.second }
                        val copied = pieces.values.count { it.size > 1 }
                        assertTrue("${pieces.size} pieces, $copied copied", copied * 4 <= pieces.size)
                        assertTrue("a piece had ${pieces.values.maxOf { it.size }} copies", pieces.values.all { it.size <= 2 })
                    }
                    stop.set(true)
                    signals.get(5, TimeUnit.SECONDS)
                }
            }
        }
    }

    @Test
    fun aPacedHeadPieceSilentOnItsFirstTwoNodesRescuesWhileANonHeadPieceStaysPaced() {
        // Player holds 30 s (>= GATHER_AHEAD) the whole time. Two fast nodes
        // hang before sending their 206 head from stallAt on; two slower nodes
        // work. Only the head piece at line.first() rescues after HEAD_SILENT_MS
        // (before watch()'s 5.5 s first-byte timeout) and finishes in < 7 s;
        // the non-head piece behind it must not rescue while still behind head.
        warmTheJvm()
        val bytes = source(8 shl 20)
        val stallAt = 4L shl 20
        fun silent() = KeepAliveCdn(
            bytes,
            connectionBps = 4 shl 20,
            headStallAt = stallAt,
            headStallMs = 20_000,
            headStallEvery = true,
        )
        fun works() = KeepAliveCdn(bytes, headMs = 20, connectionBps = 3 shl 20)
        silent().use { a ->
            silent().use { b ->
                works().use { c ->
                    works().use { d ->
                        val clock = AtomicLong(1_000L)
                        val pace = TvRipperPace(now = clock::get)
                        replace(newProxy(4, warmUp = false, pace = pace))
                        val url = runBlocking { proxy.registerCandidates(listOf(a, b, c, d).map { it.endpoint("/v") }) }
                        val stop = AtomicBoolean()
                        val signals = pool.submit {
                            while (!stop.get()) {
                                proxy.buffer(30.0, false)
                                Thread.sleep(50)
                            }
                        }
                        fun asked(node: KeepAliveCdn, end: Long) =
                            node.requests.filter { it.first >= stallAt && it.second == end }.map { it.third }
                        try {
                            Reading(url, bytes).use { player ->
                                val reader = pool.submit {
                                    while (!stop.get() && player.total < bytes.size) {
                                        check(player.read(12_000) > 0) { "stopped at ${player.total}" }
                                    }
                                }
                                // Wait until the player is near stallAt, then advance past SETTLE_MS
                                // so pace.holds(GATHER_AHEAD) is definitely true before stallAt.
                                val warmDeadline = System.nanoTime() + 10_000_000_000L
                                while (player.total < 512 * 1024 && System.nanoTime() < warmDeadline) Thread.sleep(20)
                                clock.addAndGet(TvRipperPace.SETTLE_MS)
                                proxy.buffer(30.0, false)
                                // Wait until both head and non-head pieces have silent copies on a and b.
                                fun stuckPieces() = (a.requests + b.requests)
                                    .filter { it.first >= stallAt }
                                    .map { it.second }
                                    .distinct()
                                    .sorted()
                                    .filter { asked(a, it).isNotEmpty() && asked(b, it).isNotEmpty() }
                                val waitDeadline = System.nanoTime() + 15_000_000_000L
                                while (stuckPieces().size < 2 && System.nanoTime() < waitDeadline) Thread.sleep(20)
                                assertTrue("expected pace to hold >= 10 s before stallAt", pace.holds(10.0))
                                val stuck = stuckPieces()
                                assertTrue("expected at least 2 stuck pieces, got $stuck", stuck.size >= 2)
                                val headEnd = stuck[0]
                                val behindEnd = stuck[1]
                                assertTrue(asked(c, headEnd).isEmpty() && asked(d, headEnd).isEmpty())
                                assertTrue(asked(c, behindEnd).isEmpty() && asked(d, behindEnd).isEmpty())

                                // Wait for head rescue to reach c or d while behindEnd is still non-head.
                                val rescueDeadline = System.nanoTime() + 10_000_000_000L
                                while (
                                    asked(c, headEnd).isEmpty() &&
                                    asked(d, headEnd).isEmpty() &&
                                    System.nanoTime() < rescueDeadline
                                ) {
                                    Thread.sleep(20)
                                }
                                val headMoved = (asked(c, headEnd) + asked(d, headEnd)).minOrNull()
                                assertNotNull("head piece to $headEnd never rescued", headMoved)
                                // Non-head piece behind it must NOT have rescued yet.
                                assertTrue(
                                    "non-head piece $behindEnd rescued early while head $headEnd was still pending",
                                    asked(c, behindEnd).isEmpty() && asked(d, behindEnd).isEmpty(),
                                )
                                // Head rescue must finish before Media3's 8 s read timeout (< 7 s).
                                val headFirst = (asked(a, headEnd) + asked(b, headEnd)).min()
                                val headLatest = (asked(a, headEnd) + asked(b, headEnd)).max()
                                val rescuedAfterLatestMs = (headMoved!! - headLatest) / 1_000_000
                                val rescueAfterFirstMs = (headMoved - headFirst) / 1_000_000
                                while (player.total <= headEnd && System.nanoTime() < rescueDeadline) Thread.sleep(20)
                                val headDoneMs = (System.nanoTime() - headFirst) / 1_000_000
                                assertTrue(
                                    "head piece rescued after $rescuedAfterLatestMs ms from latest copy (expected 4750..5499)",
                                    rescuedAfterLatestMs in 4_750..5_499,
                                )
                                assertTrue(
                                    "head piece completed in $headDoneMs ms (rescue at $rescueAfterFirstMs ms); expected < 7000 ms",
                                    headDoneMs < 7_000,
                                )
                                stop.set(true)
                                reader.get(15, TimeUnit.SECONDS)
                            }
                        } finally {
                            stop.set(true)
                            signals.get(5, TimeUnit.SECONDS)
                        }
                    }
                }
            }
        }
    }

    @Test
    fun aPacedHeadPieceReceivingBytesWithinHeadSilentWindowDoesNotRescue() {
        // Player holds 30 s (>= GATHER_AHEAD). The single 256 KiB tail piece at
        // stallAt delivers steady 40 KiB/s bytes (~6.4 s total, never silent
        // for 5 s) on node a while node b hangs before headers. Neither
        // HEAD_SILENT_MS nor trickling may trigger a rescue to c or d.
        warmTheJvm()
        val stallAt = 128L * 1024 + 4L * 1024 * 1024
        val bytes = source((stallAt + 256 * 1024).toInt())
        KeepAliveCdn(
            bytes,
            connectionBps = 4 shl 20,
            trickleFrom = stallAt,
            trickleBps = 40 * 1024,
        ).use { a ->
            KeepAliveCdn(
                bytes,
                headMs = 20,
                connectionBps = 4 shl 20,
                headStallAt = stallAt,
                headStallMs = 20_000,
                headStallEvery = true,
            ).use { b ->
                KeepAliveCdn(bytes, headMs = 150, connectionBps = 256 * 1024).use { c ->
                    KeepAliveCdn(bytes, headMs = 150, connectionBps = 256 * 1024).use { d ->
                        val clock = AtomicLong(1_000L)
                        val pace = TvRipperPace(now = clock::get)
                        replace(newProxy(2, warmUp = false, pace = pace))
                        val url = runBlocking { proxy.registerCandidates(listOf(a, b, c, d).map { it.endpoint("/v") }) }
                        val stop = AtomicBoolean()
                        val signals = pool.submit {
                            while (!stop.get()) {
                                proxy.buffer(30.0, false)
                                Thread.sleep(50)
                            }
                        }
                        try {
                            Reading(url, bytes).use { player ->
                                while (player.total < 64 * 1024) check(player.read(5_000) > 0)
                                clock.addAndGet(TvRipperPace.SETTLE_MS)
                                proxy.buffer(30.0, false)
                                val settleDeadline = System.nanoTime() + 2_000_000_000L
                                while (!pace.holds(10.0) && System.nanoTime() < settleDeadline) Thread.sleep(10)
                                val reader = pool.submit {
                                    while (player.total < bytes.size) check(player.read(12_000) > 0)
                                }
                                reader.get(20, TimeUnit.SECONDS)
                                assertTrue("expected pace to hold >= 10 s", pace.holds(10.0))
                                val tail = a.requests.firstOrNull { it.first >= stallAt }
                                assertNotNull("expected node a to serve the slow tail; a=${a.requests.map { it.first..it.second }}", tail)
                                val tailMs = (System.nanoTime() - tail!!.third) / 1_000_000
                                assertTrue("expected slow tail to take >= 5 s, took $tailMs ms", tailMs >= 5_000)
                                assertTrue(
                                    "node c should not be asked for bytes delivered within HEAD_SILENT_MS",
                                    c.requests.none { it.first >= stallAt },
                                )
                                assertTrue(
                                    "node d should not be asked for bytes delivered within HEAD_SILENT_MS",
                                    d.requests.none { it.first >= stallAt },
                                )
                            }
                        } finally {
                            stop.set(true)
                            signals.get(5, TimeUnit.SECONDS)
                        }
                    }
                }
            }
        }
    }

    @Test
    fun aPacedHeadPieceWithNoUntriedNodesDoesNotRescueEarly() {
        // Only 2 nodes total, so no untried node exists after [a, b].
        // HEAD_SILENT_MS rescue must stay off and let watch()'s 5.5 s
        // first-byte timeout govern instead of churning into round 1 early.
        warmTheJvm()
        val stallAt = 512L * 1024
        val bytes = source((stallAt + 512 * 1024).toInt())
        fun silent() = KeepAliveCdn(
            bytes,
            connectionBps = 1 shl 20,
            headStallAt = stallAt,
            headStallMs = 20_000,
            headStallEvery = true,
        )
        silent().use { a ->
            silent().use { b ->
                replace(newProxy(4, warmUp = false))
                val url = runBlocking { proxy.registerCandidates(listOf(a, b).map { it.endpoint("/v") }) }
                val stop = AtomicBoolean()
                val signals = pool.submit {
                    while (!stop.get()) {
                        proxy.buffer(30.0, false)
                        Thread.sleep(50)
                    }
                }
                try {
                    Reading(url, bytes).use { player ->
                        val reader = pool.submit {
                            try {
                                while (!stop.get()) {
                                    if (player.read(12_000) <= 0) break
                                }
                            } catch (_: Exception) {
                            }
                        }
                        val deadline = System.nanoTime() + 12_000_000_000L
                        fun round0(node: KeepAliveCdn) = node.requests.filter { it.first >= stallAt }.minByOrNull { it.third }
                        while ((round0(a) == null || round0(b) == null) && System.nanoTime() < deadline) Thread.sleep(20)
                        val r0a = round0(a)
                        val r0b = round0(b)
                        assertNotNull(r0a)
                        assertNotNull(r0b)
                        val headEnd = r0a!!.second
                        val latestR0 = max(r0a.third, r0b!!.third)
                        fun retries() = (a.requests + b.requests)
                            .filter { it.first >= stallAt && it.second == headEnd && it.third > latestR0 }
                            .sortedBy { it.third }
                        while (retries().isEmpty() && System.nanoTime() < deadline) Thread.sleep(20)
                        val firstRetry = retries().firstOrNull()
                        assertNotNull("expected round 1 retry after watch() timeout", firstRetry)
                        val afterMs = (firstRetry!!.third - latestR0) / 1_000_000
                        assertTrue("expected retry after watch() timeout (>= 5500 ms), got $afterMs ms", afterMs >= 5_500)
                        stop.set(true)
                        reader.cancel(true)
                    }
                } finally {
                    stop.set(true)
                    signals.get(5, TimeUnit.SECONDS)
                }
            }
        }
    }

    @Test
    fun abortStaleLoadCancelsPreSeekGetImmediatelyAndRespectsBeforeNanosAndVideoOnly() {
        warmTheJvm()
        val bytes = source(2 shl 20)
        KeepAliveCdn(bytes, stallAt = 128 * 1024L, stallMs = 10_000, stallEvery = true).use { cdn ->
            replace(newProxy(4, warmUp = false))

            fun openAndReadHeadBytes(url: String): Pair<Socket, BufferedInputStream> {
                val uri = URI(url)
                val socket = Socket(uri.host, uri.port)
                socket.soTimeout = 5_000
                socket.getOutputStream().write(
                    "GET ${uri.rawPath} HTTP/1.1\r\nHost: ${uri.host}\r\nRange: bytes=0-\r\n\r\n".toByteArray(),
                )
                val input = BufferedInputStream(socket.getInputStream())
                readHead(input)
                val buf = ByteArray(128 * 1024)
                var read = 0
                while (read < buf.size) {
                    val n = input.read(buf, read, buf.size - read)
                    check(n > 0)
                    read += n
                }
                return socket to input
            }

            fun assertClosedWithin200ms(input: BufferedInputStream, socket: Socket) {
                socket.soTimeout = 200
                val began = System.nanoTime()
                val closed = try {
                    val buf = ByteArray(1024)
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                    }
                    true
                } catch (_: SocketTimeoutException) {
                    false
                } catch (_: IOException) {
                    true
                }
                val tookMs = (System.nanoTime() - began) / 1_000_000
                assertTrue("expected stalled GET to close within 200 ms", closed)
                assertTrue("stalled GET took $tookMs ms to close", tookMs < 200)
            }

            fun assertStillOpen(input: BufferedInputStream, socket: Socket) {
                socket.soTimeout = 250
                val timedOut = try {
                    val n = input.read(ByteArray(1024))
                    fail("expected stalled GET to remain open, but read returned $n")
                    false
                } catch (_: SocketTimeoutException) {
                    true
                } catch (e: IOException) {
                    fail("expected stalled GET to remain open, but threw $e")
                    false
                }
                assertTrue(timedOut)
            }

            // 1. Pre-seek GET is cancelled in < 200 ms; post-beforeNanos GET stays open.
            val staleUrl = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v1"))) }
            val freshUrl = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v2"))) }
            val (staleSocket, staleInput) = openAndReadHeadBytes(staleUrl)
            Thread.sleep(10)
            val beforeNanos = System.nanoTime()
            Thread.sleep(10)
            val (freshSocket, freshInput) = openAndReadHeadBytes(freshUrl)
            try {
                proxy.abortStaleLoad(beforeNanos, videoOnly = false)
                assertClosedWithin200ms(staleInput, staleSocket)
                assertStillOpen(freshInput, freshSocket)
            } finally {
                staleSocket.close()
                freshSocket.close()
            }

            // 2. videoOnly = true cancels pre-seek video GET while leaving audio GET intact.
            val videoUrl = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v3")), isAudio = false) }
            val audioUrl = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/a3")), isAudio = true) }
            val (videoSocket, videoInput) = openAndReadHeadBytes(videoUrl)
            val (audioSocket, audioInput) = openAndReadHeadBytes(audioUrl)
            Thread.sleep(10)
            val videoOnlyCutoff = System.nanoTime()
            try {
                proxy.abortStaleLoad(videoOnlyCutoff, videoOnly = true)
                assertClosedWithin200ms(videoInput, videoSocket)
                assertStillOpen(audioInput, audioSocket)
            } finally {
                videoSocket.close()
                audioSocket.close()
            }
        }
    }

    @Test
    fun dnsGivesUpSlowLookupCachesFailureAndClearsOnNetworkChange() {
        val clock = AtomicLong(1_000L)
        val releaseSlow = CountDownLatch(1)
        val calls = AtomicInteger()
        val failNxdomain = AtomicBoolean(false)
        val loopback = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))
        val dns = TvRipperDns(
            resolver = { host ->
                calls.incrementAndGet()
                when {
                    host.equals("slow.invalid", ignoreCase = true) -> {
                        releaseSlow.await(5, TimeUnit.SECONDS)
                        listOf(loopback)
                    }
                    host.equals("nx.invalid", ignoreCase = true) && failNxdomain.get() -> {
                        throw UnknownHostException("nxdomain")
                    }
                    else -> listOf(loopback)
                }
            },
            timeoutMs = 150,
            failCacheMs = 60_000,
            now = clock::get,
        )

        // Two concurrent lookups coalesce into one call and both time out promptly.
        val started = System.nanoTime()
        val f1 = pool.submit<Throwable?> {
            try {
                dns.lookup("SLOW.invalid")
                null
            } catch (error: Throwable) {
                error
            }
        }
        val f2 = pool.submit<Throwable?> {
            try {
                dns.lookup("slow.invalid")
                null
            } catch (error: Throwable) {
                error
            }
        }
        val e1 = f1.get(2, TimeUnit.SECONDS)
        val e2 = f2.get(2, TimeUnit.SECONDS)
        val tookMs = (System.nanoTime() - started) / 1_000_000
        assertTrue("expected timeout under 1000 ms, took $tookMs ms", tookMs < 1_000)
        assertTrue(e1 is TvRipperDns.LookupTimeoutException)
        assertTrue(e2 is TvRipperDns.LookupTimeoutException)
        assertTrue(
            "expected at least one fresh timeout",
            !(e1 as TvRipperDns.LookupTimeoutException).cached || !(e2 as TvRipperDns.LookupTimeoutException).cached,
        )
        assertEquals(1, calls.get())

        // Repeat lookup inside 60 s fails immediately from the negative cache.
        val cachedError = try {
            dns.lookup("slow.invalid")
            null
        } catch (error: Throwable) {
            error
        }
        assertTrue(cachedError is TvRipperDns.LookupTimeoutException && cachedError.cached)
        assertEquals(1, calls.get())

        // Release the old background lookup after clear(): it must not repopulate the cache.
        dns.clear()
        releaseSlow.countDown()
        Thread.sleep(50)
        assertEquals(listOf(loopback), dns.lookup("slow.invalid"))
        assertEquals(2, calls.get())

        // Non-timeout UnknownHostException is cached for 60 s and expires after TTL.
        failNxdomain.set(true)
        val nx1 = try {
            dns.lookup("nx.invalid")
            null
        } catch (error: Throwable) {
            error
        }
        assertTrue(nx1 is UnknownHostException && nx1 !is TvRipperDns.LookupTimeoutException)
        assertEquals(3, calls.get())
        val nx2 = try {
            dns.lookup("nx.invalid")
            null
        } catch (error: Throwable) {
            error
        }
        assertTrue(nx2 is UnknownHostException && nx2 !is TvRipperDns.LookupTimeoutException)
        assertEquals(3, calls.get())

        clock.addAndGet(60_000)
        failNxdomain.set(false)
        assertEquals(listOf(loopback), dns.lookup("nx.invalid"))
        assertEquals(4, calls.get())
    }

    @Test
    fun aTimedOutDnsLookupRestsTheNodeWithoutAddingABanStrike() {
        val loopback = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))
        val release = CountDownLatch(1)
        val dns = TvRipperDns(
            resolver = { host ->
                if (host == "slow.invalid") {
                    release.await(5, TimeUnit.SECONDS)
                    throw UnknownHostException("timed out")
                }
                listOf(loopback)
            },
            timeoutMs = 150,
            failCacheMs = 60_000,
        )
        try {
            val bytes = source(256 * 1024)
            KeepAliveCdn(bytes, connectionBps = 2 shl 20).use { good ->
                replace(
                    TvRipperProxy(4, userAgent = "test", warmUp = false, dns = dns)
                        .also { runBlocking { it.start() } },
                )
                val slowUrl = TvRipperUrl.parse("http://slow.invalid:${good.endpoint("/v").port}/v")!!
                val goodUrl = TvRipperUrl.parse("http://good.invalid:${good.endpoint("/v").port}/v")!!
                val url = runBlocking { proxy.registerCandidates(listOf(slowUrl, goodUrl)) }
                val reply = fetch(url)
                assertEquals(200, reply.status)
                assertArrayEquals(bytes, reply.body)
                assertTrue("timed-out DNS lookup banned the node", proxy.bans.allowsNode(slowUrl))

                // A second attempt hits the cached DNS timeout immediately and still does not ban.
                val secondUrl = runBlocking { proxy.registerCandidates(listOf(slowUrl, goodUrl)) }
                assertEquals(200, fetch(secondUrl).status)
                assertTrue("cached DNS timeout banned the node", proxy.bans.allowsNode(slowUrl))
            }
        } finally {
            release.countDown()
        }
    }

    @Test
    fun crossOpenWarmUpRanksNodesBySharedNodeTimings() {
        val timings = TvRipperNodeTimings()
        val cdns = List(4) { KeepAliveCdn(source(256 * 1024), connectionBps = 2 shl 20) }
        try {
            val urls = cdns.map { it.endpoint("/v") }
            // Node 0 is recorded as slow (> 1500 ms); node 3 is fast (100 ms);
            // nodes 1 and 2 are unmeasured. On open, WARM_NODES=3 should warm
            // node 3, node 1, and node 2, skipping slow node 0.
            timings.record(urls[0].authority, 3_000)
            timings.record(urls[3].authority, 100)
            replace(
                TvRipperProxy(4, userAgent = "test", warmUp = true, nodeTimings = timings)
                    .also { runBlocking { it.start() } },
            )
            runBlocking { proxy.registerCandidates(urls) }
            val deadline = System.nanoTime() + 2_000_000_000L
            while (
                (cdns[1].requests.isEmpty() || cdns[2].requests.isEmpty() || cdns[3].requests.isEmpty()) &&
                System.nanoTime() < deadline
            ) {
                Thread.sleep(20)
            }
            assertTrue("fast node 3 not warmed", cdns[3].requests.isNotEmpty())
            assertTrue("unmeasured node 1 not warmed", cdns[1].requests.isNotEmpty())
            assertTrue("unmeasured node 2 not warmed", cdns[2].requests.isNotEmpty())
            assertEquals("slow node 0 should not be warmed ahead of fast/unmeasured nodes", 0, cdns[0].requests.size)
        } finally {
            cdns.forEach { it.close() }
        }
    }

    @Test
    fun feedFinishKeepsOnlyLongestReplicaAndReleasesLosers() {
        // Case 1: 3 replicas with different lengths -> keep only the longest.
        val feed = TvRipperProxy.Feed(0, 2047)
        val rShort = TvRipperProxy.Receiving().apply {
            prepare(2048, null)
            add(100, 100, 1)
        }
        val rBest = TvRipperProxy.Receiving().apply {
            prepare(2048, null)
            add(1024, 1024, 2)
        }
        val rMid = TvRipperProxy.Receiving().apply {
            prepare(2048, null)
            add(512, 512, 3)
        }
        feed.add(rShort)
        feed.add(rBest)
        feed.add(rMid)
        feed.finish()
        assertEquals(1, feed.replicaCount)
        assertEquals(1024, feed.from(0)?.count)
        assertNotNull(rBest.data)
        assertNull(rShort.data)
        assertNull(rShort.visible)
        assertNull(rShort.onData)
        assertNull(rMid.data)
        assertNull(rMid.visible)
        assertNull(rMid.onData)
        // Late read finishing on a released losing replica must not throw or restore visible.
        rShort.add(200, 100, 4)
        assertNull(rShort.visible)
        assertNull(rShort.data)

        // Case 2: tied lengths -> keep the first replica (matching Feed.from()).
        val tied = TvRipperProxy.Feed(0, 1023)
        val first = TvRipperProxy.Receiving().apply {
            prepare(1024, null)
            add(512, 512, 1)
        }
        val second = TvRipperProxy.Receiving().apply {
            prepare(1024, null)
            add(512, 512, 2)
        }
        tied.add(first)
        tied.add(second)
        tied.finish()
        assertEquals(1, tied.replicaCount)
        assertNotNull(first.data)
        assertNull(second.data)

        // Case 3: all failed with 0 bytes -> keep none and release all buffers.
        val empty = TvRipperProxy.Feed(0, 1023)
        val e1 = TvRipperProxy.Receiving().apply { prepare(1024, null) }
        val e2 = TvRipperProxy.Receiving().apply { prepare(1024, null) }
        empty.add(e1)
        empty.add(e2)
        empty.finish()
        assertEquals(0, empty.replicaCount)
        assertNull(empty.from(0))
        assertNull(e1.data)
        assertNull(e1.visible)
        assertNull(e2.data)
        assertNull(e2.visible)
    }

    companion object {
        fun readHead(input: InputStream): List<String> {
            val lines = ArrayList<String>()
            val line = StringBuilder()
            while (true) {
                val c = input.read()
                if (c < 0) throw IOException("closed before the head ended")
                if (c == '\n'.code) {
                    val text = line.toString().trimEnd('\r')
                    line.setLength(0)
                    if (text.isEmpty()) return lines
                    lines.add(text)
                } else {
                    line.append(c.toChar())
                }
            }
        }
    }
}

/**
 * A local CDN for loopback tests: answers by path,
 * good, refused, slow, hanging, reset, short, long, interrupted or paced.
 */
class FakeCdn(@Volatile var source: ByteArray) {
    private val server = ServerSocket(0, 100, InetAddress.getByName("127.0.0.1"))
    private val threads = Executors.newCachedThreadPool { Thread(it).apply { isDaemon = true } }
    private val sockets = CopyOnWriteArrayList<Socket>()
    val port: Int get() = server.localPort
    val paths = CopyOnWriteArrayList<String>()
    val requests = CopyOnWriteArrayList<Triple<String, Long, Long>>()
    private val interruptedEnds = ConcurrentHashMap.newKeySet<Long>()
    private val active = AtomicInteger()
    val peak = AtomicInteger()

    @Volatile private var closed = false

    init {
        threads.execute {
            while (!closed) {
                val socket = try {
                    server.accept()
                } catch (_: IOException) {
                    break
                }
                sockets.add(socket)
                threads.execute { handle(socket) }
            }
        }
    }

    fun close() {
        closed = true
        server.close()
        for (socket in sockets) {
            try {
                socket.close()
            } catch (_: IOException) {
            }
        }
        threads.shutdownNow()
    }

    private fun pause(ms: Long) {
        Thread.sleep(ms)
        if (closed) throw IOException("closed")
    }

    private fun handle(socket: Socket) {
        try {
            val input = BufferedInputStream(socket.getInputStream())
            val lines = TvRipperProxyTest.readHead(input)
            val target = lines.first().split(' ')[1]
            val path = target.substringBefore('?')
            val range = lines.drop(1).firstOrNull { it.lowercase().startsWith("range:") }?.substringAfter(':')?.trim()
            paths.add(path)
            peak.updateAndGet { max(it, active.incrementAndGet()) }
            try {
                serve(socket, path, range)
            } finally {
                active.decrementAndGet()
            }
        } catch (_: Exception) {
        } finally {
            if (!socket.isClosed && !closed) {
                try {
                    socket.close()
                } catch (_: IOException) {
                }
            }
        }
    }

    private fun serve(socket: Socket, path: String, range: String?) {
        val source = source
        val out = socket.getOutputStream()
        fun head(status: Int, length: Int, contentRange: String? = null) {
            val text = buildString {
                append("HTTP/1.1 $status X\r\nContent-Length: $length\r\nConnection: close\r\n")
                if (contentRange != null) append("Content-Range: $contentRange\r\n")
                append("\r\n")
            }
            out.write(text.toByteArray())
            out.flush()
        }
        val (start, end) = try {
            TvRipperProxy.parseRange(range, source.size.toLong())
        } catch (_: TvRipperProxy.RangeException) {
            head(416, 0)
            return
        }
        requests.add(Triple(path, start, end))
        if (path.startsWith("/forbidden") || path == "/expire" && start >= 65536) {
            head(403, 0)
            return
        }
        if (path == "/hang") {
            while (!closed) pause(100)
            return
        }
        if (path == "/reset") {
            // A network error: the connection drops before any answer.
            socket.setSoLinger(true, 0)
            socket.close()
            return
        }
        if (path == "/ignored") {
            head(200, 0)
            return
        }
        val reportedTotal = if (path == "/changed" && start > 0) source.size + 100 else source.size
        val reportedStart = if (path == "/wrong") start + 1 else start
        val contentRange = "bytes $reportedStart-$end/$reportedTotal"
        var body = source.copyOfRange(start.toInt(), end.toInt() + 1)
        if (path == "/resume-primary" && start >= 65536 && body.size > 65536) {
            head(206, body.size, contentRange)
            out.write(body, 0, 65536)
            out.flush()
            pause(3000)
            out.write(body, 65536, body.size - 65536)
            return
        }
        if (path.startsWith("/pace")) {
            // The link is the limit: every connection receives at the same
            // steady 160 KiB/s, so pieces take longer than the hedge delay.
            head(206, body.size, contentRange)
            var at = 0
            while (at < body.size) {
                val n = minOf(16384, body.size - at)
                out.write(body, at, n)
                out.flush()
                at += n
                if (at < body.size) pause(100)
            }
            return
        }
        if (path == "/trickle" && start >= 65536) {
            // Half of every piece now, the rest after a pause, like a piece
            // sharing a slow link with the others in flight.
            val half = body.size / 2
            head(206, body.size, contentRange)
            out.write(body, 0, half)
            out.flush()
            pause(3000)
            out.write(body, half, body.size - half)
            return
        }
        if (path == "/resume" && start >= 65536 && body.size > 65536 && interruptedEnds.add(end)) {
            // Verified headers, then an interrupted body. The next request
            // must start at the last received byte, even on another CDN.
            head(206, 65536, contentRange)
            out.write(body, 0, 65536)
            out.flush()
            return
        }
        if (path == "/short") body = body.copyOf(body.size / 2)
        if (path == "/large") body = body.copyOf(body.size + 1)
        when {
            path == "/primary" && start >= 65536 -> pause(10_000)
            (path == "/rescue" || path == "/resume-backup") && start < 65536 -> pause(500)
            path == "/jam" && end > start -> pause(10_000)
            path == "/seek" && start > 0 && start < 900_000 -> pause(200)
            path == "/slow" -> pause(3000)
            // Different delays force out-of-order completion and real overlap.
            else -> pause(start % 7 + 10)
        }
        head(206, body.size, contentRange)
        out.write(body)
        out.flush()
    }
}

/**
 * A CDN that keeps its connections open, as Bilibili's do: [headMs] before
 * each answer, at most [connectionBps] on each connection, and the request
 * that covers [stallAt] held [stallMs] before its body (with [stallEvery],
 * every request from [stallAt] on), and each request from [cutFrom] on
 * closed halfway through its body. [requests] holds
 * each range's start, end and the time it was asked (ns).
 */
class KeepAliveCdn(
    val source: ByteArray,
    private val headMs: Long = 0,
    private val connectionBps: Int = 0,
    private val stallAt: Long = -1,
    private val stallMs: Long = 0,
    private val stallEvery: Boolean = false,
    private val connectMs: Long = 0,
    private val cutFrom: Long = -1,
    private val trickleFrom: Long = -1,
    private val trickleBps: Int = 0,
    private val headStallAt: Long = -1,
    private val headStallMs: Long = 0,
    private val headStallEvery: Boolean = false,
) : AutoCloseable {
    private val server = ServerSocket(0, 100, InetAddress.getByName("127.0.0.1"))
    private val threads = Executors.newCachedThreadPool { Thread(it).apply { isDaemon = true } }
    private val sockets = CopyOnWriteArrayList<Socket>()
    val accepts = AtomicInteger()
    val requests = CopyOnWriteArrayList<Triple<Long, Long, Long>>()
    private val stalled = AtomicBoolean()

    @Volatile var releasedAt = Long.MAX_VALUE

    @Volatile private var closed = false

    init {
        threads.execute {
            while (!closed) {
                val socket = try {
                    server.accept()
                } catch (_: IOException) {
                    break
                }
                accepts.incrementAndGet()
                sockets.add(socket)
                threads.execute { handle(socket) }
            }
        }
    }

    fun endpoint(path: String) = TvRipperUrl.parse("http://127.0.0.1:${server.localPort}$path")!!

    override fun close() {
        closed = true
        server.close()
        for (socket in sockets) {
            try {
                socket.close()
            } catch (_: IOException) {
            }
        }
        threads.shutdownNow()
    }

    private fun handle(socket: Socket) {
        try {
            val input = BufferedInputStream(socket.getInputStream())
            val out = socket.getOutputStream()
            // A new connection's handshakes, on its first answer.
            var fresh = true
            while (!closed) {
                val lines = try {
                    TvRipperProxyTest.readHead(input)
                } catch (_: IOException) {
                    return
                }
                if (fresh && connectMs > 0) Thread.sleep(connectMs)
                fresh = false
                val range = lines.drop(1).first { it.lowercase().startsWith("range:") }.substringAfter(':').trim()
                val (start, end) = TvRipperProxy.parseRange(range, source.size.toLong())
                requests.add(Triple(start, end, System.nanoTime()))
                val headStall = if (headStallEvery) {
                    headStallAt in 0..start
                } else {
                    headStallAt in start..end && stalled.compareAndSet(false, true)
                }
                if (headStall) Thread.sleep(headStallMs)
                if (headMs > 0) Thread.sleep(headMs)
                out.write(
                    (
                        "HTTP/1.1 206 X\r\nContent-Length: ${end - start + 1}\r\n" +
                            "Content-Range: bytes $start-$end/${source.size}\r\n\r\n"
                        ).toByteArray(),
                )
                out.flush()
                val stall = if (stallEvery) {
                    stallAt in 0..start
                } else {
                    stallAt in start..end && stalled.compareAndSet(false, true)
                }
                if (stall) {
                    Thread.sleep(stallMs)
                    releasedAt = System.nanoTime()
                }
                var at = start.toInt()
                val cut = cutFrom in 0..start
                val stop = if (cut) (start + (end - start + 1) / 2).toInt() else end.toInt() + 1
                val streamStart = System.nanoTime()
                var sent = 0L
                val rate = if (trickleFrom in 0..start && trickleBps > 0) trickleBps else connectionBps
                val chunk = if (trickleFrom in 0..start && trickleBps > 0) 1024 else 16384
                while (at < stop) {
                    val n = minOf(chunk, stop - at)
                    out.write(source, at, n)
                    out.flush()
                    at += n
                    sent += n
                    if (rate > 0) {
                        val sleepMs = (streamStart + sent * 1_000_000_000L / rate - System.nanoTime()) / 1_000_000L
                        if (sleepMs > 0L) Thread.sleep(sleepMs)
                    }
                }
                if (cut) return
            }
        } catch (_: Exception) {
        } finally {
            try {
                socket.close()
            } catch (_: IOException) {
            }
        }
    }
}
