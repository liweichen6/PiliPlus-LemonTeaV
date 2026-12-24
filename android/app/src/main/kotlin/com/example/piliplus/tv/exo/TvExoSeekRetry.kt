package com.example.piliplus.tv.exo

import android.net.Uri
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.DataReader
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.exoplayer.analytics.PlayerId
import androidx.media3.exoplayer.source.BundledExtractorsAdapter
import androidx.media3.exoplayer.source.ProgressiveMediaExtractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.ExtractorsFactory

/**
 * Makes Media3 1.11.1 try a failed open again at the byte it asked for
 * (`M27.18`). Its loader takes the retry's byte from the parser adapter,
 * which still counts the request before until the new one's answer reaches
 * it, so after a seek the parser was started in the middle of the video's
 * data. Here the adapter has no byte to give from each open until then, and
 * the loader keeps its own. Media3 1.12.0 does the same itself (its commit
 * `9cd61d9`), so this class goes when the app takes that version.
 *
 * It is both factories, since Media3 makes a track's source and then its
 * adapter in one call (`ProgressiveMediaSource.createPeriod`), always on the
 * playback thread.
 */
@OptIn(UnstableApi::class)
internal class TvExoSeekRetry(
    private val data: DataSource.Factory,
    private val extractors: ExtractorsFactory,
) : DataSource.Factory, ProgressiveMediaExtractor.Factory {
    private lateinit var made: Source

    override fun createDataSource(): DataSource = Source(data.createDataSource()).also { made = it }

    override fun createProgressiveMediaExtractor(playerId: PlayerId): ProgressiveMediaExtractor =
        Adapter(made, BundledExtractorsAdapter(extractors))

    private class Source(private val inner: DataSource) : DataSource by inner {
        /** Whether the parser has this request's answer. Only the track's one loader thread uses it. */
        var answered = false

        override fun open(dataSpec: DataSpec): Long {
            answered = false
            return inner.open(dataSpec)
        }

        // `by` leaves out what a Java interface has a default for.
        override fun getResponseHeaders(): Map<String, List<String>> = inner.responseHeaders
    }

    private class Adapter(
        private val source: Source,
        private val inner: ProgressiveMediaExtractor,
    ) : ProgressiveMediaExtractor by inner {
        override fun init(
            dataReader: DataReader,
            uri: Uri,
            responseHeaders: Map<String, List<String>>,
            position: Long,
            length: Long,
            output: ExtractorOutput,
        ) {
            inner.init(dataReader, uri, responseHeaders, position, length, output)
            source.answered = true
        }

        override fun getCurrentInputPosition(): Long =
            if (source.answered) inner.currentInputPosition else C.INDEX_UNSET.toLong()

        override fun getUnderlyingImplementationName(): String? = inner.underlyingImplementationName
    }
}
