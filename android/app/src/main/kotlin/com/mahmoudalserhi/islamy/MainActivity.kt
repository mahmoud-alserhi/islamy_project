package com.mahmoudalserhi.islamy

import android.os.Bundle
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.Manifest
import android.content.pm.PackageManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private var stepsPermissionResult: MethodChannel.Result? = null
    private val stripPreview by lazy { DhikrStrip(applicationContext) }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4702) {
            stepsPermissionResult?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
            stepsPermissionResult = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AdhanChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "islamy/unlock_reminder")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "widgetOptions" -> {
                        val prefs = getSharedPreferences("prayer_widget_options", MODE_PRIVATE)
                        val date = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                        result.success(mapOf(
                            "battery" to prefs.getBoolean("battery", false),
                            "steps" to prefs.getBoolean("steps", false),
                            "istighfar" to prefs.getBoolean("istighfar", false),
                            "stepsPermission" to (Build.VERSION.SDK_INT < 29 ||
                                checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED),
                            "stepsAvailable" to ((getSystemService(SENSOR_SERVICE) as android.hardware.SensorManager)
                                .getDefaultSensor(android.hardware.Sensor.TYPE_STEP_COUNTER) != null),
                            "istighfarCount" to prefs.getInt("istighfar_$date", 0)
                        ))
                    }
                    "incrementIstighfar" -> {
                        IstighfarWidgetReceiver().onReceive(this, Intent(this, IstighfarWidgetReceiver::class.java))
                        val date = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                        result.success(getSharedPreferences("prayer_widget_options", MODE_PRIVATE)
                            .getInt("istighfar_$date", 0))
                    }
                    "requestStepsPermission" -> {
                        if (Build.VERSION.SDK_INT >= 29 &&
                            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED) {
                            stepsPermissionResult = result
                            requestPermissions(arrayOf(Manifest.permission.ACTIVITY_RECOGNITION), 4702)
                        } else result.success(true)
                    }
                    "setWidgetOptions" -> {
                        val prefs = getSharedPreferences("prayer_widget_options", MODE_PRIVATE)
                        val battery = call.argument<Boolean>("battery") ?: false
                        val steps = call.argument<Boolean>("steps") ?: false
                        val istighfar = call.argument<Boolean>("istighfar") ?: false
                        val edit = prefs.edit().putBoolean("battery", battery).putBoolean("steps", steps)
                            .putBoolean("istighfar", istighfar)
                        if (!steps) edit.putInt("last_sensor_steps", -1)
                        edit.apply()
                        if (steps && (Build.VERSION.SDK_INT < 29 ||
                            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED)) {
                            val service = Intent(this, StepTrackingService::class.java)
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(service) else startService(service)
                        } else stopService(Intent(this, StepTrackingService::class.java))
                        PrayerWidgetProvider.refresh(this)
                        result.success(null)
                    }
                    "permissionGranted" -> result.success(Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this))
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(this)) {
                            startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")))
                        }
                        result.success(null)
                    }
                    "configure" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val entries = call.argument<List<String>>("entries") ?: emptyList()
                        getSharedPreferences("unlock_reminders", MODE_PRIVATE).edit()
                            .putBoolean("enabled", enabled)
                            .putString("entries", org.json.JSONArray(entries).toString())
                            .putInt("interval_minutes", call.argument<Int>("intervalMinutes") ?: 5)
                            .putInt("seconds", call.argument<Int>("seconds") ?: 15)
                            .apply()
                        if (enabled && entries.isNotEmpty() &&
                            (Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this))) {
                            val intent = Intent(this, UnlockReminderService::class.java)
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(intent)
                            else startService(intent)
                        } else {
                            stopService(Intent(this, UnlockReminderService::class.java))
                        }
                        result.success(null)
                    }
                    "previewStrip" -> {
                        // Needs only the overlay permission, not the service.
                        stripPreview.show(call.argument<String>("text") ?: "",
                            call.argument<Int>("seconds") ?: 15)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app can be stopped by the system; alarms are cheap to re-arm.
        AdhanScheduler.armNext(this)

        val widget = getSharedPreferences("prayer_widget_options", MODE_PRIVATE)
        if (widget.getBoolean("steps", false) &&
            (Build.VERSION.SDK_INT < 29 ||
                checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED)) {
            val service = Intent(this, StepTrackingService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(service) else startService(service)
            } catch (_: Exception) {
                // The user can restart tracking from widget settings.
            }
        }
    }
}
