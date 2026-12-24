package com.mahmoudalserhi.islamy

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class StepTrackingService : Service(), SensorEventListener {
    private lateinit var sensors: SensorManager
    private val options by lazy { getSharedPreferences("prayer_widget_options", Context.MODE_PRIVATE) }

    override fun onCreate() {
        super.onCreate()
        sensors = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val ar = Locale.getDefault().language == "ar"
        if (Build.VERSION.SDK_INT >= 29 &&
            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED) {
            stopSelf()
            return
        }
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel("islamy_steps", if (ar) "عداد خطوات المشي" else "Walking steps", NotificationManager.IMPORTANCE_MIN)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
        val notification = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(this, "islamy_steps")
        } else Notification.Builder(this)
        startForeground(4702, notification.setSmallIcon(R.drawable.ic_stat_islamy)
            .setContentTitle(if (ar) "عداد خطوات المشي" else "Walking steps")
            .setContentText(if (ar) "تحديث خطوات الويدجت" else "Updating widget steps")
            .setOngoing(true).build())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!options.getBoolean("steps", false) ||
            (Build.VERSION.SDK_INT >= 29 && checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED)) {
            stopSelf()
            return START_NOT_STICKY
        }
        val counter = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (counter == null || !sensors.registerListener(this, counter, SensorManager.SENSOR_DELAY_NORMAL)) {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type != Sensor.TYPE_STEP_COUNTER) return
        val value = event.values[0].toInt()
        val previous = options.getInt("last_sensor_steps", -1)
        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val previousDate = options.getString("last_sensor_date", null)
        val delta = if (previous >= 0 && value >= previous && previousDate == date) value - previous else 0
        val key = "steps_$date"
        options.edit().putInt("last_sensor_steps", value).putString("last_sensor_date", date)
            .putInt(key, options.getInt(key, 0) + delta).apply()
        if (delta > 0 || previousDate != date) PrayerWidgetProvider.refresh(this)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    override fun onBind(intent: Intent?): IBinder? = null
    override fun onDestroy() {
        sensors.unregisterListener(this)
        super.onDestroy()
    }
}
