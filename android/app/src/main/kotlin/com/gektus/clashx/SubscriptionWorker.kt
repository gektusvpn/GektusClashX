package com.gektus.clashx

import android.content.Context
import android.provider.Settings
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.gektus.clashx.common.SavedParams
import com.gektus.clashx.plugins.AppPlugin
import com.gektus.clashx.plugins.ServicePlugin
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.util.concurrent.TimeUnit

/** No subscription URL, credentials or profile data in WorkManager's database. */
class SubscriptionWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    companion object {
        private const val NAME = "subscription-refresh"
        private const val CHANNEL = "com.gektus.clashx/subscriptions"
        private const val DEADLINE = "deadline"

        // Accessed only on the main thread. Never let two engines publish a profile.
        private var background: SubscriptionWorker? = null

        private fun schedule(context: Context, deadline: Long?) {
            val manager = WorkManager.getInstance(context)
            context.getSharedPreferences(NAME, Context.MODE_PRIVATE).edit()
                .putLong(DEADLINE, deadline ?: Long.MAX_VALUE).apply()
            if (deadline == null) {
                manager.cancelUniqueWork(NAME)
                return
            }
            val request = PeriodicWorkRequestBuilder<SubscriptionWorker>(30, TimeUnit.MINUTES)
                .setInitialDelay(30, TimeUnit.MINUTES)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
                .build()
            manager.enqueueUniquePeriodicWork(NAME, ExistingPeriodicWorkPolicy.KEEP, request)
        }

        fun attachDeviceId(context: Context, engine: FlutterEngine) {
            MethodChannel(engine.dartExecutor.binaryMessenger, "com.gektus.clashx/device_id")
                .setMethodCallHandler { call, result ->
                    if (call.method == "getAndroidId") {
                        try {
                            result.success(Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID))
                        } catch (e: Exception) {
                            result.error("ANDROID_ID_ERROR", e.message, null)
                        }
                    } else result.notImplemented()
                }
        }

        fun attachUI(context: Context, engine: FlutterEngine) {
            attachDeviceId(context, engine)
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "foreground" -> {
                        val worker = background
                        if (worker == null) {
                            result.success(null)
                        } else {
                            // Downloads are disposable. Once the journal is being applied,
                            // let that transaction finish before the UI reads preferences.
                            worker.waiters.add(result)
                            if (!worker.applying) worker.finished.complete(false)
                        }
                    }
                    "schedule" -> {
                        try {
                            schedule(context, (call.arguments as? Number)?.toLong())
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SCHEDULE", e.javaClass.simpleName, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private val finished = CompletableDeferred<Boolean>()
    private val waiters = mutableListOf<MethodChannel.Result>()
    private var applying = false

    override suspend fun doWork(): Result = withContext(Dispatchers.Main.immediate) {
        val deadline = applicationContext.getSharedPreferences(NAME, Context.MODE_PRIVATE)
            .getLong(DEADLINE, Long.MAX_VALUE)
        if (deadline > System.currentTimeMillis()) return@withContext Result.success()
        val retry = try {
            withTimeoutOrNull(TimeUnit.MINUTES.toMillis(8)) {
                val ui = GlobalState.flutterEngine
                if (ui != null) {
                    MethodChannel(ui.dartExecutor.binaryMessenger, CHANNEL)
                        .invokeMethod("refresh", null, object : MethodChannel.Result {
                            override fun success(result: Any?) { finished.complete(result == true) }
                            override fun error(code: String, message: String?, details: Any?) { finished.complete(true) }
                            override fun notImplemented() { finished.complete(true) }
                        })
                    finished.await()
                } else {
                    refreshRunningTunnel()
                }
            } ?: true
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            true
        }
        if (retry && runAttemptCount < 3) Result.retry() else Result.success()
    }

    private suspend fun refreshRunningTunnel(): Boolean {
        if (!SavedParams.isVpnActive()) return false
        Service.bind()
        val state = Service.fetchServiceState() ?: return true
        if (!state.isRunning || GlobalState.flutterEngine != null) return false
        if (background != null) return true
        val engine = FlutterEngine(applicationContext)
        background = this
        try {
            attachDeviceId(applicationContext, engine)
            NotifyChannel(applicationContext, engine)
            engine.plugins.add(AppPlugin())
            engine.plugins.add(ServicePlugin())
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "beginApply" -> {
                        applying = GlobalState.flutterEngine == null && !finished.isCompleted && SavedParams.isVpnActive()
                        result.success(applying)
                    }
                    "done" -> {
                        val next = call.argument<Number>("next")?.toLong()
                        if (next != null && next > System.currentTimeMillis()) {
                            applicationContext.getSharedPreferences(NAME, Context.MODE_PRIVATE)
                                .edit().putLong(DEADLINE, next).apply()
                        }
                        result.success(null)
                        finished.complete(call.argument<Boolean>("retry") == true)
                    }
                    else -> result.notImplemented()
                }
            }
            val loader = FlutterInjector.instance().flutterLoader()
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "refreshSubscription")
            )
            return finished.await()
        } finally {
            background = null
            try {
                engine.destroy()
            } finally {
                waiters.forEach { it.success(null) }
                waiters.clear()
            }
        }
    }
}
