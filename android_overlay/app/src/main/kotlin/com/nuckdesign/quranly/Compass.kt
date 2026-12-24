package com.nuckdesign.quranly

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel

/** Streams the direction the top of the phone points to, in degrees from true north. */
class Compass(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val manager = context.getSystemService(SensorManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val args = arguments as Map<*, *>
        declination = GeomagneticField(
            (args["lat"] as Number).toFloat(), (args["lng"] as Number).toFloat(), 0f, System.currentTimeMillis(),
        ).declination
        val sensor = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: manager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (sensor == null) {
            events.error("nosensor", "no compass sensor", null)
            return
        }
        sink = events
        manager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        manager.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val rotation = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(rotation, event.values)
        @Suppress("DEPRECATION")
        val display = context.getSystemService(WindowManager::class.java).defaultDisplay.rotation
        val (x, y) = when (display) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val mapped = FloatArray(9)
        SensorManager.remapCoordinateSystem(rotation, x, y, mapped)
        val azimuth = Math.toDegrees(SensorManager.getOrientation(mapped, FloatArray(3))[0].toDouble())
        sink?.success(mapOf("heading" to (azimuth + declination + 360) % 360, "accuracy" to accuracy))
    }

    override fun onAccuracyChanged(sensor: Sensor, value: Int) {
        accuracy = value
    }
}
