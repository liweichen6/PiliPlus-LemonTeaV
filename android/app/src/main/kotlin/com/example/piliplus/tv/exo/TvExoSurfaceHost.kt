package com.example.piliplus.tv.exo

import android.app.Activity
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Handler
import android.util.Log
import android.view.Surface
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterSurfaceView

/**
 * The player's side of the layer's surfaces ([TvExoEngine]): what
 * [TvExoSurfaceHost] hands over as surfaces come and go.
 */
interface TvExoSurfaceSink {
    /** Whether a player exists now, for the log. */
    val hasPlayer: Boolean

    /** The player draws into [surface] from now on. */
    fun bind(surface: Surface)

    /**
     * [surface] is going. True when it was the one the player drew into;
     * [others] says whether another surface is left to take over.
     */
    fun lose(surface: Surface, others: Boolean): Boolean

    /** The activity went, and its layer with it: no surface at all. */
    fun drop()
}

/**
 * The layer under Flutter's view (M17.6, decision 7; split out of
 * [TvExoPlayer] in `M21.3`, `S5`). The route follows Hunter-Clipper/OpenIPTV
 * (GPL-3.0, commit 73ee38a): a `SurfaceView` behind Flutter's view, placed
 * at the rect Dart sends ([layerRect]), with Flutter's surface made
 * see-through while a player view is on screen ([setTransparent]). The
 * player outlives a lost surface; [sink] takes each surface.
 */
class TvExoSurfaceHost(
    activity: Activity,
    private val main: Handler,
    private val sink: TvExoSurfaceSink,
) {
    /**
     * The activity showing the engine. A re-created activity on the same
     * engine replaces it ([attach]), and the player carries on (`F6`, M19.6).
     */
    var activity: Activity = activity
        private set

    // Every live surface, newest last. Two exist for a moment on a route change.
    private val surfaces = ArrayList<Surface>()
    private var layer: SurfaceView? = null

    /** The layer's last rect and whether Flutter should be see-through, for [attach]. */
    private var lastRect: Map<*, *>? = null
    private var transparent = false

    // Flutter's surface turns opaque only once the layer is gone: an opaque
    // Flutter surface drops off the top, and for the hide delay the layer
    // (black once its decoder is released) drew over the page Back returned
    // to, as a black rectangle where the video was.
    private var opaquePending = false
    private val hideLayer = Runnable {
        layer?.visibility = View.GONE
        if (opaquePending) {
            opaquePending = false
            applyTransparent(false)
        }
    }

    private val surfaceCallback = object : SurfaceHolder.Callback {
        override fun surfaceCreated(holder: SurfaceHolder) {
            surfaces.add(holder.surface)
            sink.bind(holder.surface)
        }

        override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {}

        override fun surfaceDestroyed(holder: SurfaceHolder) {
            val surface = holder.surface
            surfaces.remove(surface)
            if (sink.lose(surface, others = surfaces.isNotEmpty())) {
                surfaces.lastOrNull()?.let(sink::bind)
            }
            Log.i(TAG, "surfaceDestroyed left=${surfaces.size} surface=${TvExoRules.surfaceId(surface)}")
        }
    }

    /**
     * The `SurfaceView` under Flutter's view, at the rect in pixels; null lets
     * it go. `lw` and `lh`, when sent, are the hole's own size before a
     * transform such as a pinch zoom (`M20.7`): the view keeps that layout
     * size, so its surface isn't resized, and a scale and a translation put
     * it at the rect ([TvExoLayerPlace]). A view's transform moves a
     * `SurfaceView`'s surface in step with the frame since Android 7, with no
     * layout pass. A move alone is a translation too, so a route's slide
     * doesn't lay out each frame.
     */
    fun layerRect(rect: Map<*, *>?) {
        main.removeCallbacks(hideLayer)
        lastRect = rect
        if (rect == null) {
            // A route change sends null and then a new rect, so wait a moment.
            main.postDelayed(hideLayer, HIDE_DELAY_MS)
            return
        }
        val content = activity.findViewById<ViewGroup>(android.R.id.content)
        val view = layer ?: SurfaceView(activity).also {
            // D-pad focus stays in Flutter.
            it.isFocusable = false
            it.isFocusableInTouchMode = false
            it.holder.addCallback(surfaceCallback)
            layer = it
            content.addView(it, 0, FrameLayout.LayoutParams(1, 1))
        }
        when (val place = TvExoLayerPlace.of(rect, transforms = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N)) {
            is TvExoLayerPlace.Margins -> {
                view.layoutParams = FrameLayout.LayoutParams(place.width, place.height).apply {
                    leftMargin = place.left
                    topMargin = place.top
                }
            }
            is TvExoLayerPlace.Transform -> {
                val params = view.layoutParams as? FrameLayout.LayoutParams
                if (params == null || params.width != place.layoutWidth || params.height != place.layoutHeight ||
                    params.leftMargin != 0 || params.topMargin != 0
                ) {
                    view.layoutParams = FrameLayout.LayoutParams(place.layoutWidth, place.layoutHeight)
                }
                view.pivotX = 0f
                view.pivotY = 0f
                view.translationX = place.translationX
                view.translationY = place.translationY
                view.scaleX = place.scaleX
                view.scaleY = place.scaleY
            }
        }
        view.visibility = View.VISIBLE
    }

    /**
     * Makes Flutter's own surface see-through, or opaque again, while the app
     * runs. Opaque waits while the layer is still shown (its hide is delayed,
     * see [layerRect]), and a new player view in that time cancels it.
     */
    fun setTransparent(on: Boolean): Boolean {
        transparent = on
        if (!on && layer?.visibility == View.VISIBLE) {
            opaquePending = true
            // Dart sends the null rect first; make sure the hide is coming.
            main.removeCallbacks(hideLayer)
            main.postDelayed(hideLayer, HIDE_DELAY_MS)
            return true
        }
        opaquePending = false
        return applyTransparent(on)
    }

    private fun applyTransparent(on: Boolean): Boolean {
        val content = activity.findViewById<ViewGroup>(android.R.id.content)
        val flutter = findFlutterSurface(content) ?: return false
        flutter.holder.setFormat(if (on) PixelFormat.TRANSPARENT else PixelFormat.OPAQUE)
        flutter.setZOrderOnTop(on)
        behindHole(content, on)
        return true
    }

    /** The content view's own background, kept while [behindHole] is black. */
    private var contentBackground: Drawable? = null
    private var blackBehind = false

    /**
     * Black behind Flutter's see-through surface while a player view is
     * mounted (`M20.8`). Where the hole is but the layer isn't yet, as when
     * a pinch zoom or a route's slide moves the hole a frame ahead of the
     * layer, the window shows through: the theme's background, white on a
     * phone in light mode (the user, 2026-12-06). Black there reads as the
     * video's own edge. Flutter's UI covers everything outside the hole, so
     * nothing else changes.
     */
    private fun behindHole(content: ViewGroup, on: Boolean) {
        if (on == blackBehind) return
        if (on) {
            contentBackground = content.background
            content.background = ColorDrawable(Color.BLACK)
        } else {
            content.background = contentBackground
            contentBackground = null
        }
        blackBehind = on
    }

    private fun findFlutterSurface(view: View): FlutterSurfaceView? {
        if (view is FlutterSurfaceView) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                findFlutterSurface(view.getChildAt(i))?.let { return it }
            }
        }
        return null
    }

    /**
     * A new activity on this engine (`F6`, M19.6). `MainActivity` runs on
     * audio_service's cached engine, so Dart and the player outlive a
     * re-created activity (a configuration change, or 不保留活动). The old
     * activity's layer went with it, and Dart, which already sent its rect,
     * won't send it again: the layer comes back at the last rect, and
     * Flutter's new surface is made see-through again, once the new
     * activity has its views.
     */
    fun attach(newActivity: Activity) {
        if (newActivity === activity) return
        Log.i(TAG, "attach: activity re-created, player=${sink.hasPlayer} rect=${lastRect != null}")
        main.removeCallbacks(hideLayer)
        layer?.let { old ->
            old.holder.removeCallback(surfaceCallback)
            (old.parent as? ViewGroup)?.removeView(old)
        }
        layer = null
        sink.drop()
        surfaces.clear()
        opaquePending = false
        // The new activity's content view has its own background.
        blackBehind = false
        contentBackground = null
        activity = newActivity
        main.post {
            if (activity !== newActivity) return@post
            lastRect?.let(::layerRect)
            if (transparent) applyTransparent(true)
        }
    }

    companion object {
        // One tag for the whole bridge, which the log tools read.
        private const val TAG = "TvExoPlayer"
        private const val HIDE_DELAY_MS = 500L
    }
}

/**
 * Where the layer goes for a rect from Dart ([TvExoSurfaceHost.layerRect],
 * `M20.7`): plain numbers, apart from Android's views, so the JVM tests
 * reach it. The rect is `l`, `t`, `w` and `h` in pixels, with `lw` and `lh`
 * for the hole's own size before a transform such as a pinch zoom.
 */
object TvExoLayerPlace {
    sealed interface Place

    /** Laid out at the rect: before Android 7, or with no size to lay out. */
    data class Margins(val left: Int, val top: Int, val width: Int, val height: Int) : Place

    /** Laid out at the hole's own size, then scaled and moved to the rect. */
    data class Transform(
        val layoutWidth: Int,
        val layoutHeight: Int,
        val translationX: Float,
        val translationY: Float,
        val scaleX: Float,
        val scaleY: Float,
    ) : Place

    /** [transforms] is whether a view's transform moves its surface (Android 7 and up). */
    fun of(rect: Map<*, *>, transforms: Boolean): Place {
        val left = (rect["l"] as Number).toInt()
        val top = (rect["t"] as Number).toInt()
        val width = (rect["w"] as Number).toInt()
        val height = (rect["h"] as Number).toInt()
        val layoutWidth = (rect["lw"] as? Number)?.toInt() ?: width
        val layoutHeight = (rect["lh"] as? Number)?.toInt() ?: height
        if (!transforms || layoutWidth <= 0 || layoutHeight <= 0) {
            return Margins(left, top, width, height)
        }
        return Transform(
            layoutWidth,
            layoutHeight,
            left.toFloat(),
            top.toFloat(),
            width.toFloat() / layoutWidth,
            height.toFloat() / layoutHeight,
        )
    }
}
