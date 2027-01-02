package com.nuckdesign.quranly

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    private var channel: MethodChannel? = null
    private var pending: MethodChannel.Result? = null
    private var toSave: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nuckdesign.quranly/native")
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nuckdesign.quranly/compass").setStreamHandler(Compass(this))
        channel!!.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "configure" -> {
                        Config.save(this, call.arguments as String)
                        Scheduler.reschedule(this)
                        result.success(null)
                    }
                    "times" -> {
                        val p = Config.load(this).params
                        result.success(p?.let { PrayerEngine.times(it, call.argument("y")!!, call.argument("m")!!, call.argument("d")!!) })
                    }
                    "vibrate" -> { vibrate(call.arguments as Boolean); result.success(null) }
                    "hijri" -> result.success(Config.load(this).hijri(call.arguments as Long))
                    "widgetData" -> {
                        val edit = Config.prefs(this).edit()
                        (call.arguments as Map<*, *>).forEach { edit.putString("w_${it.key}", it.value.toString()) }
                        edit.apply()
                        Widgets.updateAll(this)
                        result.success(null)
                    }
                    "testAdhan" -> { AdhanService.start(this, call.arguments as String); result.success(null) }
                    "testAlarm" -> { Scheduler.test(this, call.arguments as Int); result.success(null) }
                    "stopAdhan" -> { AdhanService.stop(this); result.success(null) }
                    "isPlaying" -> result.success(AdhanService.playing)
                    "scheduledCount" -> result.success(Scheduler.count(this))
                    "permissions" -> result.success(
                        mapOf(
                            "notifications" to getSystemService(NotificationManager::class.java).areNotificationsEnabled(),
                            "exact" to Scheduler.canExact(this),
                            // The adhan plays on the alarm stream, so this volume decides whether it is heard.
                            "volume" to (getSystemService(AudioManager::class.java).getStreamVolume(AudioManager.STREAM_ALARM) > 0),
                            "battery" to getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName),
                        ),
                    )
                    "requestPermission" -> { request(call.arguments as String); result.success(null) }
                    "pickSound" -> pick(result, 1, Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*"))
                    "saveFile" -> {
                        toSave = call.argument("content")
                        pick(result, 2, Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                            .setType(call.argument("mime")).putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")))
                    }
                    "openFile" -> pick(result, 3, Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"))
                    "share" -> {
                        startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, call.arguments as String), null))
                        result.success(null)
                    }
                    "initialRoute" -> { result.success(intent?.getStringExtra("route")); intent?.removeExtra("route") }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("native", e.message, null)
            }
        }
    }

    /** One short buzz per count; a double buzz when a target is reached. */
    private fun vibrate(done: Boolean) {
        val vibrator = getSystemService(Vibrator::class.java) ?: return
        vibrator.vibrate(
            if (done) VibrationEffect.createWaveform(longArrayOf(0, 120, 90, 180), -1)
            else VibrationEffect.createOneShot(45, VibrationEffect.DEFAULT_AMPLITUDE),
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra("route")?.let { channel?.invokeMethod("route", it) }
    }

    private fun request(which: String) {
        when (which) {
            "notifications" -> if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 10)
            } else if (!getSystemService(NotificationManager::class.java).areNotificationsEnabled()) {
                startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
            }
            "exact" -> if (Build.VERSION.SDK_INT >= 31) {
                startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
            }
            // Raises the alarm volume one step and shows the system slider.
            "volume" -> getSystemService(AudioManager::class.java).adjustStreamVolume(AudioManager.STREAM_ALARM, AudioManager.ADJUST_RAISE, AudioManager.FLAG_SHOW_UI)
            // Opens the system list; no special permission is requested.
            "battery" -> startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    private fun pick(result: MethodChannel.Result, code: Int, intent: Intent) {
        pending?.success(null)
        pending = result
        startActivityForResult(intent, code)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode !in 1..3) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        pending = null
        val uri = data?.data.takeIf { resultCode == Activity.RESULT_OK }
        try {
            when (requestCode) {
                1 -> result.success(uri?.let {
                    // Copy so the alarm can play it after reboot without any URI permission.
                    val file = File(filesDir, "custom_adhan")
                    contentResolver.openInputStream(it)!!.use { i -> file.outputStream().use { o -> i.copyTo(o) } }
                    file.absolutePath
                })
                2 -> {
                    uri?.let { contentResolver.openOutputStream(it, "wt")!!.use { o -> o.write(toSave!!.toByteArray()) } }
                    result.success(uri != null)
                }
                else -> result.success(uri?.let {
                    contentResolver.openInputStream(it)!!.use { i ->
                        val bytes = i.readBytes()
                        require(bytes.size < 20_000_000) { "file too large" }
                        String(bytes)
                    }
                })
            }
        } catch (e: Exception) {
            result.error("file", e.message, null)
        }
    }
}
