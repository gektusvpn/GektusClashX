package com.gektus.clashx.common.notify

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.os.SystemClock
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.util.UUID
import kotlin.random.Random

internal class NotifyStore(val context: Context) :
    SQLiteOpenHelper(context, "gektus-notify.db", null, 1) {
    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("CREATE TABLE state (k TEXT PRIMARY KEY, value TEXT NOT NULL)")
    }

    override fun onUpgrade(db: SQLiteDatabase, old: Int, new: Int) = Unit

    private val build by lazy {
        context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
    }

    inner class Tx(private val db: SQLiteDatabase) {
        private fun get(key: String) =
            db.rawQuery("SELECT value FROM state WHERE k=?", arrayOf(key)).use {
                if (it.moveToFirst()) it.getString(0) else null
            }

        private fun put(key: String, value: String) {
            db.insertWithOnConflict(
                    "state",
                    null,
                    ContentValues().apply {
                        put("k", key)
                        put("value", value)
                    },
                    SQLiteDatabase.CONFLICT_REPLACE,
                )
                .also { check(it != -1L) }
        }

        private fun load(key: String) =
            get(key)?.let { JsonParser.parseString(it).asJsonObject } ?: JsonObject()

        val root = load("global")
        val settings = root.obj("settings")
        val source
            get() = root.opt("source")?.takeIf { root.num("build") == build }

        val key
            get() = source?.let(::sha)

        val active
            get() = source != null && settings.enabled("enabled")

        val feed by lazy { load("feed:$key") }
        val journal
            get() = feed.obj("journal")

        val index
            get() = feed.obj("index")

        val now = System.currentTimeMillis()

        fun raw() = get("raw:$key")?.takeIf { sha(it) == feed.opt("hash") }

        fun configure(url: String?, allowed: List<String>, version: String) {
            require(url == null || url in allowed && url.startsWith("https://"))
            if (url != source || version != root.opt("version") || root.num("build") != build)
                invalidate()
            root.addProperty("build", build)
            root.addProperty("source", url)
            root.addProperty("version", version)
            val feeds = allowed.map(::sha).toSet()
            db.rawQuery("SELECT k FROM state WHERE k!='global'", null).use { rows ->
                while (rows.moveToNext()) {
                    val k = rows.getString(0)
                    if (k.substringAfter(':') !in feeds) db.delete("state", "k=?", arrayOf(k))
                }
            }
            storeRoot()
        }

        fun invalidate() {
            root.addProperty("generation", UUID.randomUUID().toString())
            root.remove("lease")
        }

        fun storeRoot() = put("global", root.toString())

        fun storeFeed() = put("feed:$key", feed.toString())

        fun claim(cause: String): Ticket? {
            if (!active || cause == "local" || cause == "worker" && !settings.enabled("background"))
                return null
            val manual = cause == "manual"
            val elapsed = SystemClock.elapsedRealtime()
            if (
                root.has("lease") &&
                    elapsed - root.num("leaseTime") in 0..19999 &&
                    now - root.num("leaseWall") in 0..19999
            )
                return null
            if (
                now < feed.num("retryAt") ||
                    now - feed.num("attempt") in 0 until (if (manual) 5000L else 60000L)
            )
                return null
            if (
                !manual &&
                    (cause != "event" || feed.num("failures") > 0) &&
                    now < feed.num("next") &&
                    now >= feed.num("attempt")
            )
                return null
            val valid = raw() != null
            val token = UUID.randomUUID().toString()
            root.addProperty("lease", token)
            root.addProperty("leaseTime", elapsed)
            root.addProperty("leaseWall", now)
            feed.addProperty("attempt", now)
            storeRoot()
            storeFeed()
            return Ticket(
                source!!,
                root.opt("generation")!!,
                token,
                feed.opt("etag").takeIf { valid },
                feed.opt("modified").takeIf { valid },
            )
        }

        fun complete(ticket: Ticket, reply: Reply?) {
            if (
                !active ||
                    source != ticket.source ||
                    root.opt("generation") != ticket.generation ||
                    root.opt("lease") != ticket.token
            )
                return
            root.remove("lease")
            storeRoot()
            // A lifecycle hand-off is not a network failure. Another owner may
            // retry after the automatic cooldown, without increasing backoff.
            if (reply == null) {
                feed.addProperty("next", feed.num("attempt") + 60000)
                storeFeed()
                return
            }
            val ok =
                reply.success &&
                    runCatching {
                            val doc = reply.document
                            if (doc == null) {
                                require(raw() != null)
                            } else {
                                val raw = reply.raw!!
                                val hash = sha(raw)
                                require(
                                    doc.version > feed.num("version") ||
                                        doc.version == feed.num("version") &&
                                            hash == feed.opt("hash")
                                )
                                val merged = doc.merge(journal, now)
                                val schedule = JsonObject()
                                for (item in doc.entries) {
                                    val n = item.asJsonObject
                                    schedule.add(
                                        n.opt("id"),
                                        JsonObject().apply {
                                            for (k in
                                                listOf(
                                                    "type",
                                                    "platforms",
                                                    "min_version",
                                                    "max_version",
                                                    "show_notification",
                                                )) add(k, n.get(k))
                                            addProperty("start", n.date("published_at"))
                                            addProperty("end", n.end())
                                        },
                                    )
                                }
                                put("raw:$key", raw)
                                feed.add("journal", merged)
                                feed.add("index", schedule)
                                feed.addProperty("hash", hash)
                                feed.addProperty("version", doc.version)
                                feed.addProperty("etag", reply.etag)
                                feed.addProperty("modified", reply.modified)
                            }
                        }
                        .isSuccess
            if (ok) {
                feed.addProperty("success", now)
                feed.addProperty("failures", 0)
                feed.addProperty("next", now + Random.nextLong(240000, 360001))
                feed.remove("retryAt")
            } else {
                val count = (feed.num("failures") + 1).coerceAtMost(5).toInt()
                feed.addProperty("failures", count)
                feed.addProperty("retryAt", reply.retryAt)
                feed.addProperty("next", maxOf(now + retryDelay(count), reply.retryAt))
            }
            storeFeed()
        }

        fun mark(id: String?, revision: Long, field: String) {
            if (!active || field !in listOf("read", "hidden", "dismissed")) return
            for (k in index.keySet()) {
                if (id != null && (id != k || journal.obj(k).num("revision") != revision)) continue
                if (id == null && (field != "read" || !visible(k))) continue
                journal.obj(k).addProperty(field, true)
            }
            storeFeed()
        }

        fun visible(id: String): Boolean {
            val n = index.obj(id)
            return active &&
                !journal.obj(id).flag("hidden") &&
                now >= n.num("start") &&
                now < n.num("end") &&
                n.accepts(root.opt("version")!!, settings)
        }

        fun nextDelay(): Long {
            if (!active) return -1
            var next = feed.num("next")
            if (next <= now) next = now + 60000
            if (root.has("lease")) next = minOf(next, now + 20000)
            for (entry in index.entrySet()) {
                val n = entry.value.asJsonObject
                for (at in listOf(n.num("start"), n.num("end"))) if (at > now && at < next)
                    next = at
            }
            return (next - now).coerceIn(1000, 3600000)
        }
    }

    fun <T> transaction(block: Tx.() -> T): T {
        val db = writableDatabase
        db.beginTransaction()
        try {
            val value = Tx(db).block()
            db.setTransactionSuccessful()
            return value
        } finally {
            db.endTransaction()
        }
    }
}
