package com.dreamloom.idle

import android.app.Activity
import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import android.widget.FrameLayout
import android.widget.RemoteViews
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The home-screen widget: the sleeping town and its dream jar, which fills
 * while the player is away. The game says from when to when as it is left
 * (GameController._showJar); the widget needs nothing else and never
 * starts the game by itself.
 */
class JarWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        try {
            draw(context.applicationContext, manager, ids)
        } catch (e: Exception) {
            Log.w(TAG, "not drawn", e)
        }
    }

    /** The last one was taken off: nothing to wake up for. */
    override fun onDisabled(context: Context) {
        try {
            atFull(context.applicationContext, 0)
        } catch (e: Exception) {
            Log.w(TAG, "alarm not dropped", e)
        }
    }

    companion object {
        const val TAG = "DreamloomWidget"
        private const val PREFS = "jar_widget"
        private const val OPEN = 300
        private const val FULL = 301

        // Where the glass begins and ends in the picture, in ten-thousandths.
        private const val BOTTOM = 1250
        private const val TOP = 7400

        private fun prefs(app: Context) = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun save(app: Context, look: Map<*, *>) {
            prefs(app).edit()
                .putLong("start", (look["start"] as? Number)?.toLong() ?: 0)
                .putLong("full", (look["full"] as? Number)?.toLong() ?: 0)
                .putString("filling", look["filling"] as? String)
                .putString("ready", look["ready"] as? String)
                .putString("empty", look["empty"] as? String)
                .apply()
            val manager = AppWidgetManager.getInstance(app) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(app, JarWidget::class.java))
            if (ids.isNotEmpty()) draw(app, manager, ids)
        }

        private fun draw(app: Context, manager: AppWidgetManager, ids: IntArray) {
            val now = System.currentTimeMillis()
            manager.updateAppWidget(ids, views(app, now))
            val full = prefs(app).getLong("full", 0)
            atFull(app, if (full > now) full else 0)
        }

        fun views(app: Context, now: Long): RemoteViews {
            val p = prefs(app)
            val start = p.getLong("start", 0)
            val full = p.getLong("full", 0)
            val share = when {
                full <= start -> 0.0
                else -> ((now - start).toDouble() / (full - start)).coerceIn(0.0, 1.0)
            }
            val line = when {
                full <= start -> p.getString("empty", null)
                share >= 1 -> p.getString("ready", null)
                else -> p.getString("filling", null)
            } ?: app.getString(R.string.widget_name)
            val views = RemoteViews(app.packageName, R.layout.widget_jar)
            views.setInt(
                R.id.widget_light,
                "setImageLevel",
                if (share <= 0) 0 else (BOTTOM + share * (TOP - BOTTOM)).toInt(),
            )
            views.setTextViewText(R.id.widget_line, line)
            views.setOnClickPendingIntent(
                android.R.id.background,
                PendingIntent.getActivity(
                    app,
                    OPEN,
                    Intent(app, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            return views
        }

        /**
         * Draws once more when the jar is full, as soon as the phone is
         * awake after [at]; 0 drops it. The hourly update does the rest.
         */
        private fun atFull(app: Context, at: Long) {
            val intent = Intent(app, JarWidget::class.java)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(
                    AppWidgetManager.EXTRA_APPWIDGET_IDS,
                    AppWidgetManager.getInstance(app)
                        .getAppWidgetIds(ComponentName(app, JarWidget::class.java)),
                )
            val pending = PendingIntent.getBroadcast(
                app,
                FULL,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val alarms = app.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (at > 0) alarms.set(AlarmManager.RTC, at + 1000, pending) else alarms.cancel(pending)
        }

        /**
         * For tool/apk_smoke.sh: builds the widget as a home screen would.
         * A view that home screens refuse fails here, not on a phone.
         */
        fun check(app: Context) {
            try {
                val view = views(app, System.currentTimeMillis()).apply(app, FrameLayout(app))
                Log.i(TAG, "widget drawn: ${view.findViewById<android.widget.TextView>(R.id.widget_line).text}")
            } catch (e: Exception) {
                Log.e(TAG, "widget broken", e)
            }
        }
    }
}

/** The game's side of the widget (lib/services/home_widget_service.dart). */
class WidgetBridge(activity: Activity, messenger: BinaryMessenger) {
    init {
        val app = activity.applicationContext
        MethodChannel(messenger, "com.dreamloom.idle/widget").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "show" -> {
                        JarWidget.save(app, call.arguments as? Map<*, *> ?: emptyMap<Any, Any>())
                        result.success(null)
                    }
                    "canPin" -> result.success(canPin(app))
                    "pin" -> {
                        if (canPin(app) && Build.VERSION.SDK_INT >= 26) {
                            AppWidgetManager.getInstance(app).requestPinAppWidget(
                                ComponentName(app, JarWidget::class.java),
                                null,
                                null,
                            )
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                Log.w(JarWidget.TAG, "${call.method} failed", e)
                result.error("failed", e.message, null)
            }
        }
    }

    /** Not offered again to somebody who has it. */
    private fun canPin(app: Context): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val manager = AppWidgetManager.getInstance(app) ?: return false
        return manager.isRequestPinAppWidgetSupported &&
            manager.getAppWidgetIds(ComponentName(app, JarWidget::class.java)).isEmpty()
    }
}
