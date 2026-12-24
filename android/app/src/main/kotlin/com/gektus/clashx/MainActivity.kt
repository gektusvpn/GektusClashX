package com.gektus.clashx

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.appcompat.app.AppCompatDelegate
import androidx.core.app.NotificationManagerCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.gektus.clashx.plugins.AppPlugin
import com.gektus.clashx.plugins.ServicePlugin
import com.gektus.clashx.plugins.TilePlugin
import com.gektus.clashx.service.modules.NotificationModule
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import org.json.JSONObject

class MainActivity : FlutterActivity() {

    private var notices: NotifyChannel? = null

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        notices?.receive(intent)
    }

    private var boundEngine: FlutterEngine? = null
    private var notificationsEnabled = false

    override fun onResume() {
        super.onResume()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        // Covers both the permission dialog and returning from system settings.
        val enabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
        if (notificationsEnabled != enabled) {
            notificationsEnabled = enabled
            sendBroadcast(Intent(NotificationModule.PERMISSION_CHANGED).setPackage(packageName))
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        applyAppTheme()
        installSplashScreen()
        super.onCreate(savedInstanceState)
        // High refresh rate is driven from Dart via the flutter_displaymode package
        // (see main.dart) — it pins the fastest mode at the current resolution and
        // handles the OEM quirks that a hand-rolled preferredDisplayModeId missed.
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        notices = NotifyChannel(applicationContext, flutterEngine, ui = true)
        notices?.receive(intent)
        SubscriptionWorker.attachUI(applicationContext, flutterEngine)

        val appPlugin = AppPlugin()
        flutterEngine.plugins.add(appPlugin)
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        boundEngine = flutterEngine
        GlobalState.flutterEngine = flutterEngine

        appPlugin.requestNotificationsPermission()
        GlobalState.syncStatus()
    }

    override fun onDestroy() {
        // Clear the global pointer only if it still references THIS activity's
        // engine. During recreation (theme change, OEM relaunch) the new
        // activity's configureFlutterEngine can run before this onDestroy; an
        // unconditional null would wipe the live new engine, forcing tile/widget
        // actions onto the headless path while a UI is actually on screen.
        if (GlobalState.flutterEngine === boundEngine) {
            GlobalState.flutterEngine = null
        }
        notices?.dispose()
        notices = null
        boundEngine = null
        super.onDestroy()
    }

    private fun applyAppTheme() {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val configJson = prefs.getString("flutter.config", null)
            val themeMode = configJson
                ?.let { JSONObject(it).optJSONObject("themeProps")?.optString("themeMode", "ThemeMode.system") }
                ?: "ThemeMode.system"
            when {
                themeMode.contains("light", ignoreCase = true) ->
                    AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO)
                themeMode.contains("dark", ignoreCase = true) ->
                    AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES)
                else ->
                    AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM)
            }
        } catch (_: Exception) {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM)
        }
    }
}
