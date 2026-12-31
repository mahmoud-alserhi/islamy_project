package com.mahmoudalserhi.islamy

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/** Plays the whole adhan on the alarm volume until it ends or is stopped. */
class AdhanService : Service() {
    companion object {
        private const val TITLE = "title"
        private const val BODY = "body"
        private const val VOICE = "voice"
        private const val PREVIEW = "preview"

        @Volatile
        var playing = false
            private set

        @Volatile
        private var stoppedByUser = false

        fun stop(context: Context) {
            stoppedByUser = true
            context.stopService(Intent(context, AdhanService::class.java))
        }

        fun ring(context: Context, title: String, body: String, canPlay: Boolean) {
            // Without notifications there is no stop button, so stay quiet.
            if (Build.VERSION.SDK_INT >= 24 &&
                !AlertNotifications.manager(context).areNotificationsEnabled()) return
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val silenced = audio.ringerMode != AudioManager.RINGER_MODE_NORMAL &&
                !AdhanScheduler.ringInSilent(context)
            if (silenced || audio.mode != AudioManager.MODE_NORMAL) {
                AlertNotifications.prayer(context, title, body)
                return
            }
            val voice = AdhanScheduler.voice(context)
            try {
                if (canPlay) return start(context, title, body, voice, false)
            } catch (_: Exception) {
                // Android refused the service; the notification plays it instead.
            }
            AlertNotifications.soundFallback(context, title, body, sound(context, voice))
        }

        fun start(context: Context, title: String, body: String, voice: String, preview: Boolean) {
            val intent = Intent(context, AdhanService::class.java)
                .putExtra(TITLE, title).putExtra(BODY, body)
                .putExtra(VOICE, voice).putExtra(PREVIEW, preview)
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent)
            else context.startService(intent)
        }

        /** The full recording is only in private builds; others use the bundled one. */
        fun qatami(context: Context): Int =
            context.resources.getIdentifier("adhan_qatami", "raw", context.packageName)

        fun sound(context: Context, voice: String): Int =
            qatami(context).takeIf { voice == "qatami" && it != 0 } ?: R.raw.adhan_cc0
    }

    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private var title = ""
    private var body = ""
    private var preview = false
    private val audio by lazy { getSystemService(Context.AUDIO_SERVICE) as AudioManager }
    private val onFocusChange = AudioManager.OnAudioFocusChangeListener { change ->
        // A phone call takes over for good; the adhan does not resume after it.
        if (change == AudioManager.AUDIOFOCUS_LOSS ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) stopSelf()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        title = intent?.getStringExtra(TITLE) ?: ""
        body = intent?.getStringExtra(BODY) ?: ""
        preview = intent?.getBooleanExtra(PREVIEW, false) ?: false
        stoppedByUser = false
        val notification = AlertNotifications.playing(this, title, body)
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(AlertNotifications.PLAYING_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else startForeground(AlertNotifications.PLAYING_ID, notification)
        if (intent == null) stopSelf()
        else play(sound(this, intent.getStringExtra(VOICE) ?: "qatami"))
        return START_NOT_STICKY
    }

    private fun play(sound: Int) {
        release()
        val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        requestFocus(attributes)
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(attributes)
                setWakeMode(this@AdhanService, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(this@AdhanService, Uri.parse("android.resource://$packageName/$sound"))
                setOnCompletionListener { stopSelf() }
                setOnErrorListener { _, _, _ -> stopSelf(); true }
                prepare()
                start()
            }
            playing = true
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun requestFocus(attributes: AudioAttributes) {
        if (Build.VERSION.SDK_INT >= 26) {
            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener(onFocusChange).build()
                .also { audio.requestAudioFocus(it) }
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(onFocusChange, AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        }
    }

    private fun release() {
        player?.release()
        player = null
        playing = false
        if (Build.VERSION.SDK_INT >= 26) focus?.let { audio.abandonAudioFocusRequest(it) }
        else @Suppress("DEPRECATION") audio.abandonAudioFocus(onFocusChange)
        focus = null
    }

    override fun onDestroy() {
        release()
        if (!preview && !stoppedByUser && title.isNotEmpty()) AlertNotifications.prayer(this, title, body)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}

class AdhanStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AdhanService.stop(context)
    }
}
