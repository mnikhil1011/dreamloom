package com.dreamloom.idle

import android.app.Activity
import android.util.Log
import com.google.android.gms.games.PlayGames
import com.google.android.gms.games.PlayGamesSdk
import com.google.android.gms.games.SnapshotsClient
import com.google.android.gms.games.snapshot.SnapshotMetadataChange
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play Games saved games, for cloud save.
 *
 * Play Games only starts when the build has a Play Games app id
 * (game_services_project_id, set at build time). Without one every call
 * answers "not available", so a build without Play Games behaves exactly
 * as before and can never crash on start.
 */
class CloudSaveBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.dreamloom.idle/cloud")
    private val configured: Boolean
    private var started = false

    init {
        configured = try {
            activity.getString(R.string.game_services_project_id).trim().matches(Regex("\\d{6,}"))
        } catch (_: Exception) {
            false
        }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(start())
                "signIn" -> signIn(call.argument<Boolean>("interactive") == true, result)
                "load" -> load(result)
                "save" -> save(
                    call.argument<String>("data") ?: "",
                    call.argument<String>("description") ?: "",
                    (call.argument<Number>("playedMs") ?: 0).toLong(),
                    (call.argument<Number>("progress") ?: 0).toLong(),
                    result,
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun start(): Boolean {
        if (!configured) return false
        if (started) return true
        return try {
            PlayGamesSdk.initialize(activity.applicationContext)
            started = true
            true
        } catch (e: Exception) {
            Log.w(TAG, "Play Games did not start", e)
            false
        }
    }

    private fun signIn(interactive: Boolean, result: MethodChannel.Result) {
        if (!start()) return result.success(false)
        try {
            val client = PlayGames.getGamesSignInClient(activity)
            val task = if (interactive) client.signIn() else client.isAuthenticated()
            task.addOnCompleteListener { t ->
                result.success(t.isSuccessful && t.result?.isAuthenticated() == true)
            }
        } catch (e: Exception) {
            Log.w(TAG, "sign-in failed", e)
            result.success(false)
        }
    }

    private fun load(result: MethodChannel.Result) {
        if (!start()) return result.success(null)
        try {
            val snapshots = PlayGames.getSnapshotsClient(activity)
            snapshots.open(SNAPSHOT, true, SnapshotsClient.RESOLUTION_POLICY_MOST_RECENTLY_MODIFIED)
                .addOnCompleteListener { t ->
                    val snapshot = if (t.isSuccessful) t.result?.data else null
                    if (snapshot == null) {
                        result.error("open-failed", t.exception?.message, null)
                        return@addOnCompleteListener
                    }
                    try {
                        val bytes = snapshot.snapshotContents.readFully()
                        result.success(if (bytes.isEmpty()) null else String(bytes, Charsets.UTF_8))
                    } catch (e: Exception) {
                        result.error("read-failed", e.message, null)
                    } finally {
                        snapshots.discardAndClose(snapshot)
                    }
                }
        } catch (e: Exception) {
            result.error("load-failed", e.message, null)
        }
    }

    private fun save(
        data: String,
        description: String,
        playedMs: Long,
        progress: Long,
        result: MethodChannel.Result,
    ) {
        if (!start()) return result.success(false)
        try {
            val snapshots = PlayGames.getSnapshotsClient(activity)
            snapshots.open(SNAPSHOT, true, SnapshotsClient.RESOLUTION_POLICY_MOST_RECENTLY_MODIFIED)
                .addOnCompleteListener { t ->
                    val snapshot = if (t.isSuccessful) t.result?.data else null
                    if (snapshot == null) {
                        result.success(false)
                        return@addOnCompleteListener
                    }
                    try {
                        snapshot.snapshotContents.writeBytes(data.toByteArray(Charsets.UTF_8))
                        val change = SnapshotMetadataChange.Builder()
                            .setDescription(description)
                            .setPlayedTimeMillis(playedMs)
                            .setProgressValue(progress)
                            .build()
                        snapshots.commitAndClose(snapshot, change)
                            .addOnCompleteListener { c -> result.success(c.isSuccessful) }
                    } catch (e: Exception) {
                        Log.w(TAG, "save failed", e)
                        snapshots.discardAndClose(snapshot)
                        result.success(false)
                    }
                }
        } catch (e: Exception) {
            Log.w(TAG, "save failed", e)
            result.success(false)
        }
    }

    companion object {
        private const val TAG = "DreamloomCloud"
        private const val SNAPSHOT = "dreamloom-main"
    }
}
