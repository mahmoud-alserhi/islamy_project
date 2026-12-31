package com.mahmoudalserhi.islamy

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.os.BatteryManager
import android.view.View
import android.widget.RemoteViews
import android.app.PendingIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class PrayerWidgetProvider : HomeWidgetProvider() {
    companion object {
        private const val SETTINGS = "prayer_widget_options"
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (provider in listOf(PrayerWidgetProvider::class.java, LockPrayerWidgetProvider::class.java)) {
                val ids = manager.getAppWidgetIds(ComponentName(context, provider))
                if (ids.isNotEmpty()) {
                    context.sendBroadcast(Intent(context, provider).apply {
                        action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                        putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                    })
                }
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val options = context.getSharedPreferences(SETTINGS, Context.MODE_PRIVATE)
        val ar = java.util.Locale.getDefault().language == "ar"
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            views.setTextViewText(R.id.widget_location, widgetData.getString(
                if (ar) "location_ar" else "location_en", if (ar) "مواقيت الصلاة" else "Prayer times"))
            val labels = intArrayOf(R.id.prayer_0, R.id.prayer_1, R.id.prayer_2, R.id.prayer_3, R.id.prayer_4, R.id.prayer_5)
            labels.forEachIndexed { index, viewId ->
                val name = widgetData.getString("prayer_${index}_${if (ar) "ar" else "en"}", "—")
                val time = widgetData.getString("prayer_${index}_time", "--:--")
                views.setTextViewText(viewId, "$name  $time")
            }
            val showBattery = options.getBoolean("battery", false)
            val showSteps = options.getBoolean("steps", false)
            val showIstighfar = options.getBoolean("istighfar", false)
            views.setViewVisibility(R.id.widget_battery, if (showBattery) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_steps, if (showSteps) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_istighfar, if (showIstighfar) View.VISIBLE else View.GONE)
            if (showBattery) {
                val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
                val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
                val percent = if (level >= 0 && scale > 0) "${level * 100 / scale}%" else "—"
                views.setTextViewText(R.id.widget_battery, "🔋 $percent")
            }
            if (showSteps) {
                val date = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                val steps = options.getInt("steps_$date", 0)
                views.setTextViewText(R.id.widget_steps, "👟 $steps")
            }
            if (showIstighfar) {
                val date = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                val count = options.getInt("istighfar_$date", 0)
                val label = if (java.util.Locale.getDefault().language == "ar") "استغفار" else "Istighfar"
                views.setTextViewText(R.id.widget_istighfar, "$label $count +")
                val intent = Intent(context, IstighfarWidgetReceiver::class.java)
                val pending = PendingIntent.getBroadcast(context, widgetId, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                views.setOnClickPendingIntent(R.id.widget_istighfar, pending)
            }
            views.setOnClickPendingIntent(R.id.widget_container, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
