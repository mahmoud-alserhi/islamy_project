package com.mahmoudalserhi.islamy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings

class UnlockReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val prefs = context.getSharedPreferences("unlock_reminders", Context.MODE_PRIVATE)
        if (prefs.getBoolean("enabled", false) &&
            (Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(context))) {
            start(context, Intent(context, UnlockReminderService::class.java))
        }
        val widget = context.getSharedPreferences("prayer_widget_options", Context.MODE_PRIVATE)
        if (widget.getBoolean("steps", false) &&
            (Build.VERSION.SDK_INT < 29 || context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED)) {
            start(context, Intent(context, StepTrackingService::class.java))
        }
        PrayerWidgetProvider.refresh(context)
    }

    private fun start(context: Context, service: Intent) {
        try {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(service)
            else context.startService(service)
        } catch (_: Exception) {
            // Reopen the app if the device restricts background startup.
        }
    }
}
