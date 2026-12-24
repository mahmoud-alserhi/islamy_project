package com.mahmoudalserhi.islamy

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.GeomagneticField
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Flutter's door to the native adhan engine and the compass correction. */
internal class AdhanChannel(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    init {
        MethodChannel(messenger, "islamy/adhan").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "schedule" -> {
                AdhanScheduler.save(activity, call.argument<String>("alerts") ?: "[]",
                    call.argument<String>("voice") ?: "qatami",
                    call.argument<Boolean>("ringInSilent") ?: true)
                result.success(null)
            }
            "status" -> result.success(status())
            "preview" -> {
                AdhanService.start(activity, call.argument<String>("title") ?: "",
                    call.argument<String>("body") ?: "",
                    call.argument<String>("voice") ?: "qatami", true)
                result.success(null)
            }
            "stop" -> {
                AdhanService.stop(activity)
                result.success(null)
            }
            "test" -> {
                val delay = (call.argument<Int>("seconds") ?: 15) * 1000L
                AdhanScheduler.ringAt(activity, System.currentTimeMillis() + delay,
                    call.argument<String>("title") ?: "", call.argument<String>("body") ?: "")
                result.success(null)
            }
            "open" -> {
                open(call.argument<String>("page"))
                result.success(null)
            }
            "declination" -> result.success(GeomagneticField(
                (call.argument<Double>("latitude") ?: 0.0).toFloat(),
                (call.argument<Double>("longitude") ?: 0.0).toFloat(),
                0f, System.currentTimeMillis()).declination.toDouble())
            else -> result.notImplemented()
        }
    }

    private fun status(): Map<String, Any?> {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val power = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
        val max = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM).coerceAtLeast(1)
        return mapOf(
            "notifications" to (Build.VERSION.SDK_INT < 24 ||
                AlertNotifications.manager(activity).areNotificationsEnabled()),
            "exact" to AdhanScheduler.canBeExact(activity),
            "battery" to (Build.VERSION.SDK_INT < 23 ||
                power.isIgnoringBatteryOptimizations(activity.packageName)),
            "volume" to audio.getStreamVolume(AudioManager.STREAM_ALARM).toDouble() / max,
            "playing" to AdhanService.playing,
            "qatami" to (AdhanService.qatami(activity) != 0),
            "next" to AdhanScheduler.next(activity)?.at,
        )
    }

    private fun open(page: String?) {
        val app = Uri.parse("package:${activity.packageName}")
        val intent = when {
            page == "notifications" && Build.VERSION.SDK_INT >= 26 ->
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
            page == "exactAlarms" && Build.VERSION.SDK_INT >= 31 ->
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, app)
            page == "battery" && Build.VERSION.SDK_INT >= 23 ->
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            page == "alarmVolume" && Build.VERSION.SDK_INT >= 29 ->
                Intent(Settings.Panel.ACTION_VOLUME)
            page == "alarmVolume" -> Intent(Settings.ACTION_SOUND_SETTINGS)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app)
        }
        try {
            activity.startActivity(intent)
        } catch (_: android.content.ActivityNotFoundException) {
            activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
        }
    }
}
