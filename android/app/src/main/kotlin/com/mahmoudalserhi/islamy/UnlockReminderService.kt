package com.mahmoudalserhi.islamy

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import java.util.Locale
import org.json.JSONArray

/**
 * Shows the dhikr strip on every unlock, then again at the chosen interval for
 * as long as the phone stays in use. It sleeps completely while the screen is off.
 */
class UnlockReminderService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val strip by lazy { DhikrStrip(this) }
    private val prefs by lazy { getSharedPreferences("unlock_reminders", MODE_PRIVATE) }
    private var registered = false
    private var lastShown = 0L

    private val tick = object : Runnable {
        override fun run() {
            if (inUse()) showNext()
            handler.postDelayed(this, intervalMs())
        }
    }

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_USER_PRESENT -> onUnlocked()
                // Phones without a screen lock may never report an unlock.
                Intent.ACTION_SCREEN_ON -> handler.postDelayed({
                    if (inUse()) onUnlocked()
                }, 900)
                Intent.ACTION_SCREEN_OFF -> {
                    handler.removeCallbacksAndMessages(null)
                    strip.remove()
                }
            }
        }
    }

    private fun intervalMs() = prefs.getInt("interval_minutes", 5).coerceIn(1, 120) * 60_000L

    private fun onUnlocked() {
        // One unlock can be reported twice: by the screen and by the lock screen.
        if (lastShown != 0L && SystemClock.elapsedRealtime() - lastShown < 3_000) return
        handler.removeCallbacks(tick)
        showNext()
        handler.postDelayed(tick, intervalMs())
    }

    private fun inUse(): Boolean {
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return power.isInteractive && !keyguard.isKeyguardLocked
    }

    private fun allowed() = prefs.getBoolean("enabled", false) &&
        (Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this))

    override fun onCreate() {
        super.onCreate()
        val ar = Locale.getDefault().language == "ar"
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(
                "dhikr_strip", if (ar) "شريط الذكر" else "Dhikr strip",
                NotificationManager.IMPORTANCE_MIN).apply { setSound(null, null) })
            Notification.Builder(this, "dhikr_strip")
        } else @Suppress("DEPRECATION") Notification.Builder(this)
        startForeground(9001, builder.setSmallIcon(R.drawable.ic_stat_islamy)
            .setColor(AlertNotifications.BRAND)
            .setContentTitle(if (ar) "شريط الذكر يعمل" else "The dhikr strip is on")
            .setContentText(if (ar) "ذكر جديد عند كل فتح للهاتف" else "A new dhikr each time you unlock")
            .setContentIntent(AlertNotifications.openApp(this))
            .setOngoing(true).build())
        registerReceiver(receiver, IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        })
        registered = true
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!allowed()) {
            stopSelf()
            return START_NOT_STICKY
        }
        // Runs again whenever the app opens or a setting changes. Counting from
        // the last strip keeps the rhythm instead of starting it over.
        handler.removeCallbacks(tick)
        if (inUse()) {
            val waited = if (lastShown == 0L) 0L else SystemClock.elapsedRealtime() - lastShown
            handler.postDelayed(tick, (intervalMs() - waited).coerceAtLeast(2_000L))
        }
        return START_STICKY
    }

    private fun showNext() {
        if (!allowed()) return
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.mode != AudioManager.MODE_NORMAL) return // on a call
        val entries = JSONArray(prefs.getString("entries", "[]"))
        if (entries.length() == 0) return
        lastShown = SystemClock.elapsedRealtime()
        strip.show(entries.getString(nextIndex(entries.length())),
            prefs.getInt("seconds", 15).coerceIn(5, 60))
    }

    /** Deals from a shuffled deck: every dhikr appears once before any repeats. */
    private fun nextIndex(count: Int): Int {
        val last = prefs.getInt("last", -1)
        val deck = (prefs.getString("deck", "") ?: "").split(',')
            .mapNotNull { it.toIntOrNull() }.filter { it < count }.toMutableList()
        if (deck.isEmpty()) {
            deck.addAll((0 until count).shuffled())
            if (count > 1 && deck.first() == last) deck.add(deck.removeAt(0))
        }
        val index = deck.removeAt(0)
        prefs.edit().putInt("last", index).putString("deck", deck.joinToString(",")).apply()
        return index
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        if (registered) unregisterReceiver(receiver)
        strip.remove()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
