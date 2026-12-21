package com.saaradhigo.rider

import android.content.pm.PackageManager
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterFragmentActivity
import android.os.Bundle
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        NotificationChannels.create(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The app draws its branded placeholder map unless a real key was built in.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "saaradhigo/maps")
            .setMethodCallHandler { call, result ->
                if (call.method == "hasKey") result.success(hasMapsKey())
                else result.notImplemented()
            }
        // The SIM's country picks the sign-in country on a fresh install. No
        // permission is needed for this call; empty when there is no SIM.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "saaradhigo/sim")
            .setMethodCallHandler { call, result ->
                val tm = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
                val iso = try {
                    when (call.method) {
                        "simCountry" -> tm?.simCountryIso
                        "networkCountry" -> tm?.networkCountryIso
                        else -> null
                    }
                } catch (e: Exception) {
                    null
                }
                if (call.method == "simCountry" || call.method == "networkCountry") {
                    result.success(iso.orEmpty())
                } else result.notImplemented()
            }
    }

    @Suppress("DEPRECATION")
    private fun hasMapsKey(): Boolean {
        val key = try {
            packageManager
                .getApplicationInfo(packageName, PackageManager.GET_META_DATA)
                .metaData?.getString("com.google.android.geo.API_KEY")
        } catch (e: Exception) {
            null
        }?.trim().orEmpty()
        return key.isNotEmpty() &&
            !key.startsWith("\${") &&
            !key.contains("YOUR_", ignoreCase = true) &&
            !key.contains("PLACEHOLDER", ignoreCase = true)
    }
}
