package com.gektus.clashx.common.notify

import android.content.*
import androidx.core.content.ContextCompat
import com.gektus.clashx.common.GlobalState
import com.google.gson.JsonObject
import kotlinx.coroutines.*

/** Per-process scheduling. SQLite arbitrates real requests, including Worker races. */
object NotifySync {
    private val app
        get() = GlobalState.application

    private val db by lazy { NotifyStore(app) }
    private val notices by lazy { SystemNotices(app) }
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    const val CHANGED = "com.gektus.clashx.NOTIFY_CHANGED"
    private const val CONFIG = "com.gektus.clashx.NOTIFY_CONFIG"
    private val transfers = java.util.concurrent.ConcurrentHashMap<Ticket, Job>()
    private var loop: Job? = null
    private var listening = false
    private val receiver =
        object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action == CONFIG)
                    synchronized(this@NotifySync) { if (listening) restart("event") }
            }
        }

    private fun signal(action: String) = runCatching {
        app.sendBroadcast(Intent(action).setPackage(app.packageName))
    }

    private fun restart(first: String) {
        loop?.cancel()
        loop =
            scope.launch {
                var cause = first
                while (isActive) {
                    val wait = runCatching { sync(cause) }.getOrDefault(300000L)
                    if (wait < 0) break
                    delay(wait)
                    cause = "periodic"
                }
            }
    }

    // StateHub calls this from :remote. No DB, Binder or network under its monitor.
    private val transitions =
        kotlinx.coroutines.channels.Channel<Boolean>(kotlinx.coroutines.channels.Channel.CONFLATED)

    init {
        scope.launch { for (running in transitions) runCatching { owner(running) } }
    }

    fun vpnChanged(running: Boolean) {
        transitions.trySend(running)
    }

    @Synchronized
    fun owner(on: Boolean) {
        if (listening == on) return
        if (on) {
            ContextCompat.registerReceiver(
                app,
                receiver,
                IntentFilter(CONFIG),
                ContextCompat.RECEIVER_NOT_EXPORTED,
            )
            listening = true
            restart("event")
        } else {
            listening = false
            loop?.cancel()
            loop = null
            app.unregisterReceiver(receiver)
        }
    }

    private fun reconcile() {
        runCatching {
            with(notices) {
                val (generation, ids) = db.transaction { root.opt("generation") to reserve() }
                db.transaction {
                    deliver(if (root.opt("generation") == generation) ids else emptyList())
                }
            }
        }
        signal(CHANGED)
    }

    suspend fun sync(cause: String): Long =
        withContext(Dispatchers.IO) {
            val ticket = db.transaction { claim(cause) }
            reconcile()
            if (ticket != null) {
                val transfer =
                    async(start = CoroutineStart.LAZY) {
                        val current = db.transaction { active && root.opt("lease") == ticket.token }
                        if (!current) return@async null
                        runCatching { withTimeout(10000) { download(ticket) } }
                            .getOrDefault(Reply())
                    }
                transfers[ticket] = transfer
                val reply =
                    try {
                        transfer.await()
                    } catch (_: CancellationException) {
                        null
                    } finally {
                        transfers.remove(ticket)
                    }
                withContext(NonCancellable) {
                    db.transaction { complete(ticket, reply) }
                    reconcile()
                }
            }
            db.transaction { nextDelay() }
        }

    fun configure(source: String?, allowed: List<String>, version: String) {
        db.transaction { configure(source, allowed, version) }
        transfers.forEach { (ticket, job) -> if (ticket.source != source) job.cancel() }
        signal(CONFIG)
        reconcile()
    }

    fun set(key: String, value: Boolean) {
        require(key in settingKeys)
        db.transaction {
            settings.addProperty(key, value)
            if (key == "enabled") invalidate()
            storeRoot()
        }
        if (key == "enabled") {
            if (!value) transfers.values.forEach { it.cancel() }
            signal(CONFIG)
        }
        reconcile()
    }

    fun background() = db.transaction { active && settings.enabled("background") }

    fun mark(key: String, id: String?, revision: Long, field: String) {
        db.transaction { if (this.key == key) mark(id, revision, field) }
        reconcile()
    }

    fun snapshot(knownHash: String?): String =
        db.transaction {
            val out = JsonObject()
            out.add("settings", settings)
            out.addProperty("key", key)
            out.addProperty(
                "permitted",
                androidx.core.app.NotificationManagerCompat.from(app).areNotificationsEnabled(),
            )
            if (source != null) {
                out.addProperty("last", feed.num("success"))
                val flags = JsonObject()
                for (id in index.keySet()) {
                    val row = journal.obj(id)
                    val visibleState = JsonObject()
                    for (field in listOf("read", "hidden", "dismissed")) if (row.flag(field))
                        visibleState.addProperty(field, true)
                    if (visibleState.size() > 0) flags.add(id, visibleState)
                }
                out.add("journal", flags)
                if (active) {
                    val raw = raw()
                    val hash = if (raw != null) feed.opt("hash") else null
                    out.addProperty("hash", hash)
                    if (hash != knownHash) out.addProperty("raw", raw)
                }
            }
            out.toString()
        }
}
