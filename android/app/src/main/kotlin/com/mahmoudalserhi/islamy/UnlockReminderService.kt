package com.mahmoudalserhi.islamy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.text.TextUtils
import android.provider.Settings
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView
import org.json.JSONArray

class UnlockReminderService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var banner: TextView? = null
    private var registered = false
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_USER_PRESENT) showNextReminder()
        }
    }

    override fun onCreate() {
        super.onCreate()
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(
                "unlock_reminder_service", "تذكير الذكر عند فتح القفل",
                NotificationManager.IMPORTANCE_LOW).apply { setSound(null, null) })
        }
        val builder = if (Build.VERSION.SDK_INT >= 26)
            Notification.Builder(this, "unlock_reminder_service")
        else Notification.Builder(this)
        startForeground(9001, builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("تذكير الأذكار مفعل")
            .setContentText("يعرض ذكرًا صامتًا عند فتح قفل الشاشة")
            .setOngoing(true).build())
        registerReceiver(receiver, IntentFilter(Intent.ACTION_USER_PRESENT))
        registered = true
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val settings = getSharedPreferences("unlock_reminders", MODE_PRIVATE)
        if (!settings.getBoolean("enabled", false) ||
            (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(this))) {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    private fun showNextReminder() {
        val prefs = getSharedPreferences("unlock_reminders", MODE_PRIVATE)
        if (!prefs.getBoolean("enabled", false) ||
            (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(this))) return
        val entries = JSONArray(prefs.getString("entries", "[]"))
        if (entries.length() == 0) return
        val index = prefs.getInt("index", 0) % entries.length()
        prefs.edit().putInt("index", index + 1).apply()
        removeBanner()
        val view = TextView(this).apply {
            text = entries.getString(index)
            textSize = 17f
            maxLines = 3
            ellipsize = TextUtils.TruncateAt.END
            setTextColor(Color.WHITE)
            setPadding(20, 16, 20, 16)
            gravity = Gravity.RIGHT or Gravity.CENTER_VERTICAL
            background = GradientDrawable().apply {
                setColor(Color.rgb(49, 185, 160))
                cornerRadius = 22f
            }
        }
        val width = (resources.displayMetrics.density * 250).toInt()
        val params = WindowManager.LayoutParams(
            width, WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.END or Gravity.CENTER_VERTICAL }
        try {
            (getSystemService(WINDOW_SERVICE) as WindowManager).addView(view, params)
            banner = view
            handler.postDelayed({ if (banner === view) removeBanner() }, 7000)
        } catch (_: Exception) {
            banner = null
        }
    }

    private fun removeBanner() {
        banner?.let {
            try { (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(it) }
            catch (_: Exception) { }
        }
        banner = null
    }

    override fun onDestroy() {
        if (registered) unregisterReceiver(receiver)
        removeBanner()
        super.onDestroy()
    }
    override fun onBind(intent: Intent?): IBinder? = null
}
