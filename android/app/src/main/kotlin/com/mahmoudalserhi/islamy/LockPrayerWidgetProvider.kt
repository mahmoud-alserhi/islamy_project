package com.mahmoudalserhi.islamy

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.os.BatteryManager
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class LockPrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val options = context.getSharedPreferences("prayer_widget_options", Context.MODE_PRIVATE)
        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val ar = Locale.getDefault().language == "ar"
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.prayer_lock_widget)
            val now = System.currentTimeMillis()
            val nextIndex = listOf(0, 2, 3, 4, 5, 6).firstOrNull { index ->
                widgetData.getLong("prayer_${index}_epoch", 0L) > now
            }
            val name = nextIndex?.let {
                widgetData.getString("prayer_${it}_${if (ar) "ar" else "en"}", null)
            } ?: if (widgetData.contains("location_en")) {
                if (ar) "افتح إسلامي لتحديث المواقيت" else "Open Islamy to refresh times"
            } else {
                if (ar) "حدّد مدينتك في إسلامي" else "Set your city in Islamy"
            }
            val time = nextIndex?.let { widgetData.getString("prayer_${it}_time", "") } ?: ""
            views.setTextViewText(R.id.lock_next_prayer, if (time.isEmpty()) name else "$name  $time")
            val showBattery = options.getBoolean("battery", false)
            val showSteps = options.getBoolean("steps", false)
            val showIstighfar = options.getBoolean("istighfar", false)
            views.setViewVisibility(R.id.lock_battery, if (showBattery) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.lock_steps, if (showSteps) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.lock_istighfar, if (showIstighfar) View.VISIBLE else View.GONE)
            if (showBattery) {
                val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
                val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
                val percent = if (level >= 0 && scale > 0) "${level * 100 / scale}%" else "—"
                views.setTextViewText(R.id.lock_battery, "🔋$percent")
            }
            if (showSteps) views.setTextViewText(R.id.lock_steps,
                "👟${options.getInt("steps_$date", 0)}")
            if (showIstighfar) {
                val label = if (ar) "استغفار" else "Istighfar"
                views.setTextViewText(R.id.lock_istighfar,
                    "$label ${options.getInt("istighfar_$date", 0)} +")
                val pending = PendingIntent.getBroadcast(context, widgetId + 100000,
                    Intent(context, IstighfarWidgetReceiver::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                views.setOnClickPendingIntent(R.id.lock_istighfar, pending)
            }
            views.setOnClickPendingIntent(R.id.lock_widget_container,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
