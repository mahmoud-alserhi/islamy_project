package com.mahmoudalserhi.islamy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class IstighfarWidgetReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val key = "istighfar_$date"
        val prefs = context.getSharedPreferences("prayer_widget_options", Context.MODE_PRIVATE)
        prefs.edit().putInt(key, prefs.getInt(key, 0) + 1).apply()
        PrayerWidgetProvider.refresh(context)
    }
}
