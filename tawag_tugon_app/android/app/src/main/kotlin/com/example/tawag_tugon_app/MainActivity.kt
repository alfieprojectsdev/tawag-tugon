package com.example.tawag_tugon_app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.telecom.TelecomManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tawag_tugon/dialer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "dial" -> {
                        val number = call.argument<String>("number")
                        result.success(!number.isNullOrEmpty() && openDialer(number))
                    }
                    "share" -> {
                        val text = call.argument<String>("text")
                        result.success(!text.isNullOrEmpty() && shareText(text))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Android's share sheet with plain text, so a number can go straight
    // into a Messenger or Viber group chat.
    private fun shareText(text: String): Boolean {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        return try {
            startActivity(Intent.createChooser(send, null))
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    // Opens the phone's default dialer pre-filled with `number` (commas and
    // semicolons are kept as post-dial pauses/waits). Viber, Zoom and others
    // also accept ACTION_DIAL, which makes Android show an "Open with"
    // chooser; aiming at the default dialer skips that extra tap. Needs no
    // permission: ACTION_DIAL never places the call by itself.
    private fun openDialer(number: String): Boolean {
        val intent = Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", number, null))
        val dialer = getSystemService(TelecomManager::class.java)?.defaultDialerPackage
        if (dialer != null) {
            intent.setPackage(dialer)
            try {
                startActivity(intent)
                return true
            } catch (e: ActivityNotFoundException) {
                intent.setPackage(null)
            }
        }
        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }
}
