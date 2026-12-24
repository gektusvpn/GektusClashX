package com.gektus.clashx

import android.content.*
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.work.*
import com.gektus.clashx.common.notify.NotifySync
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.*

class NotifyWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        runCatching { NotifySync.sync("worker") }
        return Result.success()
    }

    companion object {
        private const val NAME = "gektus_notify_sync"

        fun schedule(app: Context) {
            val wm = WorkManager.getInstance(app)
            if (!NotifySync.background()) {
                wm.cancelUniqueWork(NAME)
                return
            }
            val job =
                PeriodicWorkRequestBuilder<NotifyWorker>(30, TimeUnit.MINUTES)
                    .setInitialDelay(30, TimeUnit.MINUTES)
                    .setConstraints(
                        Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()
                    )
                    .build()
            wm.enqueueUniquePeriodicWork(NAME, ExistingPeriodicWorkPolicy.KEEP, job)
        }
    }
}

class NotifyChannel(
    private val app: Context,
    engine: FlutterEngine,
    private val ui: Boolean = false,
) {
    private val channel =
        MethodChannel(engine.dartExecutor.binaryMessenger, "com.gektus.clashx/notify")
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var pending: String? = null
    private val receiver =
        object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action == NotifySync.CHANGED) channel.invokeMethod("changed", null)
            }
        }

    fun receive(intent: Intent?) {
        val prefix = "com.gektus.clashx.NOTICE."
        val action = intent?.action ?: return
        if (!action.startsWith(prefix)) return
        val target = action.removePrefix(prefix)
        if (!Regex("[a-f0-9]{64}\\.(?:\\*|[a-zA-Z0-9._-]{1,128})").matches(target)) return
        intent.action = null
        pending = target
        channel.invokeMethod("changed", null)
    }

    fun dispose() {
        if (ui) {
            app.unregisterReceiver(receiver)
            NotifySync.owner(false)
        }
        scope.cancel()
        channel.setMethodCallHandler(null)
    }

    init {
        if (ui)
            ContextCompat.registerReceiver(
                app,
                receiver,
                IntentFilter(NotifySync.CHANGED),
                ContextCompat.RECEIVER_NOT_EXPORTED,
            )
        channel.setMethodCallHandler { call, result ->
            scope.launch {
                try {
                    when (call.method) {
                        "tap" -> {
                            result.success(pending)
                            pending = null
                        }
                        "settings" -> {
                            val intent =
                                if (Build.VERSION.SDK_INT >= 26)
                                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, app.packageName)
                                else
                                    Intent(
                                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                        android.net.Uri.parse("package:${app.packageName}"),
                                    )
                            app.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(null)
                        }
                        else -> {
                            val value =
                                withContext(Dispatchers.IO) {
                                    when (call.method) {
                                        "owner" -> NotifySync.owner(call.arguments == true)
                                        "configure" -> {
                                            NotifySync.configure(
                                                call.argument("source"),
                                                call.argument<List<String>>("allowed").orEmpty(),
                                                call.argument<String>("version")!!,
                                            )
                                            NotifyWorker.schedule(app)
                                        }
                                        "set" -> {
                                            NotifySync.set(
                                                call.argument<String>("key")!!,
                                                call.argument<Boolean>("value")!!,
                                            )
                                            NotifyWorker.schedule(app)
                                        }
                                        "mark" ->
                                            NotifySync.mark(
                                                call.argument<String>("key")!!,
                                                call.argument("id"),
                                                call.argument<Number>("revision")!!.toLong(),
                                                call.argument<String>("field")!!,
                                            )
                                        "refresh" -> NotifySync.sync(call.arguments as String)
                                        "snapshot" ->
                                            return@withContext NotifySync.snapshot(
                                                call.arguments as? String
                                            )
                                        else -> error("Unknown operation")
                                    }
                                    null
                                }
                            result.success(value)
                        }
                    }
                } catch (e: Exception) {
                    result.error("NOTIFY_UNAVAILABLE", null, null)
                }
            }
        }
    }
}
