package com.mahmoudalserhi.islamy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import java.util.Locale

internal object AlertNotifications {
    private const val ADHAN = "adhan_alarm"
    private const val REMINDER = "gentle_reminders"
    const val BRAND = 0xFF176B56.toInt()
    const val PLAYING_ID = 7001
    private const val PRAYER_ID = 7002
    private const val REMINDER_ID = 7100

    fun manager(context: Context): NotificationManager =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 0,
        Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun arabic() = Locale.getDefault().language == "ar"

    @Suppress("DEPRECATION")
    private fun builder(context: Context, channel: String): Notification.Builder {
        if (Build.VERSION.SDK_INT < 26) {
            return Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)
        }
        val ar = arabic()
        val adhan = NotificationChannel(
            ADHAN, if (ar) "الأذان" else "Adhan", NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            // The service plays the recording on the alarm volume.
            setSound(null, null)
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        val reminders = NotificationChannel(
            REMINDER, if (ar) "تذكيرات هادئة" else "Gentle reminders",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply { setSound(null, null) }
        manager(context).createNotificationChannels(listOf(adhan, reminders))
        return Notification.Builder(context, channel)
    }

    private fun base(context: Context, channel: String, title: String, body: String) =
        builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_islamy)
            .setColor(BRAND)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(openApp(context))
            .setVisibility(Notification.VISIBILITY_PUBLIC)

    fun playing(context: Context, title: String, body: String): Notification {
        val stop = PendingIntent.getBroadcast(
            context, 1, Intent(context, AdhanStopReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val action = Notification.Action.Builder(
            R.drawable.ic_stat_islamy, if (arabic()) "إيقاف الأذان" else "Stop adhan", stop).build()
        return base(context, ADHAN, title, body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true)
            // Its own group, or Android folds it in with others and hides the stop button.
            .setGroup("adhan_playing")
            .setDeleteIntent(stop)
            .addAction(action)
            .build()
    }

    /** Left behind after the adhan ends, so a missed one is still visible. */
    fun prayer(context: Context, title: String, body: String) {
        manager(context).notify(PRAYER_ID, base(context, ADHAN, title, body)
            .setOnlyAlertOnce(true).setAutoCancel(true).build())
    }

    fun remind(context: Context, alert: Alert) {
        manager(context).notify(REMINDER_ID + (alert.kind.hashCode() and 0xFF),
            base(context, REMINDER, alert.title, alert.body).setAutoCancel(true).build())
    }

    /**
     * Used when Android refuses to start the adhan service: the recording
     * plays as the notification's own sound instead.
     */
    fun soundFallback(context: Context, title: String, body: String, sound: Int) {
        val uri = Uri.parse("${ContentResolver.SCHEME_ANDROID_RESOURCE}://${context.packageName}/$sound")
        val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        val notification = base(context, ADHAN, title, body).setAutoCancel(true)
        if (Build.VERSION.SDK_INT >= 26) {
            val id = "adhan_sound_${context.resources.getResourceEntryName(sound)}"
            manager(context).createNotificationChannel(NotificationChannel(
                id, if (arabic()) "الأذان (احتياطي)" else "Adhan (backup)",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply { setSound(uri, attributes) })
            notification.setChannelId(id)
        } else {
            @Suppress("DEPRECATION")
            notification.setSound(uri, attributes)
        }
        manager(context).notify(PRAYER_ID, notification.build())
    }
}
