package com.example.piliplus.tv.ripper

import java.net.URLDecoder
import java.util.WeakHashMap
import kotlin.math.max
import kotlin.math.min

/*
 * The thread ripper's hosts, in Kotlin (docs/tv/PLAN.md, M18.5): a port of
 * `lib/services/thread_ripper/cdn_resolver.dart`, which adapts
 * MrTangLuyao/Bilibili-thread-ripper 0.9.4.2 (`src/cdn-resolver.js`, relay
 * rules from 2026.11.15.1), MIT; docs/thread-ripper.md and
 * docs/licenses/bilibili-thread-ripper.txt. It behaves as the Dart does:
 * `TvRipperHostsTest` replays the same traces in test/fixtures/ripper_*.json,
 * which tool/generate_ripper_resolver_fixture.cjs records from upstream's
 * JavaScript.
 *
 * Pure JVM. Not thread-safe: the ripper service calls it from one thread.
 */

/** The process's clock in milliseconds, from 0 at first use, as Dart's Stopwatch. */
object TvRipperClock {
    private val origin = System.nanoTime()
    fun millis(): Long = (System.nanoTime() - origin) / 1_000_000
}

/**
 * An address as Dart's `Uri` keeps it: scheme and host in lower case, the
 * scheme's default port dropped, path, query and fragment as written. Two
 * addresses are equal when their parts are.
 */
data class TvRipperUrl(
    val scheme: String,
    val userInfo: String,
    val host: String,
    /** Null for the scheme's default port. */
    val port: Int?,
    val path: String,
    val query: String?,
    val fragment: String?,
) {
    val authority: String
        get() = buildString {
            if (userInfo.isNotEmpty()) append(userInfo).append('@')
            append(host)
            if (port != null) append(':').append(port)
        }

    override fun toString() = buildString {
        append(scheme).append("://").append(authority).append(path)
        if (query != null) append('?').append(query)
        if (fragment != null) append('#').append(fragment)
    }

    /** This address on [host] and [port], as Dart's `replace(host:, port:)`. */
    fun on(host: String, port: Int?) = copy(host = host, port = normalPort(scheme, port))

    /**
     * The query's parameters, decoded, the last value of a repeated name
     * winning, as Dart's `queryParameters`; null when one is badly encoded.
     */
    fun queryParameters(): Map<String, String>? {
        val text = query ?: return emptyMap()
        val map = LinkedHashMap<String, String>()
        try {
            for (element in text.split('&')) {
                val index = element.indexOf('=')
                if (index == -1) {
                    if (element.isNotEmpty()) map[decode(element)] = ""
                } else if (index != 0) {
                    map[decode(element.substring(0, index))] = decode(element.substring(index + 1))
                }
            }
        } catch (_: IllegalArgumentException) {
            return null
        }
        return map
    }

    companion object {
        private val SCHEME = Regex("""[a-z][a-z\d+.\-]*""")

        private fun decode(text: String): String = URLDecoder.decode(text, "UTF-8")

        private fun normalPort(scheme: String, port: Int?): Int? = when {
            port == null -> null
            scheme == "https" && port == 443 -> null
            scheme == "http" && port == 80 -> null
            else -> port
        }

        /** [text] as an absolute address with an authority, or null. */
        fun parse(text: String): TvRipperUrl? {
            val schemeEnd = text.indexOf("://")
            if (schemeEnd <= 0) return null
            val scheme = text.substring(0, schemeEnd).lowercase()
            if (!SCHEME.matches(scheme)) return null
            val rest = text.substring(schemeEnd + 3)
            var end = rest.indexOfFirst { it == '/' || it == '?' || it == '#' }
            if (end == -1) end = rest.length
            val authority = rest.substring(0, end)
            var tail = rest.substring(end)
            var fragment: String? = null
            tail.indexOf('#').takeIf { it >= 0 }?.let {
                fragment = tail.substring(it + 1)
                tail = tail.substring(0, it)
            }
            var query: String? = null
            tail.indexOf('?').takeIf { it >= 0 }?.let {
                query = tail.substring(it + 1)
                tail = tail.substring(0, it)
            }
            val at = authority.lastIndexOf('@')
            val userInfo = if (at >= 0) authority.substring(0, at) else ""
            val hostPort = authority.substring(at + 1)
            val colon = if (hostPort.startsWith("[")) {
                hostPort.indexOf(']').let { if (it < 0) return null else hostPort.indexOf(':', it) }
            } else {
                hostPort.indexOf(':')
            }
            val host = (if (colon >= 0) hostPort.substring(0, colon) else hostPort).lowercase()
            val portText = if (colon >= 0) hostPort.substring(colon + 1) else ""
            val port = when {
                portText.isEmpty() -> null
                portText.all { it in '0'..'9' } -> portText.toIntOrNull() ?: return null
                else -> return null
            }
            return TvRipperUrl(scheme, userInfo, host, normalPort(scheme, port), tail, query, fragment)
        }
    }
}

/** Which addresses the ripper takes, and the other nodes it may fetch them from. */
object TvRipperHosts {
    val mainlandHosts = listOf(
        "upos-sz-mirrorali.bilivideo.com",
        "upos-sz-mirrorhw.bilivideo.com",
        "upos-sz-mirrorbos.bilivideo.com",
        "upos-sz-mirror08c.bilivideo.com",
        "upos-sz-mirrorbd.bilivideo.com",
        "upos-sz-mirror14b.bilivideo.com",
        "upos-sz-estgoss.bilivideo.com",
        "upos-sz-mirrorcos.bilivideo.com",
        "upos-sz-mirrorcoso1.bilivideo.com",
    )
    val overseasHosts = listOf(
        "upos-sz-mirrorcosov.bilivideo.com",
        "upos-sz-mirroraliov.bilivideo.com",
        "cn-hk-eq-01-01.bilivideo.com",
        "cn-hk-eq-01-03.bilivideo.com",
    )

    // `\z` where the Dart has `$`: Java's `$` also matches before a final
    // line break, and Dart's doesn't.
    private val HOSTS = Regex(
        """(^|\.)(bilivideo\.(com|cn|net)|akamaized\.net|szbdyd\.com|hdslb\.com|xycdn\.com|mountaintoys\.cn|nexusedgeio\.com|ahdohpiechei\.com)\z""",
    )
    private val MEDIA = Regex("""\.(m4s|mp4|flv)\z""", RegexOption.IGNORE_CASE)
    private val LABELS = Regex("""[a-z\d](?:[a-z\d-]*[a-z\d])?(?:\.[a-z\d](?:[a-z\d-]*[a-z\d])?)+""")
    private val RELAY_HOST = Regex("""(^|\.)mcdn\.""", RegexOption.IGNORE_CASE)

    fun supports(url: TvRipperUrl) =
        url.scheme == "https" && HOSTS.containsMatchIn(url.host) && MEDIA.containsMatchIn(url.path)

    /** A custom node as the user typed it, as a host the ripper may use, or null. */
    fun normalizeHost(value: String): String? {
        val text = value.trim().lowercase()
        if (text.isEmpty() || text.length > 253) return null
        val host = TvRipperUrl.parse(if (text.contains("://")) text else "https://$text")?.host ?: ""
        return if (LABELS.matches(host) && HOSTS.containsMatchIn(host)) host else null
    }

    /**
     * A P2P or edge-cache relay (an mcdn node, or the mountaintoys.cn caches
     * beside them) wraps the file in its own path and signature. Its address
     * works only on relays: every ordinary node refuses it with HTTP 403.
     */
    fun isRelay(url: TvRipperUrl): Boolean {
        if (RELAY_HOST.containsMatchIn(url.host) || url.path.lowercase().startsWith("/v1/resource/")) {
            return true
        }
        return url.queryParameters()?.get("os")?.lowercase() == "mcdn"
    }

    /** The play API's addresses for a track, and the same file on the region's other nodes. */
    fun candidates(
        urls: Iterable<String>,
        overseas: Boolean,
        customHosts: List<String> = emptyList(),
    ): List<TvRipperUrl> {
        val originals = urls.mapNotNull(TvRipperUrl::parse).filter(::supports).distinct()
        // Only ordinary addresses are moved to the other nodes: a relay
        // address signed for another node is refused there.
        val ordinary = originals.filterNot(::isRelay)
        val donors = ordinary.filterNot { it.host.endsWith(".akamaized.net") }
        val custom = customHosts.mapNotNull(::normalizeHost).distinct().take(32)
        val hosts = when {
            custom.isNotEmpty() -> custom
            overseas -> overseasHosts
            else -> mainlandHosts
        }
        val result = LinkedHashSet<TvRipperUrl>()
        originals.filterTo(result) {
            when {
                custom.isNotEmpty() -> it.host in custom
                overseas -> it.host !in mainlandHosts
                else -> it.host in mainlandHosts
            }
        }
        for (host in hosts) {
            for (donor in if (donors.isEmpty()) ordinary else donors.take(1)) {
                result.add(donor.on(host, 443))
            }
        }
        // Bilibili sometimes hands a track out only through relays. No other
        // node can serve it then, so the relays are used whatever the mode.
        if (ordinary.isEmpty()) result.addAll(originals)
        return result.toList()
    }
}

/**
 * Cross-open memory of how long each node (by `authority`) takes to answer,
 * kept for [TTL_MS] (~10 minutes) or until [clear] on a network change (M27.11).
 * Not thread-safe: called from the ripper's loop thread.
 */
class TvRipperNodeTimings(
    private val ttlMs: Long = TTL_MS,
    private val now: () -> Long = TvRipperClock::millis,
) {
    private class Entry(val ms: Double, val updatedAt: Long)

    private val entries = HashMap<String, Entry>()

    /** Records an answer (or silent wait) of [ms] for [authority] with the resolver's EMA. */
    fun record(authority: String, ms: Long): Double {
        val currentTime = now()
        val old = entries[authority]?.takeIf { currentTime - it.updatedAt < ttlMs }?.ms
        val value = if (old == null) ms.toDouble() else old * .6 + ms * .4
        entries[authority] = Entry(value, currentTime)
        return value
    }

    /** The remembered answer time (ms) for [authority], or null if missing or expired. */
    fun get(authority: String): Double? {
        val entry = entries[authority] ?: return null
        if (now() - entry.updatedAt >= ttlMs) {
            entries.remove(authority)
            return null
        }
        return entry.ms
    }

    fun clear() {
        entries.clear()
    }

    companion object {
        const val TTL_MS = 10 * 60_000L
    }
}

/** One track's candidates: their health, speeds, and the orders to try them in. */
class TvRipperResolver(
    val urls: List<TvRipperUrl>,
    val bans: TvRipperBans = TvRipperBans(),
    val overseas: Boolean = true,
    originals: List<TvRipperUrl>? = null,
    private val now: () -> Long = TvRipperClock::millis,
    private val nodeTimings: TvRipperNodeTimings? = null,
) {
    val originals: List<TvRipperUrl> = originals ?: urls

    private class Health {
        var failures = 0
        var blockedUntil = Long.MIN_VALUE
    }

    private class Measurement {
        var bps = 0.0
        var succeeded = false
        var measuredAt: Long? = null
    }

    private val health = HashMap<TvRipperUrl, Health>()

    // How long each node takes to answer (ms), its silent waits counted
    // too, by host and port (M18.3).
    private val heads = HashMap<String, Double>()

    // The requests sent to each node and not answered yet, with when each
    // was sent.
    private val asking = HashMap<String, HashMap<Any, Long>>()
    private val routes = HashMap<String, Measurement>()
    private var cursor = 0
    private var rangeCount = 0
    private var rangeCursor = 0

    private fun route(url: TvRipperUrl) = url.authority + url.path

    /** Bytes a second, while measured in the last 90 s; a new signature keeps it. */
    fun speed(url: TvRipperUrl): Double {
        val measurement = routes[route(url)] ?: return 0.0
        val at = measurement.measuredAt ?: return 0.0
        return if (now() - at < 90_000) measurement.bps else 0.0
    }

    private fun unbanned(list: List<TvRipperUrl>): List<TvRipperUrl> {
        val allowed = list.filter(bans::allows)
        return allowed.ifEmpty { list.toList() }
    }

    private fun available(url: TvRipperUrl): Boolean = (health[url]?.blockedUntil ?: Long.MIN_VALUE) <= now()

    fun ordered(pieceIndex: Int = 0): List<TvRipperUrl> {
        val candidates = unbanned(urls)
        val available = candidates.filter(::available)
        val pool = available.ifEmpty { candidates }
        if (pool.isEmpty()) return pool
        val offset = (cursor + pieceIndex) % pool.size
        cursor = (cursor + 1) % pool.size
        return pool.drop(offset) + pool.take(offset)
    }

    fun rescueCandidates(): List<TvRipperUrl> =
        unbanned(urls).filter(::available).sortedWith { a, b ->
            val ah = routes[route(a)]
            val bh = routes[route(b)]
            val successful = (if (bh?.succeeded == true) 1 else 0) - (if (ah?.succeeded == true) 1 else 0)
            if (successful != 0) return@sortedWith successful
            val bySpeed = (bh?.bps ?: 0.0).compareTo(ah?.bps ?: 0.0)
            if (bySpeed != 0) bySpeed else urls.indexOf(a).compareTo(urls.indexOf(b))
        }

    /**
     * Warm-up order: known-fast nodes first, then unmeasured nodes, then
     * known-slow ones above [slowMs] (M27.11).
     */
    fun warmCandidates(slowMs: Double = 1_500.0): List<TvRipperUrl> {
        val pool = rescueCandidates()
        if (pool.size < 2) return pool
        val positions = HashMap<TvRipperUrl, Int>(pool.size)
        pool.forEachIndexed { index, url -> positions[url] = index }
        return pool.sortedWith(
            compareBy<TvRipperUrl> { url ->
                val ms = recordedAnswerMs(url)
                when {
                    ms == null -> 1
                    ms <= slowMs -> 0
                    else -> 2
                }
            }.thenBy { url ->
                recordedAnswerMs(url) ?: 0.0
            }.thenBy { url ->
                positions.getValue(url)
            },
        )
    }

    fun rangeCandidates(): List<TvRipperUrl> {
        val pool = rescueCandidates()
        if (pool.isEmpty()) return unbanned(urls)
        val width = if (rangeCount == 0) pool.size else min(pool.size, 6)
        val opening = if (overseas) 4 else 1
        val selected: MutableList<TvRipperUrl>
        if (rangeCount < opening) {
            selected = pool.take(width).toMutableList()
            rangeCursor = width % pool.size
        } else {
            val measured = pool.filter { speed(it) > 0 }
            val rest = pool.filter { speed(it) == 0.0 }
            val places = min(rest.size, max(1, width - measured.size))
            val explore = List(places) { rest[(rangeCursor + it) % rest.size] }
            rangeCursor = (rangeCursor + places) % pool.size
            selected = (measured.take(width - explore.size) + explore).toMutableList()
            for (url in pool) {
                if (selected.size >= min(3, pool.size)) break
                if (url !in selected) selected.add(url)
            }
        }
        rangeCount++
        return selected
    }

    /**
     * The node whose copy of the track's probe, the first bytes the player
     * read, answered first. It's often the play API's own node, which
     * [urls] leave out unless it's one of the mode's mirrors.
     */
    var opener: TvRipperUrl? = null

    /**
     * [rangeCandidates], led by [opener] when it's a node they leave out and
     * it isn't banned or resting. A start then races the opener with the
     * mirrors and spreads its pieces over it by speed, as a start from byte
     * 0 already did through the probe. From `<physical-tv>` the play API's
     * `mirrorakam` answered a new connection in about 0.24 s, the mirrors in
     * about 1 s (M18.3).
     */
    fun startCandidates(): List<TvRipperUrl> {
        val nodes = rangeCandidates()
        val first = opener?.takeIf { it !in urls && bans.allows(it) && available(it) } ?: return nodes
        return listOf(first) + nodes
    }

    /**
     * The candidates on nodes not banned as broken, or all of them when
     * every node is: a link that all of these refuse is dead (M23.1).
     */
    fun usable(): List<TvRipperUrl> = urls.filter(bans::allowsNode).ifEmpty { urls }

    fun startupCandidates(): List<TvRipperUrl> =
        unbanned(LinkedHashSet(originals + urls).toList()).filter(::available).take(8)

    fun pieceCandidates(preferred: List<TvRipperUrl>, index: Int, round: Int): List<TvRipperUrl> {
        val offset = if (preferred.isEmpty()) 0 else round % preferred.size
        val rotated = preferred.drop(offset) + preferred.take(offset)
        val rescue = rescueCandidates().filter { it !in rotated }
        val rest = rotated.drop(1) + rescue
        // Upstream's JavaScript sort keeps ties in their order.
        val positions = HashMap<TvRipperUrl, Int>()
        rest.forEachIndexed { i, url -> positions[url] = i }
        val sorted = rest.sortedWith { a, b ->
            val bySpeed = speed(b).compareTo(speed(a))
            if (bySpeed != 0) bySpeed else positions.getValue(a).compareTo(positions.getValue(b))
        }
        val result = LinkedHashSet<TvRipperUrl>()
        if (rotated.isNotEmpty()) result.add(rotated.first())
        result.addAll(sorted)
        result.addAll(ordered(index))
        return result.toList()
    }

    /** A piece of [bytes] arrived from [url] in [elapsedMicros]; under 48 KB it isn't timed. */
    fun success(url: TvRipperUrl, bytes: Long, elapsedMicros: Long) {
        recordSuccess(url, if (bytes >= 48 * 1024) bytes * 1_000_000.0 / max(1L, elapsedMicros) else 0.0)
    }

    fun recordSuccess(url: TvRipperUrl, bps: Double) {
        bans.success(url)
        health[url] = Health()
        routes.getOrPut(route(url), ::Measurement).succeeded = true
        sample(url, bps)
    }

    fun sample(url: TvRipperUrl, bps: Double) {
        if (bps <= 0) return
        val route = routes.getOrPut(route(url), ::Measurement)
        route.bps = if (route.bps == 0.0) bps else route.bps * .65 + bps * .35
        route.measuredAt = now()
    }

    fun failure(url: TvRipperUrl, status: Int = 0, received: Long = 0) {
        bans.failure(url, status, received)
        avoid(url)
    }

    /**
     * A copy that sent nothing for a while and lost its piece to another
     * copy: its node is avoided as after a failure, but not banned (M18.3).
     */
    fun silent(url: TvRipperUrl, ms: Long) {
        answered(url, ms)
        avoid(url)
    }

    /**
     * Rests [url] without banning it or changing its recorded answer time:
     * a cached DNS failure hits in under a millisecond and must not look fast (M27.11).
     */
    fun rest(url: TvRipperUrl) {
        avoid(url)
    }

    /** A copy on [url] answered after [ms], or stayed silent for [ms]. */
    fun answered(url: TvRipperUrl, ms: Long) {
        val shared = nodeTimings
        if (shared != null) {
            shared.record(url.authority, ms)
        } else {
            val old = heads[url.authority]
            heads[url.authority] = if (old == null) ms.toDouble() else old * .6 + ms * .4
        }
    }

    private fun recordedAnswerMs(url: TvRipperUrl): Double? =
        if (nodeTimings != null) nodeTimings.get(url.authority) else heads[url.authority]

    /** [request] went to [url]; [settled] once it answers or ends. */
    fun asked(url: TvRipperUrl, request: Any) {
        asking.getOrPut(url.authority, ::HashMap)[request] = now()
    }

    fun settled(url: TvRipperUrl, request: Any) {
        val requests = asking[url.authority] ?: return
        requests.remove(request)
        if (requests.isEmpty()) asking.remove(url.authority)
    }

    /** How long the node's oldest unanswered request has waited (ms). */
    fun waitingMs(url: TvRipperUrl): Long {
        val oldest = asking[url.authority]?.values?.minOrNull() ?: return 0
        return now() - oldest
    }

    /**
     * The node's usual wait for an answer (ms), or [unknown] before its
     * first; at least as long as a request of its own has waited. Mirrors
     * whose warm-ups had waited 2.3–3.9 s without an answer counted as the
     * session's average, ahead of the play API's node, and a start's
     * copies went to them and stalled in three of 34 starts (M18.3's
     * eighth check).
     */
    fun answerMs(url: TvRipperUrl, unknown: Double): Double =
        max(recordedAnswerMs(url) ?: unknown, waitingMs(url).toDouble())

    private fun avoid(url: TvRipperUrl) {
        val old = health.getOrPut(url, ::Health)
        old.failures++
        old.blockedUntil = now() + 3000L * (1 shl old.failures.coerceIn(1, 4))
    }
}

/** Upstream's smooth weighted round-robin, with per-track exploration slots. */
class TvRipperAssignments {
    private class Trials {
        var waited = 0
        var cursor = 0
    }

    private var turn = 0
    private val trials = WeakHashMap<TvRipperResolver, Trials>()

    fun assign(urls: List<TvRipperUrl>, resolver: TvRipperResolver, count: Int): List<TvRipperUrl> {
        if (urls.isEmpty() || count <= 0) return emptyList()
        if (urls.size == 1) return List(count) { urls[0] }
        val turn = this.turn
        this.turn = (this.turn + 1) % 4096
        // One reading of each speed, so none expires halfway through.
        val speeds = HashMap<TvRipperUrl, Double>()
        for (url in urls) speeds[url] = resolver.speed(url)
        fun speed(url: TvRipperUrl) = speeds.getValue(url)
        val top = urls.maxOf(::speed)
        if (top == 0.0) return List(count) { urls[(it + turn) % urls.size] }
        val kept = urls.filter { speed(it) == 0.0 || speed(it) >= top / 12 }
        val unknown = kept.filter { speed(it) == 0.0 }
        var trialCount = min(unknown.size * 2, count / 4)
        val state = trials.getOrPut(resolver, ::Trials)
        if (trialCount == 0 && unknown.isNotEmpty() && count >= 2) {
            if (++state.waited >= 4) trialCount = 1
        }
        if (trialCount > 0) state.waited = 0
        val known = kept.filter { speed(it) > 0 }
        val weights = known.map { max(speed(it), top * .05) }
        val total = weights.sum()
        val credit = DoubleArray(known.size)
        val order = List(known.size) { (it + turn) % known.size }
        val result = ArrayList<TvRipperUrl>(count)
        repeat(count - trialCount) {
            var best = order.first()
            for (index in order) {
                credit[index] += weights[index]
                if (credit[index] > credit[best]) best = index
            }
            credit[best] -= total
            result.add(known[best])
        }
        repeat(trialCount) { result.add(unknown[(it + state.cursor) % unknown.size]) }
        state.cursor = (state.cursor + trialCount) % 4096
        return result
    }
}

/**
 * Upstream's per-video empty-response policy tells a refused signed address
 * from a broken node by the deliveries that worked on either side.
 */
class TvRipperBans {
    private data class Reply(val node: String, val address: String, val refused: Boolean)

    private val emptyReplies = LinkedHashMap<Reply, Int>()
    private val goodNodes = HashSet<String>()
    private val goodAddresses = HashSet<String>()
    private var banned: Set<String> = emptySet()

    private fun address(url: TvRipperUrl) = "${url.path}?${url.query ?: ""}"

    fun failure(url: TvRipperUrl, status: Int = 0, received: Long = 0) {
        if (received > 0) return
        val key = Reply(url.host, address(url), status in 400..499)
        emptyReplies[key] = (emptyReplies[key] ?: 0) + 1
        judge()
    }

    fun success(url: TvRipperUrl) {
        goodNodes.add(url.host)
        goodAddresses.add(address(url))
        // A later success clears non-refusal strikes for this node, while
        // keeping refusal strikes as before; differs from upstream on purpose (M27.11).
        if (emptyReplies.isNotEmpty()) {
            emptyReplies.keys.removeAll { !it.refused && it.node == url.host }
        }
        judge()
    }

    private fun judge() {
        val strikes = LinkedHashMap<String, Int>()
        for ((reply, count) in emptyReplies) {
            val key = when {
                !reply.refused -> "node:${reply.node}"
                reply.node in goodNodes ->
                    if (reply.address in goodAddresses) {
                        "pair:${reply.node} ${reply.address}"
                    } else {
                        "address:${reply.address}"
                    }
                reply.address in goodAddresses -> "node:${reply.node}"
                else -> continue
            }
            strikes[key] = (strikes[key] ?: 0) + count
        }
        banned = strikes.filterValues { it >= 2 }.keys.toSet()
    }

    fun allowsNode(url: TvRipperUrl) = banned.isEmpty() || "node:${url.host}" !in banned

    fun allows(url: TvRipperUrl): Boolean {
        if (banned.isEmpty()) return true
        if ("node:${url.host}" in banned) return false
        val addr = address(url)
        return "address:$addr" !in banned && "pair:${url.host} $addr" !in banned
    }
}
