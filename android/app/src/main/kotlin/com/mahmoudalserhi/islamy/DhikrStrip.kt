package com.mahmoudalserhi.islamy

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.TextUtils
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.view.animation.OvershootInterpolator
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.min

/**
 * The branded dhikr strip: slides in under the status bar over any app, counts
 * down along a gold line, then leaves. A tap or an upward or sideways swipe
 * dismisses it early.
 */
internal class DhikrStrip(private val context: Context) {
    companion object {
        private const val GREEN = 0xFF176B56.toInt()
        private const val DEEP_GREEN = 0xFF0D4A3A.toInt()
        private const val GOLD = 0xFFE2BE7C.toInt()
    }

    private val handler = Handler(Looper.getMainLooper())
    private val windows = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val density = context.resources.displayMetrics.density
    private var window: View? = null

    private fun dp(value: Number) = (value.toFloat() * density).toInt()

    fun show(text: String, seconds: Int) {
        if (text.isBlank() || (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(context))) return
        remove()
        val card = card(text, seconds)
        // The frame leaves room for the shadow and the slide.
        val frame = FrameLayout(context).apply {
            clipToPadding = false
            clipChildren = false
            setPadding(dp(12), dp(6), dp(12), dp(18))
            addView(card, FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT))
        }
        val screen = context.resources.displayMetrics.widthPixels
        val params = WindowManager.LayoutParams(
            min(screen, dp(520)), WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(4)
        }
        try {
            windows.addView(frame, params)
        } catch (_: Exception) {
            // The permission can be withdrawn between the check and here.
            return
        }
        window = frame
        card.alpha = 0f
        card.translationY = -dp(90).toFloat()
        card.animate().alpha(1f).translationY(0f).setDuration(460)
            .setInterpolator(OvershootInterpolator(0.9f)).start()
        handler.postDelayed({ leave(frame, card) }, seconds * 1000L)
    }

    private fun leave(frame: View, card: View) {
        if (window !== frame) return
        card.animate().alpha(0f).translationY(-dp(90).toFloat()).setDuration(280)
            .setInterpolator(LinearInterpolator())
            .withEndAction { if (window === frame) remove() }.start()
    }

    fun remove() {
        handler.removeCallbacksAndMessages(null)
        window?.let {
            try { windows.removeViewImmediate(it) } catch (_: IllegalArgumentException) { }
        }
        window = null
    }

    // Read once, so later strips appear without touching the disk.
    private val amiri: Typeface by lazy {
        try {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/font/Amiri-Regular.ttf")
        } catch (_: RuntimeException) {
            Typeface.SERIF
        }
    }
    private val logo: Bitmap? by lazy {
        try {
            context.assets.open("flutter_assets/assets/images/logoApp.png")
                .use { BitmapFactory.decodeStream(it) }
        } catch (_: java.io.IOException) {
            null
        }
    }

    private fun emblem(): View = ImageView(context).apply {
        logo?.let(::setImageBitmap) ?: setImageResource(R.drawable.ic_stat_islamy)
        background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.WHITE)
            setStroke(dp(1.5f), GOLD)
        }
        setPadding(dp(5), dp(5), dp(5), dp(5))
    }

    private fun card(text: String, seconds: Int): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), dp(12), dp(14), dp(14))
        }
        row.addView(TextView(context).apply {
            this.text = text
            typeface = amiri
            textSize = if (text.length > 90) 17f else 20f
            setTextColor(Color.WHITE)
            includeFontPadding = false
            setLineSpacing(0f, 1.12f)
            maxLines = 4
            ellipsize = TextUtils.TruncateAt.END
            textDirection = View.TEXT_DIRECTION_RTL
            gravity = Gravity.CENTER
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
            leftMargin = dp(6)
            rightMargin = dp(12)
        })
        // The dhikr is always Arabic, so the emblem leads from the right in every language.
        row.addView(emblem(), LinearLayout.LayoutParams(dp(42), dp(42)))
        return CountdownCard(context, seconds).apply {
            background = GradientDrawable(GradientDrawable.Orientation.TL_BR,
                intArrayOf(GREEN, DEEP_GREEN)).apply {
                cornerRadius = dp(22).toFloat()
                setStroke(dp(1), 0x66E2BE7C)
            }
            clipToOutline = true
            elevation = dp(8).toFloat()
            contentDescription = text
            addView(row)
            setOnTouchListener(dismissGesture())
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun dismissGesture() = object : View.OnTouchListener {
        private var startX = 0f
        private var startY = 0f

        override fun onTouch(view: View, event: MotionEvent): Boolean {
            val dx = event.rawX - startX
            val dy = event.rawY - startY
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = event.rawX
                    startY = event.rawY
                }
                MotionEvent.ACTION_MOVE -> {
                    if (abs(dx) > abs(dy)) view.translationX = dx
                    else view.translationY = min(dy, 0f)
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    val moved = abs(dx) > dp(8) || abs(dy) > dp(8)
                    val away = abs(dx) > view.width / 4 || dy < -dp(20)
                    if (!moved || away) {
                        val frame = window ?: return true
                        view.animate().alpha(0f)
                            .translationX(if (abs(dx) > abs(dy)) Math.signum(dx) * view.width else 0f)
                            .setDuration(180)
                            .withEndAction { if (window === frame) remove() }.start()
                    } else view.animate().translationX(0f).translationY(0f).setDuration(180).start()
                }
            }
            return true
        }
    }

    /** Draws the remaining time as a gold line that empties along the bottom. */
    private class CountdownCard(context: Context, seconds: Int) : FrameLayout(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val line = RectF()
        private var left = 1f
        private val countdown = ValueAnimator.ofFloat(1f, 0f).apply {
            duration = seconds * 1000L
            interpolator = LinearInterpolator()
            addUpdateListener { left = it.animatedValue as Float; invalidate() }
        }

        init { setWillNotDraw(false) }

        override fun onAttachedToWindow() {
            super.onAttachedToWindow()
            countdown.start()
        }

        override fun onDetachedFromWindow() {
            countdown.cancel()
            super.onDetachedFromWindow()
        }

        override fun onDraw(canvas: Canvas) {
            val density = resources.displayMetrics.density
            val inset = 22 * density
            val bottom = height - 5 * density
            val full = width - inset * 2
            paint.color = 0x26FFFFFF
            line.set(inset, bottom - 2 * density, inset + full, bottom)
            canvas.drawRoundRect(line, density, density, paint)
            paint.color = GOLD
            line.left = inset + full * (1 - left)
            canvas.drawRoundRect(line, density, density, paint)
        }
    }
}
