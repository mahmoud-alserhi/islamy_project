package com.mahmoudalserhi.islamy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Rings due alerts, then arms the next one. Also re-arms after anything that
 * makes Android forget or shift alarms: restart, app update, clock changes.
 */
class AdhanAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val FIRE = "com.mahmoudalserhi.islamy.ADHAN"
    }

    override fun onReceive(context: Context, intent: Intent) {
        // Arm first: if playback fails, the chain of prayers must survive it.
        AdhanScheduler.armNext(context)
        // Android 15 forbids starting a media service from the boot broadcast.
        AdhanScheduler.deliverDue(context, canPlay = intent.action == FIRE)
    }
}
