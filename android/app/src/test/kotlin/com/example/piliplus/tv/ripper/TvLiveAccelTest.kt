package com.example.piliplus.tv.ripper

import okhttp3.OkHttpClient
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.InetAddress
import java.net.ServerSocket
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ThreadFactory
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

/**
 * Live acceleration (docs/tv/PLAN.md, M19.2), BTR's live module on the JVM:
 * `./gradlew :app:testDebugUnitTest` in `android/`.
 */
class TvLiveAccelTest {
    private val dir = "https://cn-hk-eq-01-01.bilivideo.com/live-bvc/123/live_456_bluray"
    private val playlistUrl = "$dir/index.m3u8?expires=1&sign=abc"

    private fun playlist(from: Long, to: Long, map: String = "h100.m4s") = buildString {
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

    // ---- The rules ----

    @Test
    fun segmentsAndPlaylistsOnBilibiliNodes() {
        assertTrue(TvLiveRules.isSegment("$dir/1000.m4s"))
        assertTrue(TvLiveRules.isSegment("$dir/h100.m4s?x=1"))
        assertFalse(TvLiveRules.isSegment("http://cn-hk-eq-01-01.bilivideo.com/live-bvc/1/2.m4s"))
        assertFalse(TvLiveRules.isSegment("https://example.com/live-bvc/1/2.m4s"))
        assertFalse(TvLiveRules.isSegment("https://upos-sz-mirrorali.bilivideo.com/upgcxcode/1/2.m4s"))
        assertFalse(TvLiveRules.isSegment("$dir/1000.ts"))
        assertTrue(TvLiveRules.isPlaylist(playlistUrl))
        assertFalse(TvLiveRules.isPlaylist("$dir/1000.m4s"))
    }

    @Test
    fun p2pNodesAndRelays() {
        assertTrue(TvLiveRules.isP2p("https://xy1x2x3x4xy.mcdn.bilivideo.cn:4483/live-bvc/1/2.m4s"))
        assertTrue(TvLiveRules.isP2p("https://a.szbdyd.com/live-bvc/1/2.m4s"))
        assertTrue(TvLiveRules.isP2p("https://cn-302-node.bilivideo.com/live-bvc/1/2.m4s"))
        assertFalse(TvLiveRules.isP2p("$dir/1.m4s"))
        assertEquals(
            "https://cn-hk-eq-01-01.bilivideo.com/live-bvc/1/2.m4s?a=b",
            TvLiveRules.unwrap("https://x1.smtcdns.net/cn-hk-eq-01-01.bilivideo.com/live-bvc/1/2.m4s?a=b"),
        )
        assertEquals("$dir/1.m4s", TvLiveRules.unwrap("$dir/1.m4s"))
    }

    @Test
    fun aHostSwapKeepsThePathAndQuery() {
        assertEquals(
            "https://d1--cn-gotcha208.bilivideo.com/live-bvc/123/live_456_bluray/9.m4s?a=1&b=%2F",
            TvLiveRules.swapHost("https://other.bilivideo.com:8443/live-bvc/123/live_456_bluray/9.m4s?a=1&b=%2F", "d1--cn-gotcha208.bilivideo.com"),
        )
        assertEquals("cn-hk-eq-01-01.bilivideo.com/live-bvc/123/live_456_bluray/", TvLiveRules.directoryOf(playlistUrl))
    }

    @Test
    fun anFmp4PlaylistParses() {
        val parsed = TvLiveRules.parsePlaylist(playlist(1000, 1006), playlistUrl)!!
        assertEquals("$dir/h100.m4s", parsed.mapUrl)
        assertEquals(7, parsed.segments.size)
        assertEquals("$dir/1000.m4s", parsed.segments.first().url)
        assertEquals(1006L, parsed.lastNum)
        assertEquals("$dir/1007.m4s", TvLiveRules.nextSegment(parsed.segments.last()))
        // A multivariant playlist, TS, or no map: not taken.
        assertNull(TvLiveRules.parsePlaylist("#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nindex.m3u8\n", playlistUrl))
        assertNull(TvLiveRules.parsePlaylist("#EXTM3U\n#EXTINF:1,\n1000.ts\n", playlistUrl))
        assertNull(TvLiveRules.parsePlaylist("#EXTM3U\n#EXT-X-MAP:URI=\"h.m4s\"\n#EXTINF:1,\n1000.ts\n", playlistUrl))
    }

    @Test
    fun aFinishedRecordingIsNoLiveWindow() {
        // BTR 2026.12.1.1: a playlist that ends, or calls itself VOD.
        assertFalse(TvLiveRules.isVodPlaylist(playlist(1000, 1006)))
        assertTrue(TvLiveRules.isVodPlaylist(playlist(1000, 1006) + "#EXT-X-ENDLIST\n"))
        assertTrue(TvLiveRules.isVodPlaylist("#EXTM3U\n#EXT-X-PLAYLIST-TYPE:vod\n" + playlist(1000, 1001)))
        assertFalse(TvLiveRules.isVodPlaylist("#EXTM3U\n#EXT-X-PLAYLIST-TYPE:EVENT\n" + playlist(1000, 1001)))
        assertFalse(TvLiveRules.isVodPlaylist("#EXTM3U\n# not #EXT-X-ENDLIST\n"))
    }

    @Test
    fun aSignedSegmentHasNoGuessedNext() {
        // BTR 2026.12.1.1: each number can have its own signature.
        val parsed = TvLiveRules.parsePlaylist(
            "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1006.m4s?sign=a\n",
            playlistUrl,
        )!!
        assertEquals(1006L, parsed.lastNum)
        assertEquals("$dir/1006.m4s?sign=a", parsed.segments.last().url)
        assertNull(TvLiveRules.nextSegment(parsed.segments.last()))
    }

    // ---- The nodes ----

    @Test
    fun nodesRankByAnswerThenFirstByteThenSpeed() {
        var t = 0L
        val pool = TvLiveHostPool { t }
        pool.add("origin", true)
        pool.add("a", false)
        pool.add("b", false)
        assertEquals(listOf("origin", "a"), pool.pick(2))
        pool.success("b", 50.0, 1e6)
        pool.success("a", 200.0, 1e6)
        pool.success("origin", 100.0, 1e6)
        assertEquals(listOf("b", "origin", "a"), pool.pick(3))
        // The first-byte time is averaged: 0.6 × old + 0.4 × new.
        pool.success("b", 300.0, 1e6)
        assertEquals(150.0, pool.host("b")!!.fbMs, 1e-9)
        assertEquals(listOf("origin", "b", "a"), pool.pick(3))
    }

    @Test
    fun aFailureBlocksANodeFor3Then6Then12Seconds() {
        var t = 0L
        val pool = TvLiveHostPool { t }
        pool.add("a", true)
        pool.add("b", true)
        for (blocked in listOf(3000L, 6000L, 12_000L, 12_000L)) {
            pool.failure("a", 100)
            assertEquals(t + blocked, pool.host("a")!!.blockedUntil)
            assertEquals(listOf("b"), pool.pick(2))
            t += blocked
            assertEquals(listOf("a", "b"), pool.pick(2))
        }
        pool.success("a", 10.0, 1.0)
        assertEquals(0, pool.host("a")!!.failures)
    }

    @Test
    fun twoEmptyRepliesBanANodeUntilItAnswers() {
        var t = 0L
        val pool = TvLiveHostPool { t }
        pool.add("a", true)
        pool.add("b", true)
        pool.failure("a", 0)
        t += 3000
        assertFalse(pool.host("a")!!.banned)
        pool.failure("a", 0)
        assertTrue(pool.host("a")!!.banned)
        t += 60_000
        assertEquals(listOf("b"), pool.pick(2))
        // With every node blocked or banned, the unbanned ones still serve.
        pool.failure("b", 100)
        assertEquals(listOf("b"), pool.pick(2))
        pool.success("a", 10.0, 1.0)
        assertFalse(pool.host("a")!!.banned)
    }

    // ---- The accelerator ----

    /** Per node: what a request gets, after how long. */
    private class FakeNodes : TvLiveFetcher {
        val requests: MutableList<String> = Collections.synchronizedList(mutableListOf())
        val delays = ConcurrentHashMap<String, Long>()
        val status = ConcurrentHashMap<String, Int>()

        /** The names of segments no node has any more. */
        val gone: MutableSet<String> = ConcurrentHashMap.newKeySet()

        /** The app has no memory left for a segment. */
        @Volatile
        var noMemory = false
        val inFlight = AtomicInteger()
        val maxInFlight = AtomicInteger()

        override fun fetch(url: String, range: String?, call: TvLiveCall): ByteArray {
            val host = TvLiveRules.hostOf(url)!!
            val now = inFlight.incrementAndGet()
            if (range == null) requests += url
            maxInFlight.accumulateAndGet(now) { a, b -> maxOf(a, b) }
            try {
                val end = System.currentTimeMillis() + (delays[host] ?: 20L)
                while (System.currentTimeMillis() < end) {
                    if (call.cancelled) throw TvLiveFetchException("cancelled")
                    Thread.sleep(5)
                }
                status[host]?.let { throw TvLiveFetchException("HTTP $it", it) }
                if (url.substringAfterLast('/') in gone) throw TvLiveFetchException("HTTP 404", 404)
                if (noMemory && range == null) throw OutOfMemoryError("test")
                call.firstByteAt = System.nanoTime() / 1_000_000
                if (range != null) return ByteArray(2048)
                return "$host ${url.substringAfterLast('/')}".toByteArray()
            } finally {
                inFlight.decrementAndGet()
            }
        }

        fun requestsFor(name: String) = synchronized(requests) { requests.filter { it.substringAfterLast('/').startsWith(name) } }
    }

    private val accels = mutableListOf<TvLiveAccel>()

    /** The accelerator's clock, in ms, for the tests of a pause. */
    private val clock = AtomicLong(1_000_000)
    private val logs: MutableList<String> = Collections.synchronizedList(mutableListOf())

    private fun accel(nodes: FakeNodes, extra: List<String> = listOf("d1--cn-gotcha208.bilivideo.com")) =
        TvLiveAccel(nodes, extra, log = { logs += it }).also { accels += it }

    private fun accelOnClock(nodes: FakeNodes) =
        TvLiveAccel(nodes, listOf("d1--cn-gotcha208.bilivideo.com"), clock::get, { logs += it }).also { accels += it }

    @After
    fun closeAll() {
        accels.forEach { it.close() }
        assertEquals(0, TvRipperThreads.uncaught.getAndSet(0))
    }

    private fun waitFor(ms: Long = 3000, check: () -> Boolean) {
        val end = System.currentTimeMillis() + ms
        while (!check()) {
            assertTrue("timed out", System.currentTimeMillis() < end)
            Thread.sleep(10)
        }
    }

    @Test
    fun theFirstPlaylistFetchesItsLastSegmentsAndTheMapAhead() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, playlist(1000, 1006))
        waitFor { nodes.requestsFor("100").size + nodes.requestsFor("h100").size >= 5 }
        Thread.sleep(100)
        val fetched = synchronized(nodes.requests) { nodes.requests.map { it.substringAfterLast('/') }.toSet() }
        assertEquals(setOf("h100.m4s", "1003.m4s", "1004.m4s", "1005.m4s", "1006.m4s"), fetched)
        assertTrue(accel.handles("$dir/1006.m4s"))
        val before = nodes.requests.size
        // Served from the cache.
        assertTrue(String(accel.fetch("$dir/1006.m4s")!!).endsWith(".bilivideo.com 1006.m4s"))
        assertEquals(before, nodes.requests.size)
        assertEquals(1, accel.stats()["hit"])
        // The init segment stays for the next open of the same stream.
        assertNotNull(accel.fetch("$dir/h100.m4s"))
        assertNotNull(accel.fetch("$dir/h100.m4s"))
        assertEquals(1, nodes.requestsFor("h100").size)
    }

    @Test
    fun laterPlaylistsFetchOnlyNewSegmentsThenTheNextOneAhead() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, playlist(1000, 1006))
        accel.onPlaylist(playlistUrl, playlist(1001, 1007))
        waitFor { nodes.requestsFor("1007").isNotEmpty() }
        Thread.sleep(100)
        assertTrue(nodes.requestsFor("1000").isEmpty())
        assertEquals(1, nodes.requestsFor("1006").size)
        // Nothing new announced: the next segment is fetched before it is.
        accel.onPlaylist(playlistUrl, playlist(1001, 1007))
        waitFor { nodes.requestsFor("1008").isNotEmpty() }
    }

    @Test
    fun aFinishedRecordingIsLeftAlone() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, playlist(1000, 1006) + "#EXT-X-ENDLIST\n")
        Thread.sleep(100)
        assertTrue(nodes.requests.isEmpty())
        assertFalse(accel.handles("$dir/1006.m4s"))
        assertEquals(1, accel.stats()["vod"])
    }

    @Test
    fun signedSegmentsAreNotFetchedBeforeTheyAreAnnounced() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        val signed = "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s?sign=a\n#EXTINF:1,\n1001.m4s?sign=b\n"
        accel.onPlaylist(playlistUrl, signed)
        waitFor { nodes.requestsFor("1001").isNotEmpty() }
        // Nothing new announced, and no guess at 1002's signature.
        accel.onPlaylist(playlistUrl, signed)
        Thread.sleep(200)
        assertTrue(nodes.requestsFor("1002").isEmpty())
    }

    @Test
    fun aSlowNodeGetsASecondCopyOnAnotherAfter400Ms() {
        val nodes = FakeNodes()
        nodes.delays["cn-hk-eq-01-01.bilivideo.com"] = 3000
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s\n")
        val begun = System.currentTimeMillis()
        val bytes = accel.fetch("$dir/1000.m4s")!!
        val took = System.currentTimeMillis() - begun
        assertEquals("d1--cn-gotcha208.bilivideo.com 1000.m4s", String(bytes))
        assertTrue("took $took ms", took < 1500)
        assertTrue((accel.stats()["hedgeWon"] ?: 0) >= 1)
    }

    @Test
    fun aFailedNodeGetsTheSecondCopyAtOnceAndBothFailingFallsBack() {
        val nodes = FakeNodes()
        nodes.status["cn-hk-eq-01-01.bilivideo.com"] = 503
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s\n")
        val begun = System.currentTimeMillis()
        assertEquals("d1--cn-gotcha208.bilivideo.com 1000.m4s", String(accel.fetch("$dir/1000.m4s")!!))
        assertTrue(System.currentTimeMillis() - begun < 1000)

        nodes.status["d1--cn-gotcha208.bilivideo.com"] = 503
        accel.onPlaylist(playlistUrl, "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1001.m4s\n")
        assertNull(accel.fetch("$dir/1001.m4s"))
        assertTrue((accel.stats()["fallback"] ?: 0) >= 1)
    }

    @Test
    fun a404IsNoFaultOfTheNode() {
        val nodes = FakeNodes()
        nodes.status["cn-hk-eq-01-01.bilivideo.com"] = 404
        nodes.status["d1--cn-gotcha208.bilivideo.com"] = 404
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s\n")
        assertNull(accel.fetch("$dir/1000.m4s"))
        val pool = accel.pool()!!
        for (host in pool.names()) {
            assertEquals(host, 0, pool.host(host)!!.failures)
            assertEquals(host, 0L, pool.host(host)!!.blockedUntil)
        }
    }

    @Test
    fun atMostThreeSegmentsAreFetchedAheadAtOnce() {
        val nodes = FakeNodes()
        nodes.delays["cn-hk-eq-01-01.bilivideo.com"] = 300
        nodes.delays["d1--cn-gotcha208.bilivideo.com"] = 300
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, playlist(1000, 1006))
        accel.onPlaylist(playlistUrl, playlist(1003, 1012))
        waitFor(6000) { nodes.requestsFor("1012").isNotEmpty() }
        // Three prefetches, each with at most a hedge, plus the map's two.
        assertTrue("max ${nodes.maxInFlight.get()}", nodes.maxInFlight.get() <= 8)
    }

    @Test
    fun aP2pOriginIsLeftOut() {
        val nodes = FakeNodes()
        val p2p = "https://xy1x2xy.mcdn.bilivideo.cn/live-bvc/123/live_456_bluray/index.m3u8"
        val accel = accel(nodes)
        accel.onPlaylist(p2p, playlist(1000, 1001))
        assertEquals(listOf("d1--cn-gotcha208.bilivideo.com"), accel.hosts())
        assertEquals(
            "d1--cn-gotcha208.bilivideo.com 1001.m4s",
            String(accel.fetch("https://xy1x2xy.mcdn.bilivideo.cn/live-bvc/123/live_456_bluray/1001.m4s")!!),
        )
    }

    @Test
    fun aReopenOfTheSameRoomKeepsItsAccelerator() {
        val accel = accel(FakeNodes())
        assertFalse(accel.serves(playlistUrl))
        accel.onPlaylist(playlistUrl, playlist(1000, 1001))
        assertTrue(accel.serves("$dir/index.m3u8?expires=2&sign=def"))
        assertFalse(accel.serves("https://cn-hk-eq-01-01.bilivideo.com/live-bvc/999/other/index.m3u8"))
    }

    @Test
    fun otherRequestsAreLeftAlone() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        assertFalse(accel.handles("$dir/1000.m4s"))
        accel.onPlaylist(playlistUrl, playlist(1000, 1001))
        assertFalse(accel.handles("https://cn-hk-eq-01-01.bilivideo.com/live-bvc/999/other/1000.m4s"))
        assertFalse(accel.handles(playlistUrl))
        assertNull(accel.fetch("https://cn-hk-eq-01-01.bilivideo.com/live-bvc/999/other/1000.m4s"))
        accel.close()
        assertFalse(accel.handles("$dir/1000.m4s"))
    }

    @Test
    fun knownNodesStandInWhenThereAreNoCustomOnes() {
        val accel = accel(FakeNodes(), extra = emptyList())
        accel.onPlaylist(playlistUrl, playlist(1000, 1001))
        assertEquals(1 + TvLiveRules.KNOWN_FMP4_HOSTS.size, accel.hosts().size)
    }

    @Test
    fun aVideoMirrorIsNoLiveNode() {
        // Only 自定义节点's live nodes serve a room, when it names any.
        val mixed = accel(FakeNodes(), extra = listOf(" UPOS-sz-mirrorcos.bilivideo.com", "cn-gdfs-ct-01-01.bilivideo.com"))
        mixed.onPlaylist(playlistUrl, playlist(1000, 1001))
        assertEquals(setOf("cn-hk-eq-01-01.bilivideo.com", "cn-gdfs-ct-01-01.bilivideo.com"), mixed.hosts().toSet())
        // With none, the known ones, as for an empty list.
        val mirrors = accel(FakeNodes(), extra = listOf("upos-sz-mirrorcos.bilivideo.com", "upos-hz-mirrorakam.akamaized.net"))
        mirrors.onPlaylist(playlistUrl, playlist(1000, 1001))
        assertEquals((TvLiveRules.KNOWN_FMP4_HOSTS + "cn-hk-eq-01-01.bilivideo.com").toSet(), mirrors.hosts().toSet())
    }

    // ---- A paused player (M27.6) ----

    /** The media segments asked of the nodes so far, once those on their way are in. */
    private fun fetched(nodes: FakeNodes): Set<Long> {
        Thread.sleep(80)
        waitFor { nodes.inFlight.get() == 0 }
        return synchronized(nodes.requests) {
            nodes.requests.mapNotNull { it.substringAfterLast('/').removeSuffix(".m4s").toLongOrNull() }.toSet()
        }
    }

    /**
     * One second of the stream: the next playlist of its [window], up to
     * [last], and unless the room [rests], that segment fetched ahead.
     */
    private fun second(accel: TvLiveAccel, nodes: FakeNodes, last: Long, rests: Boolean = false, window: Int = 7) {
        clock.addAndGet(1000)
        accel.onPlaylist(playlistUrl, playlist(last - window + 1, last))
        if (!rests) waitFor { nodes.requestsFor("$last").isNotEmpty() && nodes.inFlight.get() == 0 }
    }

    /** A room open at [last], whose player asked for the last three segments. */
    private fun openRoom(nodes: FakeNodes, last: Long, window: Int = 7): TvLiveAccel {
        val accel = accelOnClock(nodes)
        accel.onPlaylist(playlistUrl, playlist(last - window + 1, last))
        fetched(nodes)
        for (n in last - 2..last) assertNotNull(accel.fetch("$dir/$n.m4s"))
        return accel
    }

    /** How often a room came to rest. */
    private fun rests() = synchronized(logs) { logs.count { it.startsWith("paused: ") } }

    /** The same, paused then with its buffer full, up to [at]: 10 s after the last request it rests. */
    private fun restingRoom(nodes: FakeNodes, at: Long): TvLiveAccel {
        val accel = openRoom(nodes, 1006)
        accel.playing(false)
        for (n in 1007L..1015L) second(accel, nodes, n)
        waitFor { "$dir/1015.m4s" in accel.held() }
        for (n in 1016L..at) second(accel, nodes, n, rests = true)
        return accel
    }

    @Test
    fun aPausedRoomIsFetchedAheadUntilItsPlayerAsksForNothing() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        accel.playing(false)
        // The buffer still fills: each segment is there when the player asks.
        for (n in 1007L..1020L) {
            second(accel, nodes, n)
            assertNotNull(accel.fetch("$dir/$n.m4s"))
        }
        assertNull(accel.stats()["urgent"])
        // It's full: fetched ahead for 10 s more, then nothing for 3 min.
        for (n in 1021L..1200L) second(accel, nodes, n, rests = n >= 1030)
        assertEquals((1003L..1029L).toSet(), fetched(nodes))
        // What was fetched for it is gone, but for the init segment.
        assertEquals(setOf("$dir/h100.m4s"), accel.held())
        assertEquals(1, rests())
    }

    @Test
    fun aRoomWithALongWindowRestsOnceThePlayersNextSegmentHasLeftIt() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006, window = 15)
        // The init segment's number is no segment's of the stream.
        assertNotNull(accel.fetch("$dir/h100.m4s"))
        accel.playing(false)
        for (n in 1007L..1021L) second(accel, nodes, n, window = 15)
        // Quiet for 15 s, and 1007 is still there: a resume plays on from it.
        waitFor { accel.held().containsAll((1007L..1021L).map { "$dir/$it.m4s" }) }
        accel.playing(true)
        for (n in 1007L..1021L) assertNotNull(accel.fetch("$dir/$n.m4s"))
        assertNull(accel.stats()["urgent"])
        accel.playing(false)
        for (n in 1022L..1036L) second(accel, nodes, n, window = 15)
        assertEquals(0, rests())
        second(accel, nodes, 1037, rests = true, window = 15)
        assertEquals(1, rests())
        assertEquals(setOf("$dir/h100.m4s"), accel.held())
        // A stream that counts anew has nothing for this player either.
        accel.playing(true)
        fetched(nodes)
        assertNotNull(accel.fetch("$dir/1037.m4s"))
        accel.playing(false)
        for (n in 7L..16L) second(accel, nodes, n, rests = true)
        assertEquals(2, rests())
    }

    @Test
    fun aResumeFetchesTheLastSegmentsAtOnceNotTheWindow() {
        val nodes = FakeNodes()
        val accel = restingRoom(nodes, at = 1040)
        val before = fetched(nodes)
        accel.playing(true)
        // With the key press, from the playlist it has.
        assertEquals((1037L..1040L).toSet(), fetched(nodes) - before)
        // The rest of the window stays out later too.
        second(accel, nodes, 1041)
        second(accel, nodes, 1042)
        assertEquals((1037L..1042L).toSet(), fetched(nodes) - before)
        // The player starts again near the end, and finds them there.
        for (n in 1038L..1042L) assertNotNull(accel.fetch("$dir/$n.m4s"))
        assertNull(accel.stats()["urgent"])
    }

    @Test
    fun aResumeWithAnOldPlaylistWaitsForTheNextOne() {
        val nodes = FakeNodes()
        val accel = restingRoom(nodes, at = 1040)
        val before = fetched(nodes)
        // No playlist came for a while: a player starts after all it names.
        clock.addAndGet(TvLiveAccel.FRESH_MS + 1)
        accel.playing(true)
        assertEquals(before, fetched(nodes))
        second(accel, nodes, 1044)
        assertEquals((1041L..1044L).toSet(), fetched(nodes) - before)
    }

    @Test
    fun aResumeRightAfterTheRestFetchesWhatWasLetGoAgain() {
        val nodes = FakeNodes()
        // 1007 to 1015 were fetched, and went at 1016, 10 s after the last request.
        val accel = restingRoom(nodes, at = 1016)
        assertEquals((1003L..1015L).toSet(), fetched(nodes))
        val before = nodes.requests.size
        accel.playing(true)
        second(accel, nodes, 1017)
        fetched(nodes)
        val again = synchronized(nodes.requests) { nodes.requests.drop(before).map { it.substringAfterLast('/') } }
        assertEquals((1013..1017).map { "$it.m4s" }.toSet(), again.toSet())
    }

    @Test
    fun aRoomClosedRightAfterAResumeLeavesNothing() {
        val nodes = FakeNodes()
        val accel = restingRoom(nodes, at = 1040)
        for (host in accel.hosts()) nodes.delays[host] = 60_000
        accel.playing(true)
        waitFor { nodes.requestsFor("1037").isNotEmpty() }
        accel.close()
        val before = fetched(nodes)
        accel.playing(true)
        assertEquals(before, fetched(nodes))
        assertEquals(emptySet<String>(), accel.held())
    }

    @Test
    fun aStreamOpenedWhilePausedIsFetchedAheadForItsStart() {
        val nodes = FakeNodes()
        val accel = accelOnClock(nodes)
        accel.playing(false)
        accel.onPlaylist(playlistUrl, playlist(1000, 1006))
        assertEquals((1003L..1006L).toSet(), fetched(nodes))
        // Another one after a long pause.
        clock.addAndGet(60_000)
        accel.onPlaylist(playlistUrl.replace("bluray", "1500"), playlist(2000, 2006))
        assertEquals((1003L..1006L).toSet() + (2003L..2006L), fetched(nodes))
        assertEquals(0, rests())
    }

    @Test
    fun aPausedPlayerThatAsksAgainIsFetchedAheadForAgain() {
        val nodes = FakeNodes()
        val accel = restingRoom(nodes, at = 1040)
        val before = fetched(nodes)
        assertNotNull(accel.fetch("$dir/1035.m4s"))
        assertEquals(1, accel.stats()["urgent"])
        second(accel, nodes, 1041)
        assertEquals(setOf(1035L, 1038L, 1039L, 1040L, 1041L), fetched(nodes) - before)
    }

    @Test
    fun aPausedPlayerStuckOnASegmentThatsGoneRestsToo() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        accel.playing(false)
        nodes.gone += "1007.m4s"
        // Media3 asks for it again every 5 s, as long as the pause lasts.
        for (n in 1007L..1060L) {
            second(accel, nodes, n, rests = n >= 1017)
            if (n % 5 == 2L) assertNull(accel.fetch("$dir/1007.m4s"))
        }
        assertEquals((1003L..1016L).toSet(), fetched(nodes))
        assertEquals(1, rests())
        // Served, it counts: the player goes on.
        nodes.gone.clear()
        assertNotNull(accel.fetch("$dir/1007.m4s"))
        second(accel, nodes, 1061)
        assertEquals((1003L..1016L).toSet() + (1058L..1061L), fetched(nodes))
    }

    @Test
    fun aPausedPlayerThatGivesASegmentUpAgainAndAgainRestsToo() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        accel.playing(false)
        for (host in accel.hosts()) nodes.delays[host] = 60_000
        var last = 1006L
        // Media3 leaves after 8 s with no answer, and asks again at once.
        repeat(3) { round ->
            val asked = Thread {
                try {
                    accel.fetch("$dir/1007.m4s")
                } catch (_: InterruptedException) {
                }
            }.apply { isDaemon = true; start() }
            waitFor { accel.stats().let { (it["urgent"] ?: 0) + (it["joined"] ?: 0) } > round }
            repeat(8) { second(accel, nodes, ++last, rests = true) }
            asked.interrupt()
            asked.join(4000)
        }
        assertEquals(1, rests())
    }

    @Test
    fun aPausedPlayerWhoseSegmentsComeAtTheSecondTryIsFetchedAheadFor() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        accel.playing(false)
        for (n in 1007L..1030L) {
            nodes.gone += "$n.m4s"
            second(accel, nodes, n)
            assertNull(accel.fetch("$dir/$n.m4s"))
            nodes.gone.clear()
            assertNotNull(accel.fetch("$dir/$n.m4s"))
        }
        assertEquals(0, rests())
    }

    @Test
    fun aRequestCountsFromItsStartToItsEnd() {
        val nodes = FakeNodes()
        val accel = restingRoom(nodes, at = 1040)
        // A slow line: the player waits, and the time goes on.
        for (host in accel.hosts()) nodes.delays[host] = 600
        val asked = Thread { accel.fetch("$dir/1035.m4s") }.apply { isDaemon = true; start() }
        waitFor { nodes.requestsFor("1035").isNotEmpty() }
        second(accel, nodes, 1041, rests = true)
        waitFor { nodes.requestsFor("1038").isNotEmpty() }
        assertTrue(asked.isAlive)
        clock.addAndGet(6000)
        asked.join(4000)
        nodes.delays.clear()
        fetched(nodes)
        // 12 s after it was asked for, 5 s after it came.
        clock.addAndGet(4000)
        second(accel, nodes, 1052)
    }

    @Test
    fun aRestDropsWhatStillWaitsForASlowLine() {
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        for (host in accel.hosts()) nodes.delays[host] = 1200
        accel.playing(false)
        fun playlistAfter(ms: Long, last: Long) {
            clock.addAndGet(ms)
            accel.onPlaylist(playlistUrl, playlist(last - 6, last))
        }
        // Seven at once: three on their way, four behind them as the rest starts.
        playlistAfter(5000, 1013)
        playlistAfter(5000, 1014)
        waitFor { accel.held().size == 4 }
        assertEquals((1003L..1009L).toSet(), fetched(nodes))
        // The three go with the next playlist.
        nodes.delays.clear()
        playlistAfter(1000, 1015)
        assertEquals(setOf("$dir/h100.m4s"), accel.held())
        accel.playing(true)
        second(accel, nodes, 1016)
        assertEquals((1003L..1009L).toSet() + (1012L..1016L), fetched(nodes))
    }

    @Test
    fun aPlayingRoomIsFetchedAheadHoweverLongItsPlayerAsksForNothing() {
        // A full buffer, mpv's cache with its low mark, 画中画, the sound alone.
        val nodes = FakeNodes()
        val accel = openRoom(nodes, 1006)
        for (n in 1007L..1060L) second(accel, nodes, n)
        assertEquals((1003L..1060L).toSet(), fetched(nodes))
        // Nor does a pause that's over change anything.
        accel.playing(false)
        accel.playing(true)
        for (n in 1061L..1080L) second(accel, nodes, n)
        assertEquals((1003L..1080L).toSet(), fetched(nodes))
        assertEquals(0, rests())
    }

    // ---- Out of memory (M27.6) ----

    @Test
    fun aSegmentTheresNoMemoryForFailsAtOnceAndTheRoomGoesOn() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, playlist(1000, 1000))
        assertNotNull(accel.fetch("$dir/1000.m4s"))
        nodes.noMemory = true
        val begun = System.currentTimeMillis()
        assertNull(accel.fetch("$dir/1001.m4s"))
        val took = System.currentTimeMillis() - begun
        assertTrue("took $took ms", took < 2000)
        assertTrue(logs.any { "OutOfMemoryError" in it })
        // No node's fault, and none is left out of the next segment.
        val pool = accel.pool()!!
        for (host in pool.names()) assertEquals(host, 0, pool.host(host)!!.failures)
        nodes.noMemory = false
        assertNotNull(accel.fetch("$dir/1002.m4s"))
    }

    @Test
    fun aDownloadThatNeverGotToItsNodesFailsAtOnceToo() {
        val broken = AtomicBoolean()
        val accel = TvLiveAccel(
            FakeNodes(),
            listOf("d1--cn-gotcha208.bilivideo.com"),
            now = {
                if (broken.get() && Thread.currentThread().name.startsWith("TvLiveAccel-")) throw OutOfMemoryError("test")
                System.nanoTime() / 1_000_000
            },
            log = { logs += it },
        ).also { accels += it }
        accel.onPlaylist(playlistUrl, playlist(1000, 1000))
        assertNotNull(accel.fetch("$dir/1000.m4s"))
        broken.set(true)
        val begun = System.currentTimeMillis()
        assertNull(accel.fetch("$dir/1001.m4s"))
        val took = System.currentTimeMillis() - begun
        assertTrue("took $took ms", took < 2000)
        assertTrue(logs.any { "OutOfMemoryError" in it })
    }

    @Test
    fun noMemoryForAThreadFailsTheSegmentAtOnceAndTheRoomGoesOn() {
        val noThread = AtomicBoolean()
        val accel = TvLiveAccel(
            FakeNodes(),
            listOf("d1--cn-gotcha208.bilivideo.com"),
            log = { logs += it },
            threads = ThreadFactory { task ->
                if (noThread.get()) throw OutOfMemoryError("unable to create new native thread")
                Thread(task).apply { isDaemon = true }
            },
        ).also { accels += it }
        accel.onPlaylist(playlistUrl, playlist(1000, 1000))
        assertNotNull(accel.fetch("$dir/1000.m4s"))
        noThread.set(true)
        // Its idle threads take some tasks; at the latest these need new ones.
        val begun = System.currentTimeMillis()
        val waiting = (1001L..1012L).map { n ->
            Thread { accel.fetch("$dir/$n.m4s") }.apply { isDaemon = true; start() }
        }
        waiting.forEach { it.join(4000) }
        val took = System.currentTimeMillis() - begun
        assertTrue("took $took ms", took < 3000)
        assertTrue(logs.any { it.startsWith("no thread: ") })
        noThread.set(false)
        assertNotNull(accel.fetch("$dir/1020.m4s"))
    }

    @Test
    fun aFailurePastATaskEndsWithTheRippersHandlerNotTheApp() {
        // Even the line that would say so fails, on the pool's own thread.
        val nodes = FakeNodes()
        val accel = TvLiveAccel(
            nodes,
            listOf("d1--cn-gotcha208.bilivideo.com"),
            log = { if (it.contains("OutOfMemoryError")) throw OutOfMemoryError("test") },
        ).also { accels += it }
        accel.onPlaylist(playlistUrl, playlist(1000, 1000))
        assertNotNull(accel.fetch("$dir/1000.m4s"))
        fetched(nodes)
        nodes.noMemory = true
        assertNull(accel.fetch("$dir/1001.m4s"))
        // Both copies'.
        waitFor { TvRipperThreads.uncaught.get() == 2 }
        nodes.noMemory = false
        assertNotNull(accel.fetch("$dir/1002.m4s"))
        TvRipperThreads.uncaught.set(0)
    }

    @Test
    fun aProbesTimerEndsWithTheRippersHandlerToo() {
        val accel = TvLiveAccel(
            { _, range, call ->
                if (range != null) {
                    call.onCancel { throw OutOfMemoryError("test") }
                    Thread.sleep(TvLiveAccel.PROBE_TIMEOUT_MS + 1000)
                }
                ByteArray(16)
            },
            listOf("d1--cn-gotcha208.bilivideo.com"),
        ).also { accels += it }
        accel.onPlaylist(playlistUrl, playlist(1000, 1000))
        waitFor(TvLiveAccel.PROBE_TIMEOUT_MS + 2000) { TvRipperThreads.uncaught.get() == 1 }
        TvRipperThreads.uncaught.set(0)
    }

    @Test
    fun rewritePlaylistRewritesFmp4AndPreservesTagsAndByteRange() {
        val text = buildString {
            appendLine("#EXTM3U")
            appendLine("#EXT-X-VERSION:7")
            appendLine("#EXT-X-START:TIME-OFFSET=0")
            appendLine("#EXT-X-MEDIA-SEQUENCE:1000")
            appendLine("#EXT-X-TARGETDURATION:1")
            appendLine("#EXT-X-MAP:URI=\"h100.m4s\",BYTERANGE=\"700@0\"")
            appendLine("#EXT-X-KEY:METHOD=AES-128,URI=\"key.bin\"")
            appendLine("#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=\"a\",NAME=\"zh\",URI=\"audio.m3u8\"")
            appendLine("#EXTINF:1.000,")
            appendLine("1000.m4s")
            appendLine("#EXTINF:1.000,")
            appendLine("1001.m4s")
        }
        val mapped = mutableListOf<String>()
        val result = TvLiveRules.rewritePlaylist(
            text,
            playlistUrl,
            mapSegment = { u ->
                mapped += u
                "http://127.0.0.1:9999/tok/live/seg/${mapped.size}.m4s"
            },
        )
        assertTrue(result.accelerated)
        assertNotNull(result.parsed)
        assertEquals("$dir/h100.m4s", result.parsed!!.mapUrl)
        assertEquals(listOf("$dir/h100.m4s", "$dir/1000.m4s", "$dir/1001.m4s"), mapped)
        assertTrue(result.text.contains("#EXT-X-START:TIME-OFFSET=0"))
        assertTrue(result.text.contains("#EXT-X-MAP:URI=\"http://127.0.0.1:9999/tok/live/seg/1.m4s\",BYTERANGE=\"700@0\""))
        assertTrue(result.text.contains("#EXT-X-KEY:METHOD=AES-128,URI=\"$dir/key.bin\""))
        assertTrue(result.text.contains("#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=\"a\",NAME=\"zh\",URI=\"$dir/audio.m3u8\""))
        assertTrue(result.text.contains("http://127.0.0.1:9999/tok/live/seg/2.m4s"))
        assertTrue(result.text.contains("http://127.0.0.1:9999/tok/live/seg/3.m4s"))

        // Non-Bilibili MAP URL stays absolute while segments still map.
        val externalMap = TvLiveRules.rewritePlaylist(
            "#EXTM3U\n#EXT-X-MAP:URI=\"https://example.com/init.m4s\"\n#EXTINF:1,\n1000.m4s\n",
            playlistUrl,
            mapSegment = { "http://127.0.0.1:9/seg.m4s" },
        )
        assertTrue(externalMap.accelerated)
        assertTrue(externalMap.text.contains("#EXT-X-MAP:URI=\"https://example.com/init.m4s\""))
        assertTrue(externalMap.text.contains("http://127.0.0.1:9/seg.m4s"))

        // Proxy-wrapped relay playlist unwraps for the #EXT-X-MAP check.
        val relayPlaylist = "https://x1.smtcdns.net/cn-hk-eq-01-01.bilivideo.com/live-bvc/123/live_456_bluray/index.m3u8"
        val relayResult = TvLiveRules.rewritePlaylist(
            "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s\n",
            relayPlaylist,
            mapSegment = { "http://127.0.0.1:9/${it.substringAfterLast('/')}" },
        )
        assertTrue(relayResult.accelerated)
        assertTrue(relayResult.text.contains("#EXT-X-MAP:URI=\"http://127.0.0.1:9/h100.m4s\""))
    }

    @Test
    fun rewritePlaylistResolvesVodTsAndMultivariantWithoutAccelerating() {
        val vod = playlist(1000, 1001) + "#EXT-X-KEY:METHOD=AES-128,URI=\"k.bin\"\n#EXT-X-ENDLIST\n"
        var segmentCalls = 0
        val vodRes = TvLiveRules.rewritePlaylist(vod, playlistUrl, mapSegment = { segmentCalls++; it })
        assertFalse(vodRes.accelerated)
        assertNull(vodRes.parsed)
        assertEquals(0, segmentCalls)
        assertTrue(vodRes.text.contains("#EXT-X-MAP:URI=\"$dir/h100.m4s\""))
        assertTrue(vodRes.text.contains("#EXT-X-KEY:METHOD=AES-128,URI=\"$dir/k.bin\""))
        assertTrue(vodRes.text.contains("$dir/1000.m4s"))

        val ts = "#EXTM3U\n#EXT-X-KEY:METHOD=NONE,URI=\"k.bin\"\n#EXT-X-MEDIA:TYPE=AUDIO,URI=\"a.m3u8\"\n#EXTINF:2,\n1000.ts\n"
        val tsRes = TvLiveRules.rewritePlaylist(ts, playlistUrl, mapSegment = { segmentCalls++; it })
        assertFalse(tsRes.accelerated)
        assertNull(tsRes.parsed)
        assertEquals(0, segmentCalls)
        assertTrue(tsRes.text.contains("$dir/1000.ts"))
        assertTrue(tsRes.text.contains("URI=\"$dir/k.bin\""))
        assertTrue(tsRes.text.contains("URI=\"$dir/a.m3u8\""))

        val multi = buildString {
            appendLine("#EXTM3U")
            appendLine("#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=\"a\",URI=\"audio.m3u8\"")
            appendLine("#EXT-X-I-FRAME-STREAM-INF:BANDWIDTH=100,URI=\"iframe.m3u8\"")
            appendLine("#EXT-X-STREAM-INF:BANDWIDTH=500000")
            appendLine("sub/index.m3u8")
        }
        val multiRes = TvLiveRules.rewritePlaylist(
            multi,
            playlistUrl,
            mapSegment = { segmentCalls++; it },
            mapVariant = { u -> "http://127.0.0.1:9999/tok/live/p/1.m3u8#$u" },
        )
        assertFalse(multiRes.accelerated)
        assertNull(multiRes.parsed)
        assertEquals(0, segmentCalls)
        assertTrue(multiRes.text.contains("#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=\"a\",URI=\"$dir/audio.m3u8\""))
        assertTrue(multiRes.text.contains("#EXT-X-I-FRAME-STREAM-INF:BANDWIDTH=100,URI=\"$dir/iframe.m3u8\""))
        assertTrue(multiRes.text.contains("http://127.0.0.1:9999/tok/live/p/1.m3u8#$dir/sub/index.m3u8"))
    }

    @Test
    fun fetchWithoutConsumeKeepsSegmentCachedUntilConsumed() {
        val nodes = FakeNodes()
        val accel = accel(nodes)
        accel.onPlaylist(playlistUrl, "#EXTM3U\n#EXT-X-MAP:URI=\"h100.m4s\"\n#EXTINF:1,\n1000.m4s\n")
        waitFor { nodes.requestsFor("1000").isNotEmpty() }
        Thread.sleep(80)
        val initial = nodes.requestsFor("1000").size
        // Non-consuming fetches (HEAD / partial Range) keep the cached segment.
        assertNotNull(accel.fetch("$dir/1000.m4s", consume = false))
        assertNotNull(accel.fetch("$dir/1000.m4s", consume = false))
        assertEquals(initial, nodes.requestsFor("1000").size)
        // Consuming full GET serves from cache, then removes it.
        assertNotNull(accel.fetch("$dir/1000.m4s", consume = true))
        assertEquals(initial, nodes.requestsFor("1000").size)
        // Next fetch must request it again (urgent).
        assertNotNull(accel.fetch("$dir/1000.m4s", consume = true))
        assertTrue(nodes.requestsFor("1000").size > initial)
    }

    @Test
    fun tvLiveOkHttpValidatesStatusContentRangeLengthAndCancel() {
        val server = ServerSocket(0, 16, InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1)))
        val capturedHeaders = AtomicReference<Map<String, String>>(emptyMap())
        val payload = ByteArray(16 * 1024) { (it * 13).toByte() }
        val serverThread = Thread {
            while (!server.isClosed) {
                val sock = try {
                    server.accept()
                } catch (_: Exception) {
                    return@Thread
                }
                Thread {
                    sock.use { s ->
                        val reader = BufferedReader(InputStreamReader(s.getInputStream()))
                        val reqLine = reader.readLine() ?: return@Thread
                        val path = reqLine.split(' ').getOrNull(1) ?: "/"
                        val hdrs = mutableMapOf<String, String>()
                        while (true) {
                            val line = reader.readLine() ?: break
                            if (line.isEmpty()) break
                            val colon = line.indexOf(':')
                            if (colon > 0) hdrs[line.substring(0, colon).trim().lowercase()] = line.substring(colon + 1).trim()
                        }
                        capturedHeaders.set(hdrs)
                        val out = s.getOutputStream()
                        when (path) {
                            "/ok" -> {
                                out.write("HTTP/1.1 200 OK\r\nContent-Length: ${payload.size}\r\nConnection: close\r\n\r\n".toByteArray())
                                out.write(payload)
                            }
                            "/probe" -> {
                                val slice = payload.copyOfRange(0, 100)
                                out.write("HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-99/${payload.size}\r\nContent-Length: 100\r\nConnection: close\r\n\r\n".toByteArray())
                                out.write(slice)
                            }
                            "/full206" -> {
                                out.write("HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-${payload.size - 1}/${payload.size}\r\nContent-Length: ${payload.size}\r\nConnection: close\r\n\r\n".toByteArray())
                                out.write(payload)
                            }
                            "/partial206" -> {
                                val slice = payload.copyOfRange(0, 100)
                                out.write("HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-99/${payload.size}\r\nContent-Length: 100\r\nConnection: close\r\n\r\n".toByteArray())
                                out.write(slice)
                            }
                            "/noRange206" -> {
                                out.write("HTTP/1.1 206 Partial Content\r\nContent-Length: 10\r\nConnection: close\r\n\r\n0123456789".toByteArray())
                            }
                            "/err503" -> out.write("HTTP/1.1 503 Service Unavailable\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".toByteArray())
                            "/empty" -> out.write("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".toByteArray())
                            "/trunc" -> {
                                out.write("HTTP/1.1 200 OK\r\nContent-Length: 100\r\nConnection: close\r\n\r\n0123456789".toByteArray())
                            }
                            "/slow" -> {
                                Thread.sleep(2000)
                                out.write("HTTP/1.1 200 OK\r\nContent-Length: 4\r\nConnection: close\r\n\r\ntest".toByteArray())
                            }
                        }
                        out.flush()
                    }
                }.apply { isDaemon = true; start() }
            }
        }.apply { isDaemon = true; start() }

        val client = OkHttpClient.Builder()
            .connectTimeout(2, TimeUnit.SECONDS)
            .readTimeout(2, TimeUnit.SECONDS)
            .build()
        val fetcher = TvLiveOkHttp(client, mapOf("User-Agent" to "ua-test", "Referer" to "https://www.bilibili.com")) { 123L }
        val base = "http://127.0.0.1:${server.localPort}"
        try {
            val okCall = TvLiveCall()
            assertArrayEquals(payload, fetcher.fetch("$base/ok", null, okCall))
            assertEquals(123L, okCall.firstByteAt)
            assertEquals("ua-test", capturedHeaders.get()["user-agent"])
            assertEquals("https://www.bilibili.com", capturedHeaders.get()["referer"])
            assertEquals("identity", capturedHeaders.get()["accept-encoding"])

            assertArrayEquals(payload.copyOfRange(0, 100), fetcher.fetch("$base/probe", "bytes=0-99", TvLiveCall()))
            assertEquals("bytes=0-99", capturedHeaders.get()["range"])

            assertArrayEquals(payload, fetcher.fetch("$base/full206", null, TvLiveCall()))

            for ((path, expectedStatus, expectedBytes) in listOf(
                Triple("/partial206", 206, 0L),
                Triple("/noRange206", 206, 0L),
                Triple("/err503", 503, 0L),
                Triple("/empty", 200, 0L),
                // OkHttp raises EOFException (IOException) on premature close, mapped to status 0 with got bytes.
                Triple("/trunc", 0, 10L),
            )) {
                try {
                    fetcher.fetch("$base$path", null, TvLiveCall())
                    fail("expected failure for $path")
                } catch (e: TvLiveFetchException) {
                    assertEquals(path, expectedStatus, e.status)
                    assertEquals(path, expectedBytes, e.bytes)
                }
            }

            val slowCall = TvLiveCall()
            Thread {
                Thread.sleep(100)
                slowCall.cancel()
            }.apply { isDaemon = true; start() }
            try {
                fetcher.fetch("$base/slow", null, slowCall)
                fail("expected cancel")
            } catch (e: TvLiveFetchException) {
                assertEquals("cancelled", e.message)
            }
        } finally {
            server.close()
            serverThread.interrupt()
            client.dispatcher.executorService.shutdownNow()
            client.connectionPool.evictAll()
        }
    }
}
