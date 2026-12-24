package com.mahmoudalserhi.islamy

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

internal class Alert(
    val at: Long,
    val title: String,
    val body: String,
    val adhan: Boolean,
    val kind: String,
)

/**
 * Keeps the alert plan sent by Flutter and arms one exact alarm for the next
 * entry. Each alarm arms the one after it, so the plan runs without the app.
 */
internal object AdhanScheduler {
    private const val ALERTS = "alerts"
    private const val TEST = "test_alert"
    private const val LAST_FIRED = "last_fired"
    private const val VOICE = "voice"
    private const val RING_IN_SILENT = "ring_in_silent"

    /** An alert missed by more than this, for example while powered off, is dropped. */
    private const val LATE_LIMIT_MS = 5 * 60_000L
    private const val EARLY_MARGIN_MS = 1_500L

    // Device-protected storage stays readable after a restart, before the
    // first unlock, so an overnight reboot does not cost the user Fajr.
    private fun prefs(context: Context): SharedPreferences {
        val storage = if (Build.VERSION.SDK_INT >= 24) {
            context.createDeviceProtectedStorageContext()
        } else context
        return storage.getSharedPreferences("adhan_schedule", Context.MODE_PRIVATE)
    }

    fun voice(context: Context): String = prefs(context).getString(VOICE, "qatami") ?: "qatami"
    fun ringInSilent(context: Context): Boolean = prefs(context).getBoolean(RING_IN_SILENT, true)

    fun save(context: Context, alerts: String, voice: String, ringInSilent: Boolean) {
        val prefs = prefs(context)
        // Settings can be saved in the very minute of a prayer. Deliver what is
        // due from the old plan before replacing it.
        deliverDue(context)
        prefs.edit()
            .putString(ALERTS, alerts)
            .putString(VOICE, voice)
            .putBoolean(RING_IN_SILENT, ringInSilent)
            .commit()
        armNext(context)
    }

    fun ringAt(context: Context, at: Long, title: String, body: String) {
        val alert = JSONObject().put("at", at).put("title", title).put("body", body)
            .put("adhan", true).put("kind", "test")
        prefs(context).edit().putString(TEST, alert.toString()).commit()
        armNext(context)
    }

    private fun load(context: Context): List<Alert> {
        val prefs = prefs(context)
        val result = ArrayList<Alert>()
        try {
            val saved = JSONArray(prefs.getString(ALERTS, "[]"))
            for (index in 0 until saved.length()) result.add(parse(saved.getJSONObject(index)))
            prefs.getString(TEST, null)?.let { result.add(parse(JSONObject(it))) }
        } catch (_: org.json.JSONException) {
            return result
        }
        return result.sortedBy { it.at }
    }

    private fun parse(json: JSONObject) = Alert(
        json.getLong("at"), json.getString("title"), json.getString("body"),
        json.getBoolean("adhan"), json.optString("kind"),
    )

    fun next(context: Context): Alert? {
        val now = System.currentTimeMillis()
        return load(context).firstOrNull { it.at > now + EARLY_MARGIN_MS }
    }

    fun canBeExact(context: Context): Boolean = Build.VERSION.SDK_INT < 31 ||
        context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    fun armNext(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val fire = PendingIntent.getBroadcast(
            context, 0,
            // Foreground priority, as the system clock uses: on a busy phone a
            // normal broadcast can wait behind others for a minute or more.
            Intent(context, AdhanAlarmReceiver::class.java).setAction(AdhanAlarmReceiver.FIRE)
                .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alert = next(context)
        when {
            alert == null -> alarms.cancel(fire)
            // An alarm clock is the one kind that Doze never delays.
            canBeExact(context) -> alarms.setAlarmClock(
                AlarmManager.AlarmClockInfo(alert.at, AlertNotifications.openApp(context)), fire)
            Build.VERSION.SDK_INT >= 23 ->
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alert.at, fire)
            else -> alarms.set(AlarmManager.RTC_WAKEUP, alert.at, fire)
        }
    }

    fun deliverDue(context: Context, canPlay: Boolean = true) {
        val prefs = prefs(context)
        val limit = System.currentTimeMillis() + EARLY_MARGIN_MS
        // A last-fired time in the future means the clock was moved back.
        val lastFired = prefs.getLong(LAST_FIRED, 0L).takeIf { it <= limit } ?: 0L
        val due = load(context).filter {
            it.at in (limit - LATE_LIMIT_MS)..limit && it.at > lastFired
        }
        if (due.isEmpty()) return
        val edit = prefs.edit().putLong(LAST_FIRED, due.last().at)
        if (due.any { it.kind == "test" }) edit.remove(TEST)
        edit.commit()
        for (alert in due) {
            if (alert.adhan) AdhanService.ring(context, alert.title, alert.body, canPlay)
            else AlertNotifications.remind(context, alert)
        }
    }
}
