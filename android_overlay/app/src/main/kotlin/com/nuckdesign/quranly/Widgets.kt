package com.nuckdesign.quranly

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class Content(val title: String, val main: String, val sub: String, val route: String, val countdownTo: Long? = null)

abstract class QuranlyWidget : AppWidgetProvider() {
    abstract fun content(context: Context): Content

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val c = content(context)
        val v = RemoteViews(context.packageName, R.layout.widget)
        v.setTextViewText(R.id.title, c.title)
        v.setTextViewText(R.id.main, c.main)
        v.setTextViewText(R.id.sub, c.sub)
        if (c.countdownTo == null) {
            v.setViewVisibility(R.id.timer, View.GONE)
        } else {
            v.setViewVisibility(R.id.timer, View.VISIBLE)
            v.setChronometerCountDown(R.id.timer, true)
            v.setChronometer(R.id.timer, SystemClock.elapsedRealtime() + (c.countdownTo - System.currentTimeMillis()), null, true)
        }
        v.setOnClickPendingIntent(R.id.root, Notifications.open(context, c.route))
        ids.forEach { manager.updateAppWidget(it, v) }
    }

    protected fun data(context: Context, key: String) = Config.prefs(context).getString("w_$key", "") ?: ""
    protected fun clock(at: Long) = SimpleDateFormat("HH:mm", Locale.US).format(Date(at))
}

class NextPrayerWidget : QuranlyWidget() {
    override fun content(context: Context): Content {
        val c = Config.load(context)
        val n = c.next() ?: return Content("QURANLY", c.tr("Atur lokasi", "Set location"), "", "prayer")
        return Content(c.tr("Shalat berikutnya", "Next prayer"), "${c.name(n.first)} ${clock(n.second)}", c.place, "prayer")
    }
}

class CountdownWidget : QuranlyWidget() {
    override fun content(context: Context): Content {
        val c = Config.load(context)
        val n = c.next() ?: return Content("QURANLY", c.tr("Atur lokasi", "Set location"), "", "prayer")
        return Content(c.tr("Menuju ${c.name(n.first)}", "Until ${c.name(n.first)}"), "", clock(n.second), "prayer", n.second)
    }
}

class ProgressWidget : QuranlyWidget() {
    override fun content(context: Context) = Content(data(context, "journeyTitle"), data(context, "progress"), data(context, "juz"), "journey")
}

class TargetWidget : QuranlyWidget() {
    override fun content(context: Context) = Content(data(context, "todayTitle"), data(context, "juz"), data(context, "target"), "journey")
}

class ContinueWidget : QuranlyWidget() {
    override fun content(context: Context) = Content(data(context, "continueTitle"), data(context, "continue"), "QURANLY", "continue")
}

object Widgets {
    private val providers = listOf(
        NextPrayerWidget::class.java, CountdownWidget::class.java, ProgressWidget::class.java,
        TargetWidget::class.java, ContinueWidget::class.java,
    )

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        providers.forEach {
            val ids = manager.getAppWidgetIds(ComponentName(context, it))
            if (ids.isNotEmpty()) it.getDeclaredConstructor().newInstance().onUpdate(context, manager, ids)
        }
    }
}
