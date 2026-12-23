package com.example.piliplus.tv.exo

import android.content.Context
import android.content.ContextWrapper
import android.net.FakeUri
import android.net.Uri
import android.os.Handler
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.Player
import androidx.media3.common.TrackGroup
import androidx.media3.common.Tracks
import androidx.media3.common.util.ConditionVariable
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.TransferListener
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.analytics.PlayerId
import androidx.media3.exoplayer.source.BundledExtractorsAdapter
import androidx.media3.exoplayer.source.ProgressiveMediaExtractor
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorInput
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import com.example.piliplus.tv.ripper.KeepAliveCdn
import com.example.piliplus.tv.ripper.TvRipperBridge
import com.example.piliplus.tv.ripper.TvRipperProxy
import com.example.piliplus.tv.ripper.TvRipperProxyTest
import com.example.piliplus.tv.ripper.TvRipperThreads
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.io.BufferedInputStream
import java.io.IOException
import java.io.InputStream
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Proxy
import java.net.Socket
import java.net.URI
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.FutureTask
import java.util.concurrent.TimeUnit

/**
 * `M27.18`: a rapid or held seek that reaches 0:00 (or the end) goes on
 * seeking to the same millisecond, and that stopped playback on
 * `<physical-tv>`. Here the app's own engine and thread ripper run with the
 * loader Media3 ships, from a seek to the byte its parser starts at. The fix
 * has two parts: no cut for a seek on which Media3 keeps its load
 * ([TvExoRules]), and a retry at the byte that was asked for
 * ([TvExoSeekRetry]).
 *
 * What is pretended: the CDN, the player's socket, the player itself (it only
 * answers what the engine asks and reports each seek, as ExoPlayer does even
 * for one it then ignores), and the MP4 parser, which only says where it was
 * started. So the parse error that ends playback isn't here: it is what a
 * real parser makes of the middle of the video's data.
 */
class TvExoSeekRetryTest {
    private val cdn = KeepAliveCdn(ByteArray(4 shl 20) { (it * 37 % 251).toByte() }, headMs = 300)
    private val proxy = TvRipperProxy(4, userAgent = "test", warmUp = false)

    /** What the player asked the ripper, what came back, and where the parser started. */
    private val events = CopyOnWriteArrayList<String>()

    /** Where the player is, in ms. */
    @Volatile private var position = 8_000L

    @Before
    fun setUp() {
        runBlocking { proxy.start() }
        bridgeHas(proxy)
    }

    @After
    fun tearDown() {
        bridgeHas(null)
        proxy.close()
        cdn.close()
    }

    @Test
    fun oneSeekToTheEdgeStartsTheParserThere() {
        assertEquals(PLAYS, seekToTheEdge(presses = 1))
    }

    // Without the rule: the engine has the ripper cut the live request.
    @Test
    fun aRepeatedSeekToTheEdgeStartsTheParserThereToo() {
        assertEquals(PLAYS, seekToTheEdge(presses = 2))
    }

    // The same between two presses of a held key, when the video has played for
    // a moment: Media3 keeps the video's load, as the TV's log showed.
    @Test
    fun aSeekBackToTheEdgeAfterAMomentOfPlaybackStartsTheParserThereToo() {
        assertEquals(PLAYS, seekToTheEdge(presses = 2, playedMs = 42))
    }

    // Media3 gives a seek to its loads only once it knows the tracks: until
    // then the read of the index at byte 0 is wanted.
    @Test
    fun aSeekWhileTheVideoOpensLeavesTheReadOfItsIndexAlone() {
        val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
        val track = Track(url, live = false)
        val opening = track.load()
        track.parser.onRead = { _, _ -> opening.cancel(); Extractor.RESULT_CONTINUE }
        val engine = engine(Tracks.EMPTY)
        whenTheCdnIsAsked(from = 0, then = { engine.seek(18_000) }) { opening.runWithRetries() }
        assertEquals(listOf("asks for byte 0", "206", "parser starts at byte 0"), events.toList())
    }

    // Other seeks still have the ripper cut (M18.3). Here the request one
    // cuts is tried again, and without TvExoSeekRetry that asks for byte
    // 700000, where the load before the seek stopped.
    @Test
    fun aRequestCutRightAfterASeekIsTriedAgainAtItsByte() {
        assertEquals(
            listOf("asks for byte $EDGE", "closed before the head") + PLAYS,
            seekToTheEdge(presses = 2, stepMs = 1),
        )
    }

    // The load before the seek was cancelled as its parser asked for another
    // byte, the one way out on which Media3 never asks the adapter for its own.
    @Test
    fun anOpenThatFailsAfterACancelledParserSeekIsTriedAgainAtItsByte() {
        val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
        val track = Track(url, live = false)
        val playing = track.load()
        track.parser.onRead = { _, seek ->
            playing.cancel()
            seek.position = STOPPED_AT
            Extractor.RESULT_SEEK
        }
        playing.run()
        events.clear()

        val seeking = track.load().apply { setPosition(EDGE) }
        track.source.refuse = 1
        track.parser.onRead = { _, _ -> seeking.cancel(); Extractor.RESULT_CONTINUE }
        seeking.runWithRetries()
        assertEquals(listOf("asks for byte $EDGE", "502") + PLAYS, events.toList())
    }

    @Test
    fun aLoadThatBreaksOffGoesOnFromWhereItWas() {
        val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
        val track = Track(url, live = false)
        val load = track.load().apply { setPosition(EDGE) }
        track.parser.onRead = { at, _ ->
            if (at == EDGE + 3000) track.source.broken = true
            if (at == EDGE + 5000) load.cancel()
            Extractor.RESULT_CONTINUE
        }
        load.runWithRetries()
        // The parser isn't started again: it reads on.
        assertEquals(PLAYS + listOf("breaks off", "asks for byte ${EDGE + 3000}", "206"), events.toList())
    }

    @Test
    fun aLiveRoomKeepsMedia3sOwnRetry() {
        assertTrue(Track("", live = true).adapter is BundledExtractorsAdapter)
    }

    /**
     * Plays up to [STOPPED_AT], then seeks to 0:00 [presses] times, the later
     * ones before the ripper's answer, each [stepMs] after the last and with
     * the video [playedMs] further by then.
     */
    private fun seekToTheEdge(presses: Int, stepMs: Long = 0, playedMs: Long = 0): List<String> {
        val url = runBlocking { proxy.registerCandidates(listOf(cdn.endpoint("/v"))) }
        val track = Track(url, live = false)
        val playing = track.load()
        track.parser.onRead = { at, _ ->
            if (at >= STOPPED_AT) playing.cancel()
            Extractor.RESULT_CONTINUE
        }
        playing.run()
        events.clear()

        // The first press: ExoPlayer cancels that load and starts one at the
        // byte the video's index gives for 0:00.
        val engine = engine()
        engine.seek(0)
        val seeking = track.load().apply { setPosition(EDGE) }
        track.parser.onRead = { _, _ -> seeking.cancel(); Extractor.RESULT_CONTINUE }
        // The other presses: the ripper has asked the CDN and has no answer
        // yet. ExoPlayer is there already, so it starts no new load.
        val presser = {
            for (press in 1 until presses) {
                position += playedMs
                engine.seek(press * stepMs)
            }
        }
        whenTheCdnIsAsked(from = EDGE, then = presser) { seeking.runWithRetries() }
        return events.toList()
    }

    /**
     * Runs [load], and [then] beside it once the ripper asks for byte [from].
     * The load before may still have the ripper read ahead, so any other
     * request doesn't count.
     */
    private fun whenTheCdnIsAsked(from: Long, then: () -> Unit, load: () -> Unit) {
        val keys = FutureTask {
            while (cdn.requests.none { it.first == from }) Thread.sleep(1)
            then()
        }
        Thread(keys).apply { isDaemon = true }.start()
        load()
        // Too late here means that the ripper had the bytes and didn't ask.
        keys.get(5, TimeUnit.SECONDS)
    }

    /** The app's engine as an open video through the ripper leaves it, with a player that is always just after a seek. */
    private fun engine(tracks: Tracks = TRACKS): TvExoEngine {
        val context = object : ContextWrapper(null) {
            override fun getPackageName() = "test"
            override fun getApplicationContext(): Context = this
        }
        val main = Handler()
        val engine = TvExoEngine(context, main, TvExoCodecProbe(context, main)) { _, _ -> }
        val listener = field(engine, "listener") as Player.Listener
        val player = Proxy.newProxyInstance(javaClass.classLoader, arrayOf(ExoPlayer::class.java)) { _, method, args ->
            when (method.name) {
                "getPlaybackState" -> Player.STATE_BUFFERING
                "getTotalBufferedDuration" -> 0L
                "getCurrentTracks" -> tracks
                "seekTo" -> {
                    val from = position
                    position = args[0] as Long
                    listener.onPositionDiscontinuity(at(from), at(position), Player.DISCONTINUITY_REASON_SEEK)
                }
                else -> error("the engine asked the player for ${method.name}")
            }
        }
        setField(engine, "player", player)
        setField(engine, "usingRipper", true)
        return engine
    }

    private fun at(ms: Long) = Player.PositionInfo(null, 0, null, null, 0, ms, ms, C.INDEX_UNSET, C.INDEX_UNSET)

    /** Makes [proxy] the bridge's one session, as an open from Dart does. */
    private fun bridgeHas(proxy: TvRipperProxy?) = runBlocking(TvRipperThreads.loop) {
        @Suppress("UNCHECKED_CAST")
        val players = field(TvRipperBridge, "players") as HashMap<Int, Any>
        players.clear()
        if (proxy != null) {
            val type = Class.forName("${TvRipperBridge::class.java.name}\$Player")
            val player = type.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
            setField(player, "session", proxy)
            players[0] = player
        }
    }

    /** The player's side of the loopback: one GET, and an error if it closes before its head. */
    private inner class Loopback(private val url: String) : DataSource {
        private var socket: Socket? = null
        private var input: InputStream? = null

        /** How many of the next opens fail, as with a bad answer. */
        var refuse = 0

        /** The next read fails, once. */
        var broken = false

        override fun addTransferListener(transferListener: TransferListener) = Unit

        override fun open(dataSpec: DataSpec): Long {
            if (refuse > 0) {
                refuse--
                events.add("asks for byte ${dataSpec.position}")
                events.add("502")
                throw IOException("502")
            }
            val uri = URI(url)
            val socket = Socket(uri.host, uri.port).also { this.socket = it }
            socket.soTimeout = 10_000
            events.add("asks for byte ${dataSpec.position}")
            socket.getOutputStream().write(
                "GET ${uri.rawPath} HTTP/1.1\r\nHost: x\r\nRange: bytes=${dataSpec.position}-\r\n\r\n".toByteArray(),
            )
            val input = BufferedInputStream(socket.getInputStream()).also { this.input = it }
            val head = try {
                TvRipperProxyTest.readHead(input)
            } catch (e: IOException) {
                events.add("closed before the head")
                throw e
            }
            events.add(head.first().split(' ')[1])
            return head.first { it.startsWith("Content-Length:", ignoreCase = true) }.substringAfter(':').trim().toLong()
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            if (broken) {
                broken = false
                events.add("breaks off")
                throw IOException("broken off")
            }
            return input!!.read(buffer, offset, length)
        }

        override fun getUri(): Uri = FakeUri()

        override fun close() {
            socket?.close()
        }
    }

    /** Reads on and on, and says where it was started. */
    private inner class Parser : Extractor {
        /** Where the parser has got to, and what it answers Media3. */
        var onRead: (Long, PositionHolder) -> Int = { _, _ -> Extractor.RESULT_CONTINUE }

        override fun sniff(input: ExtractorInput) = true

        override fun init(output: ExtractorOutput) = Unit

        override fun read(input: ExtractorInput, seekPosition: PositionHolder): Int {
            input.skipFully(1000)
            return onRead(input.position, seekPosition)
        }

        override fun seek(position: Long, timeUs: Long) {
            events.add("parser starts at byte $position")
        }

        override fun release() = Unit
    }

    /** One track of a video, with the source and the adapter the engine has Media3 make for it. */
    private inner class Track(url: String, live: Boolean) {
        val source = Loopback(url)
        val parser = Parser()
        private val media = TvExoEngine.progressive({ source }, live) { arrayOf(parser) }
        private val data = (field(media, "dataSourceFactory") as DataSource.Factory).createDataSource()
        val adapter = (field(media, "progressiveMediaExtractorFactory") as ProgressiveMediaExtractor.Factory)
            .createProgressiveMediaExtractor(PlayerId.UNSET)
        private val period = period()

        fun load() = Load(period, data, adapter)
    }

    /** Media3's own load of a progressive stream, which its package keeps to itself. */
    private class Load(period: Any, source: DataSource, extractor: ProgressiveMediaExtractor) {
        private val type = Class.forName("$PERIOD\$ExtractingLoadable")
        private val load = type.declaredConstructors.single().apply { isAccessible = true }
            .newInstance(period, FakeUri(), source, extractor, ExtractorOutput.PLACEHOLDER, ConditionVariable().apply { open() })

        fun setPosition(byte: Long) {
            type.getDeclaredMethod("setLoadPosition", Long::class.java, Long::class.java)
                .apply { isAccessible = true }.invoke(load, byte, 0L)
        }

        fun cancel() = call("cancelLoad")

        fun run() = call("load")

        /** As Media3's `Loader` does: the same load again after a network error. */
        fun runWithRetries() {
            var tries = 0
            while (true) {
                try {
                    return run()
                } catch (e: IOException) {
                    if (++tries == MAX_TRIES) throw e
                }
            }
        }

        private fun call(name: String) {
            try {
                type.getDeclaredMethod(name).apply { isAccessible = true }.invoke(load)
            } catch (e: InvocationTargetException) {
                throw e.targetException
            }
        }
    }

    /** A Media3 period with only what a load reads of it: making a real one needs Android's main thread. */
    private fun period(): Any {
        val unsafe = Class.forName("sun.misc.Unsafe")
        val period = unsafe.getMethod("allocateInstance", Class::class.java).invoke(
            unsafe.getDeclaredField("theUnsafe").apply { isAccessible = true }.get(null),
            Class.forName(PERIOD),
        )!!
        setField(period, "handler", Handler())
        setField(period, "continueLoadingCheckIntervalBytes", Long.MAX_VALUE / 2)
        return period
    }

    private fun field(target: Any, name: String): Any? =
        target.javaClass.getDeclaredField(name).apply { isAccessible = true }.get(target)

    private fun setField(target: Any, name: String, value: Any?) =
        target.javaClass.getDeclaredField(name).apply { isAccessible = true }.set(target, value)

    private companion object {
        const val PERIOD = "androidx.media3.exoplayer.source.ProgressiveMediaPeriod"

        /** Where the video's index puts 0:00: right after itself. */
        const val EDGE = 1050L

        /** Where the load before the seek had got to. */
        const val STOPPED_AT = 700_000L
        const val MAX_TRIES = 4

        val TRACKS = Tracks(
            listOf(
                Tracks.Group(
                    TrackGroup(Format.Builder().build()), false, intArrayOf(C.FORMAT_HANDLED), booleanArrayOf(true),
                ),
            ),
        )
        val PLAYS = listOf("asks for byte $EDGE", "206", "parser starts at byte $EDGE")
    }
}
