package com.example.piliplus.tv.ripper

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The thread ripper's hosts in Kotlin (docs/tv/PLAN.md, M18.5): the cases of
 * test/thread_ripper_test.dart and the same upstream traces in
 * test/fixtures/, so the port behaves as the Dart.
 */
class TvRipperHostsTest {
    private fun url(text: String) = TvRipperUrl.parse(text)!!

    private fun strings(urls: List<TvRipperUrl>) = urls.map { it.toString() }

    @Test
    fun addressesReadAsDartReadsThem() {
        val peer = url("HTTPS://Peer.SZBDYD.com:4483/upgcxcode/video.m4s?sign=a%2Bb&x=1#t")
        assertEquals("https", peer.scheme)
        assertEquals("peer.szbdyd.com", peer.host)
        assertEquals(4483, peer.port)
        assertEquals("/upgcxcode/video.m4s", peer.path)
        assertEquals("sign=a%2Bb&x=1", peer.query)
        assertEquals("t", peer.fragment)
        assertEquals("https://peer.szbdyd.com:4483/upgcxcode/video.m4s?sign=a%2Bb&x=1#t", peer.toString())
        assertEquals("https://a.bilivideo.com/v.m4s", url("https://a.bilivideo.com:443/v.m4s").toString())
        assertEquals("https://a.bilivideo.com", url("https://a.bilivideo.com").toString())
        assertEquals(mapOf("sign" to "a+b", "x" to "2"), url("https://a.com/v?sign=a%2Bb&x=1&x=2").queryParameters())
        assertNull(url("https://a.com/v?os=%zz").queryParameters())
        assertNull(TvRipperUrl.parse("a.bilivideo.com/v.m4s"))
        assertNull(TvRipperUrl.parse("https://a.bilivideo.com:x/v.m4s"))
    }

    @Test
    fun synthesisKeepsSignedPathAndQueryAndResetsPeerPorts() {
        val urls = TvRipperHosts.candidates(
            listOf("https://peer.szbdyd.com:4483/upgcxcode/video.m4s?sign=a%2Bb&x=1"),
            overseas = true,
        )
        val synthetic = urls.first { it.host == TvRipperHosts.overseasHosts.first() }
        assertNull(synthetic.port)
        assertEquals("sign=a%2Bb&x=1", synthetic.query)
        assertEquals("/upgcxcode/video.m4s", synthetic.path)
        assertTrue(TvRipperHosts.candidates(listOf("https://example.com/v.m4s"), overseas = true).isEmpty())
    }

    @Test
    fun akamaiOnlyRepresentationsSupplySyntheticNodesInBothRegions() {
        for (overseas in listOf(true, false)) {
            val urls = TvRipperHosts.candidates(
                listOf("https://video.akamaized.net/v.m4s?sign=original"),
                overseas = overseas,
            )
            assertTrue(urls.size > 1)
            assertTrue(urls.all { it.query == "sign=original" })
        }
    }

    @Test
    fun relayAddressesAreNeverMovedToOrdinaryNodes() {
        val mcdn = "https://xy1x2x3x4xy.mcdn.bilivideo.cn:4483/upgcxcode/v.m4s?sign=relay"
        val coso1Relay = "https://upos-sz-mirrorcoso1.bilivideo.com/upgcxcode/v.m4s?os=mcdn&sign=relay2"
        val resource = "https://cache.mountaintoys.cn/v1/resource/v.m4s?sign=relay"
        val good = "/upgcxcode/v.m4s?sign=good"
        fun nodes(hosts: List<String>) = hosts.map { "https://$it$good" }
        // Expected lists come from upstream 2026.11.15.1 representationUrls().
        val cases = listOf(
            Triple(listOf(mcdn, "https://upos-sz-mirrorali.bilivideo.com$good"), true, listOf(mcdn) + nodes(TvRipperHosts.overseasHosts)),
            Triple(listOf(mcdn, "https://upos-sz-mirrorali.bilivideo.com$good"), false, nodes(TvRipperHosts.mainlandHosts)),
            Triple(listOf(mcdn, coso1Relay), true, listOf(mcdn, coso1Relay)),
            Triple(listOf(mcdn, coso1Relay), false, listOf(coso1Relay, mcdn)),
            Triple(
                listOf(resource, "https://video.akamaized.net$good"),
                true,
                listOf(resource, "https://video.akamaized.net$good") + nodes(TvRipperHosts.overseasHosts),
            ),
            Triple(listOf(resource, "https://video.akamaized.net$good"), false, nodes(TvRipperHosts.mainlandHosts)),
        )
        for ((input, overseas, expected) in cases) {
            assertEquals("$input overseas=$overseas", expected, strings(TvRipperHosts.candidates(input, overseas)))
        }
        assertFalse(TvRipperHosts.isRelay(url("https://upos-sz-mirrorali.bilivideo.com$good")))
        assertEquals("upos-sz-mirrorcoso1.bilivideo.com", TvRipperHosts.mainlandHosts.last())
    }

    @Test
    fun emptyResponseBansTellNodesAddressesAndPairsApart() {
        val bans = TvRipperBans()
        val a = url("https://a.bilivideo.com/video.m4s?sign=one")
        val b = a.copy(host = "b.bilivideo.com")
        bans.failure(a, status = 403)
        bans.failure(a, status = 403)
        assertTrue(bans.allows(a))
        bans.success(b)
        assertFalse(bans.allows(a))
        assertTrue(bans.allows(b))
        bans.success(a.copy(query = "sign=two"))
        assertFalse(bans.allows(a))
        assertTrue(bans.allows(a.copy(query = "sign=two")))
        val partial = TvRipperBans()
        partial.failure(a, received = 10)
        partial.failure(a, received = 10)
        assertTrue(partial.allows(a))
    }

    @Test
    fun resolverFollowsUpstreamTracesInBothRegions() {
        for (fixture in TvRipperFixtures.read("ripper_resolver.json").asList().map { it.asMap() }) {
            var now = 100_000L
            val rep = fixture["representation"].asMap()
            val originals = listOf(rep["baseUrl"] as String) + rep["backupUrl"].asList().map { it as String }
            val overseas = fixture["mode"] == "overseas"
            val urls = TvRipperHosts.candidates(originals, overseas)
            assertEquals(fixture["urls"], strings(urls))
            val resolver = TvRipperResolver(
                urls,
                originals = originals.map(::url),
                overseas = overseas,
                now = { now },
            )
            for ((i, step) in fixture["steps"].asList().map { it.asMap() }.withIndex()) {
                val args = step["args"].asList()
                val op = step["op"] as String
                val result = when (op) {
                    "startupCandidates" -> resolver.startupCandidates()
                    "rangeCandidates" -> resolver.rangeCandidates()
                    "rescueCandidates" -> resolver.rescueCandidates()
                    "ordered" -> resolver.ordered(args[0].asInt())
                    "success" -> {
                        resolver.success(url(args[0] as String), args[1].asLong(), 1_000_000)
                        null
                    }
                    "failure" -> {
                        resolver.failure(
                            url(args[0] as String),
                            status = args[1].asMap()["status"]?.asInt() ?: 0,
                            received = args[2].asLong(),
                        )
                        null
                    }
                    "sample" -> {
                        resolver.sample(url(args[0] as String), args[1].asDouble())
                        null
                    }
                    "advance" -> {
                        now += args[0].asLong()
                        null
                    }
                    "speed" -> {
                        assertEquals(
                            "${fixture["mode"]} step $i speed",
                            step["expected"].asDouble(),
                            resolver.speed(url(args[0] as String)),
                            0.01,
                        )
                        null
                    }
                    else -> error("unknown op $op")
                }
                if (result != null) {
                    assertEquals("${fixture["mode"]} step $i $op", step["expected"], strings(result))
                }
            }
        }
    }

    @Test
    fun weightedAssignmentsMatchUpstreamWithSparseExploration() {
        val assignments = TvRipperAssignments()
        for (fixture in TvRipperFixtures.read("ripper_assignments.json").asList().map { it.asMap() }) {
            val urls = fixture["urls"].asList().map { url(it as String) }
            val speeds = fixture["speeds"].asList()
            val resolver = TvRipperResolver(urls)
            for (i in urls.indices) resolver.recordSuccess(urls[i], speeds[i].asDouble())
            for ((i, step) in fixture["steps"].asList().map { it.asMap() }.withIndex()) {
                assertEquals(
                    "step $i",
                    step["expected"],
                    strings(assignments.assign(urls, resolver, step["count"].asInt())),
                )
            }
        }
    }

    @Test
    fun customNodesRestrictBothSynthesizedUrlsAndOriginals() {
        val urls = TvRipperHosts.candidates(
            listOf("https://video.akamaized.net/v.m4s?sign=a%2Bb"),
            overseas = true,
            customHosts = listOf("https://UPOS-SZ-MIRRORALI.BILIVIDEO.COM:4483/path", "example.com"),
        )
        assertEquals(1, urls.size)
        assertEquals("upos-sz-mirrorali.bilivideo.com", urls.single().host)
        assertEquals("sign=a%2Bb", urls.single().query)
        assertNull(urls.single().port)
        assertNull(TvRipperHosts.normalizeHost("bilivideo.com.evil.com"))
        assertNull(TvRipperHosts.normalizeHost("127.0.0.1"))
        assertEquals("cn-hk-eq-01-01.bilivideo.com", TvRipperHosts.normalizeHost("  CN-HK-EQ-01-01.bilivideo.com "))
    }

    @Test
    fun speedSurvivesASignatureRefreshButExpiresAndTinyTailsDoNotRenewIt() {
        var now = 100_000L
        val old = url("https://a.bilivideo.com/v.m4s?sign=old")
        val fresh = old.copy(query = "sign=new")
        val resolver = TvRipperResolver(listOf(old), now = { now })
        resolver.success(old, 100_000, 1_000_000)
        assertEquals(100_000.0, resolver.speed(fresh), 0.0)
        now += 89_000
        resolver.success(fresh, 1024, 1_000_000)
        assertEquals(100_000.0, resolver.speed(fresh), 0.0)
        now += 2_000
        assertEquals(0.0, resolver.speed(fresh), 0.0)
    }

    @Test
    fun failuresBlockACandidateForAGrowingWhile() {
        var now = 100_000L
        val a = url("https://a.bilivideo.com/v.m4s?sign=x")
        val b = url("https://b.bilivideo.com/v.m4s?sign=x")
        val resolver = TvRipperResolver(listOf(a, b), now = { now })
        // A refusal with no delivery yet bans nothing, so only the block counts.
        resolver.failure(a, status = 403)
        assertEquals(listOf(b), resolver.rescueCandidates())
        now += 5_999
        assertEquals(listOf(b), resolver.rescueCandidates())
        now += 1
        assertEquals(listOf(a, b), resolver.rescueCandidates())
        resolver.failure(a, status = 403)
        now += 11_999
        assertEquals(listOf(b), resolver.rescueCandidates())
        now += 1
        assertEquals(listOf(a, b), resolver.rescueCandidates())
    }

    @Test
    fun aNodeStillWaitingOnAnAnswerRanksAsSlowAsItsWait() {
        // A mirror whose warm-ups hadn't answered in 2.3-3.9 s ranked as
        // the session's average, ahead of the play API's node, and took a
        // start's copies that stalled (M18.3's eighth check).
        var now = 100_000L
        val mirror = url("https://a.bilivideo.com/v.m4s?sign=x")
        val opener = url("https://upos-hz-mirrorakam.akamaized.net/v.m4s?sign=x")
        val resolver = TvRipperResolver(listOf(mirror), now = { now })
        resolver.answered(opener, 320)
        assertEquals(300.0, resolver.answerMs(mirror, 300.0), 0.0)
        val warmUp = Any()
        resolver.asked(mirror, warmUp)
        now += 2_300
        assertEquals(2_300L, resolver.waitingMs(mirror))
        assertEquals(2_300.0, resolver.answerMs(mirror, 300.0), 0.0)
        assertEquals(320.0, resolver.answerMs(opener, 300.0), 0.0)
        // Once it answers, its own wait is what counts.
        resolver.answered(mirror, 2_400)
        resolver.settled(mirror, warmUp)
        assertEquals(0L, resolver.waitingMs(mirror))
        assertEquals(2_400.0, resolver.answerMs(mirror, 300.0), 0.0)
    }

    @Test
    fun usableDropsBrokenNodesUnlessAllAre() {
        val a = url("https://a.bilivideo.com/v.m4s?sign=x")
        val b = url("https://b.bilivideo.com/v.m4s?sign=x")
        val resolver = TvRipperResolver(listOf(a, b))
        assertEquals(listOf(a, b), resolver.usable())
        resolver.failure(a, status = 502)
        resolver.failure(a, status = 502)
        assertEquals(listOf(b), resolver.usable())
        resolver.failure(b, status = 0)
        resolver.failure(b, status = 0)
        assertEquals(listOf(a, b), resolver.usable())
    }

    @Test
    fun aStartLeadsWithTheProbesNodeWhenTheMirrorsLeaveItOut() {
        var now = 100_000L
        val a = url("https://a.bilivideo.com/v.m4s?sign=x")
        val b = url("https://b.bilivideo.com/v.m4s?sign=x")
        val original = url("https://upos-hz-mirrorakam.akamaized.net/v.m4s?sign=x")
        // Without an opener, or with one of the mirrors, a start races the mirrors.
        val resolver = TvRipperResolver(listOf(a, b), originals = listOf(original), now = { now })
        assertEquals(listOf(a, b), resolver.startCandidates())
        resolver.opener = b
        assertEquals(listOf(a, b), resolver.startCandidates())
        // The play API's own node leads them.
        resolver.opener = original
        assertEquals(listOf(original, a, b), resolver.startCandidates())
        // Not while it rests after a failure.
        resolver.failure(original, status = 403)
        assertEquals(listOf(a, b), resolver.startCandidates())
        now += 6_000
        assertEquals(listOf(original, a, b), resolver.startCandidates())
    }

    @Test
    fun aLaterSuccessClearsNonRefusalStrikesAndKeepsRefusalStrikes() {
        val bans = TvRipperBans()
        val a = url("https://a.bilivideo.com/video.m4s?sign=one")
        val aFresh = a.copy(query = "sign=two")
        val b = a.copy(host = "b.bilivideo.com")

        // A success on b does not clear a's non-refusal strike.
        bans.failure(a, status = 502)
        bans.success(b)
        assertTrue(bans.allowsNode(a))
        bans.failure(a, status = 0)
        assertFalse(bans.allowsNode(a))

        // A success on a clears its non-refusal strikes and lifts the ban.
        bans.success(a)
        assertTrue(bans.allowsNode(a))
        // A single new non-refusal failure does not immediately re-ban it.
        bans.failure(a, status = 502)
        assertTrue(bans.allowsNode(a))
        // A second one without an intervening success bans it again.
        bans.failure(a, status = 0)
        assertFalse(bans.allowsNode(a))

        // Refusal strikes (403) stay even after a later success on the node.
        val refused = TvRipperBans()
        refused.failure(a, status = 403)
        refused.success(aFresh)
        refused.success(b)
        refused.failure(a, status = 403)
        assertFalse(refused.allows(a))
        assertTrue(refused.allows(aFresh))
    }

    @Test
    fun allowsFastPathStillChecksNodeAddressAndPairBans() {
        val bans = TvRipperBans()
        val a = url("https://a.bilivideo.com/video.m4s?sign=one")
        val aOther = a.copy(query = "sign=two")
        val b = a.copy(host = "b.bilivideo.com")
        assertTrue(bans.allowsNode(a))
        assertTrue(bans.allows(a))

        // Pair ban: node stays allowed, only (a, sign=one) is blocked.
        bans.success(a)
        bans.success(b)
        bans.failure(a, status = 403)
        bans.failure(a, status = 403)
        assertTrue(bans.allowsNode(a))
        assertFalse(bans.allows(a))
        assertTrue(bans.allows(aOther))
        assertTrue(bans.allows(b))

        // Node ban blocks the whole host.
        bans.failure(b, status = 502)
        bans.failure(b, status = 502)
        assertFalse(bans.allowsNode(b))
        assertFalse(bans.allows(b))
        assertTrue(bans.allowsNode(a))
    }

    @Test
    fun crossOpenNodeTimingsPersistForTenMinutesExpireAndClear() {
        var now = 1_000L
        val timings = TvRipperNodeTimings(now = { now })
        val a = url("https://a.bilivideo.com/v.m4s?sign=x")
        val b = url("https://b.bilivideo.com/v.m4s?sign=x")

        val first = TvRipperResolver(listOf(a, b), now = { now }, nodeTimings = timings)
        first.answered(a, 200)
        now += 5_000
        val second = TvRipperResolver(listOf(a, b), now = { now }, nodeTimings = timings)
        assertEquals(200.0, second.answerMs(a, 999.0), 0.0)
        assertEquals(999.0, second.answerMs(b, 999.0), 0.0)

        // EMA carries across opens.
        second.answered(a, 400)
        assertEquals(200.0 * 0.6 + 400.0 * 0.4, first.answerMs(a, 999.0), 0.01)

        // Still valid right before 10 minutes; expired at 10 minutes.
        now += TvRipperNodeTimings.TTL_MS - 1
        assertEquals(280.0, second.answerMs(a, 999.0), 0.01)
        now += 1
        assertEquals(999.0, second.answerMs(a, 999.0), 0.0)

        // clear() wipes remembered timings immediately across resolvers.
        second.answered(b, 150)
        assertEquals(150.0, first.answerMs(b, 999.0), 0.0)
        timings.clear()
        assertEquals(999.0, first.answerMs(b, 999.0), 0.0)
        assertEquals(999.0, second.answerMs(b, 999.0), 0.0)
    }

    @Test
    fun warmCandidatesRanksFastNodesThenUnmeasuredThenSlowNodes() {
        var now = 0L
        val timings = TvRipperNodeTimings(now = { now })
        val slow = url("https://slow.bilivideo.com/v.m4s?sign=x")
        val unknown1 = url("https://u1.bilivideo.com/v.m4s?sign=x")
        val fast2 = url("https://f2.bilivideo.com/v.m4s?sign=x")
        val unknown2 = url("https://u2.bilivideo.com/v.m4s?sign=x")
        val fast1 = url("https://f1.bilivideo.com/v.m4s?sign=x")
        val slower = url("https://slower.bilivideo.com/v.m4s?sign=x")
        val all = listOf(slow, unknown1, fast2, unknown2, fast1, slower)

        val first = TvRipperResolver(all, now = { now }, nodeTimings = timings)
        assertEquals(all, first.warmCandidates())
        first.answered(slow, 2_000)
        first.answered(slower, 3_000)
        first.answered(fast2, 400)
        first.answered(fast1, 180)

        val second = TvRipperResolver(all, now = { now }, nodeTimings = timings)
        assertEquals(
            listOf(fast1, fast2, unknown1, unknown2, slow, slower),
            second.warmCandidates(),
        )
    }

    @Test
    fun restAvoidsNodeWithoutBanningOrChangingAnswerTime() {
        var now = 10_000L
        val a = url("https://a.bilivideo.com/v.m4s?sign=x")
        val b = url("https://b.bilivideo.com/v.m4s?sign=x")
        val resolver = TvRipperResolver(listOf(a, b), now = { now })
        resolver.answered(a, 2_500)
        resolver.rest(a)
        resolver.rest(a)
        assertEquals(listOf(b), resolver.rescueCandidates())
        assertEquals(listOf(a, b), resolver.usable())
        assertEquals(2_500.0, resolver.answerMs(a, 300.0), 0.0)
        now += 12_000
        assertEquals(listOf(a, b), resolver.rescueCandidates())
    }
}
