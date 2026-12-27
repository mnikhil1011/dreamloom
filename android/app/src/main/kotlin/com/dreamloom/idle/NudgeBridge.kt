package com.dreamloom.idle

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import java.util.Calendar
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Opt-in notifications. The game plans them (lib/game/engine/nudges.dart)
 * when the player leaves, and clears them when they return. Alarms are
 * inexact, so no exact-alarm permission is needed; a restart of the phone
 * drops them, which only costs a nudge.
 */
class NudgeBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private var asking: OnceResult? = null

    init {
        MethodChannel(messenger, "com.dreamloom.idle/nudges").setMethodCallHandler { call, raw ->
            val result = OnceResult(raw)
            try {
                when (call.method) {
                    "ask" -> ask(result)
                    "schedule" -> {
                        schedule(call.arguments as? List<*> ?: emptyList<Any>())
                        result.success(null)
                    }
                    "opened" -> result.success(opened())
                    else -> raw.notImplemented()
                }
            } catch (e: Exception) {
                Log.w(TAG, "${call.method} failed", e)
                result.error("failed", e.message)
            }
        }
    }

    /**
     * Where the notification that opened the game leads. Told once; an
     * old one brought back from the recent apps doesn't count.
     */
    private fun opened(): String? {
        val intent = activity.intent ?: return null
        val place = intent.getStringExtra(PLACE) ?: return null
        intent.removeExtra(PLACE)
        val old = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (old) null else place
    }

    private fun manager(): NotificationManager =
        activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun ask(result: OnceResult) {
        if (Build.VERSION.SDK_INT >= 33 &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            asking?.success(false)
            asking = result
            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST)
            return
        }
        result.success(manager().areNotificationsEnabled())
    }

    /** MainActivity passes the answer to Android's prompt on. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST) return false
        asking?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        asking = null
        return true
    }

    private fun pending(id: Int, intent: Intent, flags: Int): PendingIntent? =
        PendingIntent.getBroadcast(
            activity.applicationContext,
            id,
            intent,
            flags or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun schedule(nudges: List<*>) {
        val app = activity.applicationContext
        val alarms = app.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (id in 0 until KINDS) {
            pending(id, Intent(app, NudgeReceiver::class.java), PendingIntent.FLAG_NO_CREATE)?.let {
                alarms.cancel(it)
                it.cancel()
            }
        }
        // Back in the game: a shown nudge has done its job.
        if (nudges.isEmpty()) {
            for (id in 0 until KINDS) manager().cancel(id)
        }
        for (n in nudges) {
            val nudge = n as? Map<*, *> ?: continue
            val id = (nudge["id"] as? Number)?.toInt() ?: continue
            val at = (nudge["at"] as? Number)?.toLong() ?: continue
            if (id !in 0 until KINDS) continue
            val intent = Intent(app, NudgeReceiver::class.java)
                .putExtra("id", id)
                .putExtra("title", nudge["title"] as? String ?: "")
                .putExtra("body", nudge["body"] as? String ?: "")
                .putExtra(PLACE, nudge["place"] as? String)
                .putExtra("until", (nudge["until"] as? Number)?.toLong() ?: Long.MAX_VALUE)
            pending(id, intent, PendingIntent.FLAG_UPDATE_CURRENT)?.let {
                alarms.set(AlarmManager.RTC, at, it)
            }
        }
    }

    companion object {
        private const val TAG = "DreamloomNudges"
        private const val REQUEST = 4107
        private const val KINDS = 9
        const val PLACE = "place"
    }
}

/** Shows one planned notification; a tap on it opens the game. */
class NudgeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            // Too late to be of use (a league that is over).
            if (System.currentTimeMillis() >= intent.getLongExtra("until", Long.MAX_VALUE)) return
            if (!waitForMorning(context, intent)) show(context, intent)
        } catch (e: Exception) {
            Log.w("DreamloomNudges", "not shown", e)
        }
    }

    /**
     * Inexact alarms can come late: a sleeping phone holds them until it
     * wakes. One that would show at night is set again for 08:00, so
     * "never at night" holds. The hours match Nudges in nudges.dart.
     */
    private fun waitForMorning(context: Context, intent: Intent): Boolean {
        val morning = Calendar.getInstance()
        val hour = morning.get(Calendar.HOUR_OF_DAY)
        if (hour in QUIET_TO until QUIET_FROM) return false
        if (hour >= QUIET_FROM) morning.add(Calendar.DAY_OF_MONTH, 1)
        morning.set(Calendar.HOUR_OF_DAY, QUIET_TO)
        morning.set(Calendar.MINUTE, 0)
        morning.set(Calendar.SECOND, 0)
        val app = context.applicationContext
        // The same id and target as in NudgeBridge, so a return to the game
        // still cancels it.
        val again = PendingIntent.getBroadcast(
            app,
            intent.getIntExtra("id", 0),
            Intent(app, NudgeReceiver::class.java).putExtras(intent),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        (app.getSystemService(Context.ALARM_SERVICE) as AlarmManager)
            .set(AlarmManager.RTC, morning.timeInMillis, again)
        return true
    }

    private fun show(context: Context, intent: Intent) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    context.getString(R.string.nudge_channel),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val id = intent.getIntExtra("id", 0)
        val open = PendingIntent.getActivity(
            context,
            100 + id,
            Intent(context, MainActivity::class.java)
                .putExtra(NudgeBridge.PLACE, intent.getStringExtra(NudgeBridge.PLACE))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.notify(
            id,
            builder
                .setSmallIcon(R.drawable.ic_nudge)
                .setContentTitle(intent.getStringExtra("title"))
                .setContentText(intent.getStringExtra("body"))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    companion object {
        private const val CHANNEL = "nudges"
        private const val QUIET_FROM = 22
        private const val QUIET_TO = 8
    }
}
