package com.hemanthraj.fluttercompass

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.display.DisplayManager
import android.view.Display
import android.view.Surface
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import kotlin.math.atan2

/**
 * Sends [heading from magnetic north, heading, accuracy in degrees or -1].
 *
 * Written for Islamy on Android's own SensorManager. It replaces the upstream
 * Android code, parts of which were GPL-licensed.
 */
class FlutterCompassPlugin : FlutterPlugin, EventChannel.StreamHandler, SensorEventListener {
    private var channel: EventChannel? = null
    private var sensors: SensorManager? = null
    private var display: Display? = null
    private var sink: EventChannel.EventSink? = null

    private val matrix = FloatArray(9)
    private var gravity: FloatArray? = null
    private var magnetic: FloatArray? = null
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        display = (context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager)
            .getDisplay(Display.DEFAULT_DISPLAY)
        channel = EventChannel(binding.binaryMessenger, "hemanthraj/flutter_compass")
            .also { it.setStreamHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        onCancel(null)
        channel?.setStreamHandler(null)
        channel = null
        sensors = null
        display = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        val manager = sensors ?: return
        manager.unregisterListener(this)
        sink = events
        gravity = null
        magnetic = null
        // The magnetometer also reports how far the heading can be trusted.
        manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)?.let(::listen)
        val fused = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (fused != null) listen(fused)
        else manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let(::listen)
    }

    override fun onCancel(arguments: Any?) {
        sensors?.unregisterListener(this)
        sink = null
    }

    private fun listen(sensor: Sensor) {
        sensors?.registerListener(this, sensor, SAMPLE_MICROS)
    }

    override fun onAccuracyChanged(sensor: Sensor, status: Int) {
        if (sensor.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = status
    }

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                // Some phones send five values, and older Android versions reject more than four.
                SensorManager.getRotationMatrixFromVector(
                    matrix, event.values.copyOf(minOf(event.values.size, 4)))
                send()
            }
            Sensor.TYPE_ACCELEROMETER -> {
                gravity = smooth(gravity, event.values)
                sendWithoutGyroscope()
            }
            Sensor.TYPE_MAGNETIC_FIELD -> magnetic = smooth(magnetic, event.values)
        }
    }

    private fun sendWithoutGyroscope() {
        val down = gravity ?: return
        val field = magnetic ?: return
        if (SensorManager.getRotationMatrix(matrix, null, down, field)) send()
    }

    private fun smooth(previous: FloatArray?, next: FloatArray): FloatArray =
        if (previous == null) next.copyOf(3)
        else FloatArray(3) { previous[it] + SMOOTHING * (next[it] - previous[it]) }

    /**
     * The rows of the matrix are east, north and up, its columns the phone's axes.
     *
     * Flat on a hand, the phone points along the top of the screen. Held upright
     * it points away from the back. Adding both directions gives one heading that
     * does not jump while the phone is being raised.
     */
    private fun send() {
        val (axis, sign) = when (display?.rotation) {
            Surface.ROTATION_90 -> 0 to 1f
            Surface.ROTATION_180 -> 1 to -1f
            Surface.ROTATION_270 -> 0 to -1f
            else -> 1 to 1f
        }
        val east = sign * matrix[axis] - matrix[2]
        val north = sign * matrix[3 + axis] - matrix[5]
        val heading = (Math.toDegrees(atan2(east.toDouble(), north.toDouble())) + 360) % 360
        if (heading.isNaN()) return
        val error = when (accuracy) {
            SensorManager.SENSOR_STATUS_ACCURACY_HIGH -> 15.0
            SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM -> 30.0
            SensorManager.SENSOR_STATUS_ACCURACY_LOW -> 45.0
            else -> -1.0
        }
        sink?.success(doubleArrayOf(heading, heading, error))
    }

    private companion object {
        const val SAMPLE_MICROS = 30_000
        const val SMOOTHING = 0.15f
    }
}
