package com.dreamloom.idle

import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Small bridges so the game needs no extra Flutter packages:
 *  - links: opens a web page (privacy policy, store page) in the browser.
 *  - referrer: reads the Play Install Referrer once, for invite codes.
 *  - device: Android version and memory, to pick the sprite quality.
 * Notifications live in [NudgeBridge], the home-screen widget in [JarWidget].
 * Cloud save (Play Games saved games) lives in [CloudSaveBridge].
 */
class MainActivity : FlutterActivity() {
    private var nudges: NudgeBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The volume keys change the game's sound even while it is quiet.
        volumeControlStream = AudioManager.STREAM_MUSIC
        if (intent?.getBooleanExtra("widget_check", false) == true) {
            JarWidget.check(applicationContext)
        }
    }

    /** A tap on a notification while the game is open: see [NudgeBridge]. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (nudges?.onPermissionResult(requestCode, grantResults) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "com.dreamloom.idle/links").setMethodCallHandler { call, result ->
            if (call.method != "open") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val url = call.arguments as? String
            if (url == null || !(url.startsWith("https://") || url.startsWith("market://"))) {
                result.error("bad-url", "Only https and market links open", null)
                return@setMethodCallHandler
            }
            try {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                result.success(null)
            } catch (e: ActivityNotFoundException) {
                result.error("no-browser", e.message, null)
            }
        }

        CloudSaveBridge(this, messenger)

        MethodChannel(messenger, "com.dreamloom.idle/review").setMethodCallHandler { call, result ->
            if (call.method != "ask") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            askForReview(OnceResult(result))
        }

        nudges = NudgeBridge(this, messenger)
        WidgetBridge(this, messenger)

        MethodChannel(messenger, "com.dreamloom.idle/device").setMethodCallHandler { call, result ->
            if (call.method != "info") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                val mem = ActivityManager.MemoryInfo()
                am.getMemoryInfo(mem)
                result.success(
                    mapOf(
                        "sdk" to Build.VERSION.SDK_INT,
                        "totalRam" to mem.totalMem,
                        "lowRam" to am.isLowRamDevice,
                    )
                )
            } catch (e: Exception) {
                result.error("no-info", e.message, null)
            }
        }

        MethodChannel(messenger, "com.dreamloom.idle/referrer").setMethodCallHandler { call, result ->
            if (call.method != "getReferrer") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            readReferrer(result)
        }
    }

    /** Play's review window. Play decides whether it shows; the answer is
     * the same either way. */
    private fun askForReview(result: OnceResult) {
        try {
            val manager = ReviewManagerFactory.create(this)
            manager.requestReviewFlow().addOnCompleteListener { asked ->
                if (!asked.isSuccessful || isFinishing || isDestroyed) {
                    result.success(null)
                    return@addOnCompleteListener
                }
                try {
                    manager.launchReviewFlow(this, asked.result)
                        .addOnCompleteListener { result.success(null) }
                } catch (_: Exception) {
                    result.success(null)
                }
            }
        } catch (_: Exception) {
            result.success(null)
        }
    }

    private fun readReferrer(raw: MethodChannel.Result) {
        // Once only, on the main thread, from whichever callback comes first.
        val result = OnceResult(raw)
        val client = try {
            InstallReferrerClient.newBuilder(applicationContext).build()
        } catch (_: Exception) {
            return result.success(null)
        }
        fun answer(value: String?) {
            result.success(value)
            try { client.endConnection() } catch (_: Exception) {}
        }
        try {
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(code: Int) {
                    if (code == InstallReferrerClient.InstallReferrerResponse.OK) {
                        try {
                            answer(client.installReferrer.installReferrer)
                        } catch (_: Exception) {
                            answer(null)
                        }
                    } else {
                        answer(null)
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    answer(null)
                }
            })
        } catch (_: Exception) {
            answer(null)
        }
    }
}
