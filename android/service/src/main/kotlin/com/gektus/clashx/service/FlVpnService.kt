package com.gektus.clashx.service

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Binder
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import com.gektus.clashx.common.GlobalState
import com.gektus.clashx.common.SavedParams
import com.gektus.clashx.common.promoteToForeground
import com.gektus.clashx.core.Core
import com.gektus.clashx.core.InvokeInterface
import com.gektus.clashx.service.models.VpnOptions
import com.gektus.clashx.service.models.readVpnOptions
import com.gektus.clashx.service.models.toCIDR
import com.gektus.clashx.service.modules.HealthCheckModule
import com.gektus.clashx.service.modules.NetworkObserveModule
import com.gektus.clashx.service.modules.NotificationModule
import com.gektus.clashx.service.modules.SuspendModule
import com.google.gson.Gson
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

class FlVpnService : VpnService(), IBaseService {

    inner class LocalBinder : Binder() {
        val service: FlVpnService = this@FlVpnService
    }

    private val binder = LocalBinder()
    private val gson = Gson()
    @Volatile private var tunActive = false
    @Volatile private var revoked = false
    private var destroying = false
    @Volatile private var appliedRouting: AppliedVpnRouting? = null
    @Volatile override var destroyed = false

    private fun stopForegroundCompat() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    // The foreground notification keeps the process alive but does NOT stop Doze from
    // throttling the core's threads, so the tunnel needs a PARTIAL_WAKE_LOCK — but we
    // hold it only while the device is active. SuspendModule lowers it (setAwake(false))
    // once the system enters Doze so the CPU can deep-sleep, matching upstream's
    // no-permanent-wakelock battery profile, and raises it again on screen-on.
    private val wakeLockLock = Any()
    private var wakeLock: PowerManager.WakeLock? = null

    private fun acquireWakeLock() {
        synchronized(wakeLockLock) {
            if (wakeLock?.isHeld == true) return
            runCatching {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "GektusClashX:vpn-tunnel").apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }.onFailure { GlobalState.log("acquireWakeLock failed: ${it.message}") }
        }
    }

    private fun releaseWakeLock() {
        synchronized(wakeLockLock) {
            runCatching { wakeLock?.takeIf { it.isHeld }?.release() }
            wakeLock = null
        }
    }

    // Driven by SuspendModule from screen/Doze broadcasts. The tunActive re-check and
    // the acquire run under wakeLockLock — the same monitor releaseWakeLock() takes —
    // and handleStop() sets tunActive=false *before* releaseWakeLock(), so a late
    // in-flight broadcast cannot slip a stale re-acquire past teardown (the earlier
    // unsynchronized check left a TOCTOU window where acquire could land after the
    // teardown release). The nested acquire/release re-enter wakeLockLock, which is fine.
    fun setAwake(awake: Boolean) {
        synchronized(wakeLockLock) {
            if (!awake) {
                releaseWakeLock()
                return
            }
            if (!tunActive) return
            acquireWakeLock()
        }
    }

    private val healthCheckModule = HealthCheckModule(this)

    private val loader = moduleLoader {
        install { healthCheckModule }
        install { NetworkObserveModule(it, healthCheckModule) }
        install(::NotificationModule)
        install { SuspendModule(it, healthCheckModule) }
    }

    override fun onCreate() {
        super.onCreate()
        startForegroundCompat()
        handleCreate()
    }

    private fun startForegroundCompat() {
        val promoted = promoteToForeground(
            R.drawable.ic_notification,
            SavedParams.loadNotificationTitle(),
        )
        if (!promoted) {
            // FGS promotion denied (A12+ background restriction, e.g. a STICKY
            // restart). A started-but-not-foregrounded service crashes with
            // ForegroundServiceDidNotStartInTimeException ~10s later, and
            // START_STICKY would turn that into a crash-loop. Stop the started
            // state instead; an in-flight AIDL bind keeps the service alive.
            GlobalState.log("FlVpnService: foreground promotion denied, stopping")
            stopSelf()
        }
    }

    override fun onBind(intent: Intent?): IBinder {
        return if (intent?.action == SERVICE_INTERFACE) super.onBind(intent) ?: binder else binder
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // startForegroundService() imposes a ~5s deadline to call startForeground()
        // on EVERY delivery — including a stop delivered this way (GlobalState /
        // RemoteService send the stop via startForegroundService), and any start
        // that lands on an already-created instance (onCreate, which promotes, only
        // runs on first creation). Promote here every time (idempotent) so the
        // deadline is always met before we branch; missing it is exactly the
        // ForegroundServiceDidNotStartInTimeException crash. If promotion is denied
        // (A12+ background restriction), stop instead of lingering.
        if (!promoteToForeground(
                R.drawable.ic_notification,
                SavedParams.loadNotificationTitle(),
            )
        ) {
            GlobalState.log("FlVpnService: foreground promotion denied in onStartCommand, stopping")
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_STOP) {
            GlobalState.launch {
                State.runLock.withLock { handleStop() }
                // handleStop early-returns when nothing is running — which is exactly
                // the OEM-kill case: MIUI killed :remote, so the recreated process has
                // runTime==0 and handleStop skips clearing the persisted intent flag.
                // The notification stop then only removed the notification while the
                // tile stayed on, the timer kept running and the tunnel resurrected on
                // next app open (StateHub's recovery bias reads isVpnActive()==true).
                // Force the persisted teardown so a notification stop fully stops,
                // matching the quick-settings tile stop even after a kill.
                SavedParams.setVpnActive(false)
                StateHub.publish(StateHub.STOPPED, message = "notification stop")
                if (!destroyed) {
                    stopForegroundCompat()
                    stopSelf()
                }
            }
            return START_NOT_STICKY
        }
        // A null intent here is a START_STICKY auto-restart by the OS (every explicit
        // start — app-driven, tile, boot — passes a non-null Intent). onCreate has
        // already promoted the foreground notification; if there is no VPN to recover,
        // don't let that notification linger over a non-running core (the
        // "hangs-on-forever" orphan after an OEM force-stop). A genuinely-active tunnel
        // (isVpnActive) still falls through to coldStart and is restored.
        if (intent == null && !SavedParams.isVpnActive()) {
            GlobalState.log("FlVpnService: sticky restart with no active VPN, stopping")
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }
        if (State.runTime == 0L) {
            GlobalState.launch { coldStart() }
        }
        return START_STICKY
    }

    companion object {
        const val ACTION_STOP = "com.gektus.clashx.service.STOP"
    }

    private suspend fun coldStart() {
        State.runLock.withLock {
            if (State.runTime != 0L) return@withLock
            StateHub.publish(StateHub.STARTING)
            try {
                coldStartLocked()
            } finally {
                // Every abort path in coldStartLocked stops the service; only a
                // completed start leaves runTime set. Publish the outcome exactly
                // once either way (the finally covers early returns and throws).
                if (State.runTime != 0L) {
                    StateHub.publishRunning()
                } else {
                    StateHub.publish(StateHub.STOPPED, message = "cold-start aborted")
                }
            }
        }
    }

    /** Caller must hold [State.runLock]. */
    private suspend fun coldStartLocked() {
        // The OS revoked the tunnel while this cold-start was queued; abort
        // so we don't bring up a tunnel the system is about to tear down.
        if (revoked) {
            GlobalState.log("Always-on: revoked before cold-start, aborting")
            stopForegroundCompat()
            stopSelf()
            return
        }

        if (!SavedParams.isVpnActive()) {
            GlobalState.log("Always-on: vpn not active, staying idle")
            stopForegroundCompat()
            stopSelf()
            return
        }

        val params = SavedParams.loadQuickStartParams() ?: run {
            GlobalState.log("Always-on: no saved params, cannot cold-start")
            stopForegroundCompat()
            stopSelf()
            return
        }

        val restored = runCatching { params.restoreAccessControl(SavedParams::readLegacyAccessControl) }
            .getOrDefault(params)
        val coreResult = withTimeoutOrNull(15_000L) {
            suspendCancellableCoroutine { cont ->
                Core.quickStart(restored.init, restored.setup, restored.state.ifBlank { "{}" }, object : InvokeInterface {
                    override fun onResult(result: String) {
                        if (cont.isActive) cont.resume(result)
                    }
                })
            }
        }

        if (coreResult == null) {
            GlobalState.log("Always-on: quickStart timed out")
            SavedParams.setVpnActive(false)
            runCatching { com.gektus.clashx.core.Core.stopTun() }
            stopForegroundCompat()
            stopSelf()
            return
        }

        if (coreResult.isNotEmpty()) {
            if (coreResult.startsWith("gektusclashx-core-compatibility:")) {
                SavedParams.saveCoreCompatibilityError(coreResult)
            }
            GlobalState.log("Always-on: quickStart returned error, aborting: $coreResult")
            SavedParams.setVpnActive(false)
            runCatching { com.gektus.clashx.core.Core.stopTun() }
            stopForegroundCompat()
            stopSelf()
            return
        }

        State.notificationParamsFlow.value = State.notificationParamsFlow.value.copy(
            title = SavedParams.loadNotificationTitle(),
        )

        runCatching {
            startUsing(readCurrentOptions())
        }.onFailure {
            GlobalState.log("Always-on: handleStart failed: ${it.message}")
            SavedParams.setVpnActive(false)
            runCatching { com.gektus.clashx.core.Core.stopTun() }
            stopForegroundCompat()
            stopSelf()
            return
        }

        State.runTime = SystemClock.uptimeMillis()
        SavedParams.setVpnActive(true)
        GlobalState.log("Always-on cold-start completed, runTime=${State.runTime}")
        // Headless: no Flutter UI exists to drive setUiActive, and the core
        // defaults uiActive=true. Left true, the health-check forwarder keeps
        // every proxy provider's url-test warm — pinging the whole node list over
        // the radio every interval, forever, screen-off. Drop to background
        // cadence now; when a UI later attaches it raises uiActive (true) again.
        runCatching {
            val action =
                """{"id":"uia_${System.currentTimeMillis()}","method":"setUiActive","data":false}"""
            Core.invokeAction(action, object : InvokeInterface {
                override fun onResult(result: String) {}
            })
        }
    }

    override fun onRevoke() {
        // onRevoke runs on the main thread; runBlocking here parks it on the
        // contended State.runLock (held by in-flight start/stop for up to ~15s),
        // which is well past the ANR threshold. Tear down asynchronously instead —
        // the OS removes the tunnel after onRevoke returns regardless.
        synchronized(wakeLockLock) {
            revoked = true
            appliedRouting = null
        }
        GlobalState.launch {
            // No timeout: the lock may be held up to ~15s by an in-flight
            // start/cold-start. A bounded wait here would skip handleStop()
            // entirely and leave a zombie (core alive, wakeLock held,
            // isVpnActive=1, notification up) over a tunnel the OS already pulled.
            // The `revoked` flag makes a queued cold-start abort instead of racing.
            State.runLock.withLock { handleStop() }
            if (!destroyed) {
                stopForegroundCompat()
                stopSelf()
            }
        }
        super.onRevoke()
    }

    override fun onDestroy() {
        synchronized(wakeLockLock) {
            destroying = true
            appliedRouting = null
        }
        // tunActive=false BEFORE releaseWakeLock (mirrors handleStop): SuspendModule's
        // receiver is unregistered only inside loader.stop() below, so until then a
        // SCREEN_ON/DEVICE_IDLE broadcast → setAwake(true) would otherwise see
        // tunActive==true and re-acquire the wakelock past this release, leaking it
        // until the :remote process dies.
        tunActive = false
        releaseWakeLock()
        // Only stop the core TUN if this instance is STILL the owner. A fast
        // off→on may have handed ownership to a newer instance; closing the
        // global tun here (onDestroy is async, not under runLock) would kill the
        // new tunnel and leave a "connected" UI over a dead listener.
        if (State.tunOwner.compareAndSet(this, null)) {
            runCatching { com.gektus.clashx.core.Core.stopTun() }
            // OS-driven destroy of a live tunnel (no handleStop ran): this
            // instance still owned the tun, so nothing newer is running — zero
            // runTime so handleDestroy() below reports an honest STOPPED.
            State.runTime = 0L
        }
        runCatching { runBlocking { withTimeoutOrNull(3000L) { loader.stop() } } }
        handleDestroy()
        super.onDestroy()
    }

    private fun readCurrentOptions() = gson.readVpnOptions(Core.getAndroidVpnOptions())

    override suspend fun handleStart(options: VpnOptions) {
        // VPN consent can outlive a profile change. Use the confirmed core
        // options at establishment, with the explicit user policy from Flutter.
        startUsing(readCurrentOptions().copy(accessControl = options.accessControl))
    }

    private suspend fun startUsing(options: VpnOptions) {
        appliedRouting = null
        State.options = options
        val builder = Builder()
            .setSession("GektusClashX")
        val ip = IpRouting.from(options)
        ip.requireStartable()
        // Host addresses prevent a connected subnet route from bypassing
        // explicit exclusions. The Go listener owns the internal DNS peers.
        ip.ipv4Address?.let { builder.addAddress(numericAddress(it.substringBefore('/')), 32) }
        ip.ipv6Address?.let { builder.addAddress(numericAddress(it.substringBefore('/')), 128) }
        builder.addDnsServer(numericAddress(ip.dnsAddress))
        for (route in ip.routes) {
            val (address, prefix) = requireNotNull(route.toCIDR()) { "Invalid VPN route: $route" }
            builder.addRoute(numericAddress(address), prefix)
        }

        val apps = resolveAppRouting(options)
        val applied = AppliedVpnRouting(apps.withPolicy(builder.configureAppRouting(apps.policy)), ip)

        if (options.allowBypass) builder.allowBypass()

        builder.setBlocking(false)

        val pfd = builder.establish() ?: error("VpnService.Builder.establish() returned null")
        val fd = pfd.detachFd()
        tunActive = true
        // Ownership boundary: we own the fd until the native core is invoked; from
        // Core.startTun onward the core/sing-tun owns it (and closes it on teardown
        // or on its own failure paths). Reclaiming it again after handoff could
        // double-close a number the core may have already reused, so only close it
        // here if the core was never reached (loader.start threw before handoff).
        var fdHandedToCore = false
        try {
            // Acquire the tunnel wakelock only now, after establish() has succeeded.
            // Acquiring it before this try leaked the lock if Builder setup / establish()
            // threw: the unwind's ACTION_STOP → handleStop early-returns
            // (runTime==0 && !tunActive) without ever reaching releaseWakeLock().
            acquireWakeLock()
            loader.start()
            fdHandedToCore = true

            val started = com.gektus.clashx.core.Core.startTun(
                fd = fd,
                protect = { fdToProtect -> protect(fdToProtect) },
                resolverProcess = { protocol, source, target, uid ->
                    val resolvedUid = if (uid > 0) uid else {
                        // getConnectionOwnerUid is API 29+; on older devices the call
                        // throws NoSuchMethodError (an Error, not an Exception), so guard
                        // by version and catch Throwable to avoid crashing the resolver.
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
                            try {
                                val cm = getSystemService(ConnectivityManager::class.java)
                                val proto = if (protocol == 6) android.system.OsConstants.IPPROTO_TCP
                                            else android.system.OsConstants.IPPROTO_UDP
                                cm.getConnectionOwnerUid(proto, source, target)
                            } catch (_: Throwable) { -1 }
                        } else -1
                    }
                    if (resolvedUid <= 0) return@startTun ""
                    packageManager.getPackagesForUid(resolvedUid)?.firstOrNull() ?: ""
                },
            )
            if (!started) error("Core.startTun failed")
            // The native listener gets its families from the committed plan.
            // If setup won the race while establishing this FD, unwind rather
            // than reporting a TUN with mismatched routes and listener families.
            check(readCurrentOptions().routeRevision == options.routeRevision) {
                "VPN configuration changed during TUN startup"
            }
            synchronized(wakeLockLock) {
                check(!destroying && !revoked) { "VPN service stopped during TUN startup" }
                appliedRouting = applied
                // Publish ownership together with the snapshot. onDestroy marks
                // the instance under this monitor before releasing ownership.
                State.tunOwner.set(this)
            }
        } catch (e: Exception) {
            tunActive = false
            // tunActive=false before releaseWakeLock (mirrors handleStop) so an
            // in-flight setAwake(true) can't re-acquire the lock past this release.
            releaseWakeLock()
            // Roll back a partially-completed start: stop modules and native core
            // before reclaiming the fd, so no orphaned Go core / module survives.
            runCatching { loader.stop() }
            runCatching { com.gektus.clashx.core.Core.stopTun() }
            if (!fdHandedToCore) {
                // Core never received the fd; reclaim it. Once handed off the core
                // (and sing-tun) own and close it — see core/lib_android.go.
                runCatching { android.os.ParcelFileDescriptor.adoptFd(fd).close() }
            }
            throw e
        }
    }

    internal fun hasAppRoutingChange(options: VpnOptions): Boolean {
        val applied = appliedRouting ?: return false
        val desired = AppliedVpnRouting(resolveAppRouting(options), IpRouting.from(options))
        val changed = !applied.equivalentTo(desired)
        return changed && appliedRouting === applied
    }

    @Suppress("DEPRECATION") // getPackageUid requires API 24, minSdk is 23.
    private fun resolveAppRouting(options: VpnOptions): AppliedAppRouting =
        AppliedAppRouting.resolve(options, packageName) { name ->
            try {
                packageManager.getApplicationInfo(name, 0).uid
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }

    private fun Builder.configureAppRouting(policy: AppRoutingPolicy): AppRoutingPolicy {
        // An app can disappear between UID lookup and the Builder call.
        fun apply(packages: Set<String>, add: (String) -> Builder): Set<String> =
            packages.filterTo(mutableSetOf()) { name ->
                try {
                    add(name)
                    true
                } catch (e: PackageManager.NameNotFoundException) {
                    if (name == packageName) throw e
                    GlobalState.log("Access control skipped an uninstalled package: $name")
                    false
                }
            }

        return when (policy) {
            AppRoutingPolicy.Unrestricted -> policy
            is AppRoutingPolicy.Allow ->
                AppRoutingPolicy.Allow(apply(policy.packages, ::addAllowedApplication))
            is AppRoutingPolicy.Deny ->
                AppRoutingPolicy.Deny(apply(policy.packages, ::addDisallowedApplication))
        }
    }

    override suspend fun handleStop() {
        appliedRouting = null
        if (State.runTime == 0L && !tunActive) return
        State.runTime = 0L
        tunActive = false
        releaseWakeLock()
        SavedParams.setVpnActive(false)
        // NOTE: do NOT clear cold-start params here — they must persist so a later
        // tile/widget start can bring the tunnel up headlessly without opening the app.
        // Stale-profile safety comes from the isVpnActive() gate (cleared above) plus
        // re-persisting params on profile change (controller._persistColdStartParams).
        runCatching { com.gektus.clashx.core.Core.stopTun() }
        // Release ownership so the trailing onDestroy doesn't redundantly stop the
        // core (CAS will no-op once cleared).
        State.tunOwner.compareAndSet(this, null)
        loader.stop()
        handleDestroy()
        stopSelf()
    }

}
