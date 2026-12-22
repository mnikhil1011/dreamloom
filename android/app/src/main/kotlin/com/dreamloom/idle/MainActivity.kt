package com.dreamloom.idle

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Two small bridges so the game needs no extra Flutter packages:
 *  - links: opens a web page (privacy policy, store page) in the browser.
 *  - referrer: reads the Play Install Referrer once, for invite codes.
 * Cloud save (Play Games saved games) lives in [CloudSaveBridge].
 */
class MainActivity : FlutterActivity() {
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

        MethodChannel(messenger, "com.dreamloom.idle/referrer").setMethodCallHandler { call, result ->
            if (call.method != "getReferrer") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            readReferrer(result)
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
