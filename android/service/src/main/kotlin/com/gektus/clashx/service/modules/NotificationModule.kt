package com.gektus.clashx.service.modules

import android.app.Notification
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.net.VpnService
import android.os.Build
import androidx.core.app.NotificationManagerCompat
import com.gektus.clashx.common.GlobalState
import com.gektus.clashx.common.R
import com.gektus.clashx.common.SavedParams
import com.gektus.clashx.common.buildServiceNotification
import com.gektus.clashx.common.ensureNotificationChannel
import com.gektus.clashx.common.registerReceiverCompat
import com.gektus.clashx.common.startForegroundSafely
import com.gektus.clashx.service.Module
import com.gektus.clashx.service.State
import com.gektus.clashx.service.StateHub
import com.gektus.clashx.service.models.NotificationParams
import java.util.Locale
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch

private fun Service.notification(params: NotificationParams, running: Boolean): Notification {
    val strings = if (params.locale.isBlank()) this else {
        createConfigurationContext(Configuration(resources.configuration).apply {
            setLocale(Locale.forLanguageTag(params.locale))
        })
    }
    val status = when {
        !running -> R.string.notification_starting
        this is VpnService -> R.string.notification_vpn_on
        else -> R.string.notification_proxy_on
    }
    return buildServiceNotification(
        iconRes = com.gektus.clashx.service.R.drawable.ic_notification,
        status = strings.getString(status),
        profile = params.title,
        stopLabel = params.stopText.ifBlank { strings.getString(R.string.notification_stop) },
    )
}

// Required immediately, including for a tile/boot start without a Flutter engine.
internal fun Service.promoteToForeground(): Boolean {
    ensureNotificationChannel()
    val params = State.notificationParamsFlow.value
    val initial = if (params.title == "GektusClashX") {
        params.copy(title = SavedParams.loadNotificationTitle())
    } else params
    val fgType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
    } else 0
    return startForegroundSafely(
        GlobalState.NOTIFICATION_ID, notification(initial, StateHub.running.value), fgType,
    )
}

class NotificationModule(service: Service) : Module(service) {
    companion object {
        const val PERMISSION_CHANGED = "com.gektus.clashx.service.NOTIFICATION_PERMISSION_CHANGED"
    }

    private var paramsJob: Job? = null
    private val permitted = MutableStateFlow(true)
    private val permissionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            permitted.value = NotificationManagerCompat.from(service).areNotificationsEnabled()
        }
    }

    override suspend fun install() {
        service.promoteToForeground()
        // A foreground notification suppressed before the grant is not replayed by Android.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            service.registerReceiverCompat(permissionReceiver, IntentFilter(PERMISSION_CHANGED))
            permitted.value = NotificationManagerCompat.from(service).areNotificationsEnabled()
        }
        paramsJob = CoroutineScope(Dispatchers.Default).launch {
            val manager = service.getSystemService(NotificationManager::class.java)
            combine(State.notificationParamsFlow, StateHub.running, permitted) { params, running, enabled ->
                if (running && enabled) params else null
            }.collect { params ->
                if (params != null) {
                    manager.notify(GlobalState.NOTIFICATION_ID, service.notification(params, true))
                }
            }
        }
    }

    override suspend fun uninstall() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            runCatching { service.unregisterReceiver(permissionReceiver) }
        }
        paramsJob?.cancelAndJoin()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            service.stopForeground(Service.STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            service.stopForeground(true)
        }
    }
}
