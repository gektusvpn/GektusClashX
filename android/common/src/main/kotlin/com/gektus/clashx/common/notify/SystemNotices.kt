package com.gektus.clashx.common.notify

import android.annotation.SuppressLint
import android.app.*
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.gektus.clashx.common.R
import com.google.gson.JsonObject

private const val PREFIX = "gektus-notify:"
private const val ID = 7614

internal data class NoticeChannel(
    val id: String,
    val label: Int,
    val importance: Int,
    val category: String,
) {
    // Android 6 and 7 use priority on the notification itself.
    val priority: Int
        get() = when (importance) {
            NotificationManager.IMPORTANCE_MIN -> NotificationCompat.PRIORITY_MIN
            NotificationManager.IMPORTANCE_LOW -> NotificationCompat.PRIORITY_LOW
            else -> NotificationCompat.PRIORITY_DEFAULT
        }
}

internal val noticeChannels = mapOf(
    "news" to NoticeChannel(
        "gektus_service_news", R.string.notify_news,
        NotificationManager.IMPORTANCE_LOW, NotificationCompat.CATEGORY_RECOMMENDATION,
    ),
    "maintenance" to NoticeChannel(
        "gektus_maintenance", R.string.notify_maintenance,
        NotificationManager.IMPORTANCE_DEFAULT, NotificationCompat.CATEGORY_STATUS,
    ),
    "updates" to NoticeChannel(
        "gektus_updates", R.string.notify_updates,
        NotificationManager.IMPORTANCE_DEFAULT, NotificationCompat.CATEGORY_STATUS,
    ),
    "promotions" to NoticeChannel(
        "gektus_promotions", R.string.notify_promotions,
        NotificationManager.IMPORTANCE_MIN, NotificationCompat.CATEGORY_PROMO,
    ),
)

// Use the most important enabled channel for the summary and its first visible
// headline. Keep publication order within a given importance level.
internal fun List<JsonObject>.forDelivery(importance: Map<String, Int>): List<JsonObject> =
    filter { importance.getValue(it.category()) > NotificationManager.IMPORTANCE_NONE }
        .sortedByDescending { importance.getValue(it.category()) }

internal class SystemNotices(private val app: Context) {
    private val manager = app.getSystemService(NotificationManager::class.java)
    private val compat = NotificationManagerCompat.from(app)

    private fun NotifyStore.Tx.wanted(id: String) =
        active &&
            settings.enabled("system") &&
            index.has(id) &&
            visible(id) &&
            index.obj(id).flag("show_notification") &&
            !journal.obj(id).flag("read")

    // Commit at-most-once reservations before crossing the system service boundary.
    fun NotifyStore.Tx.reserve(): List<String> {
        if (!active || raw() == null) return emptyList()
        val pending = index.keySet().filter { visible(it) && !journal.obj(it).flag("shown") }
        if (pending.isEmpty()) return emptyList()
        pending.forEach { journal.obj(it).addProperty("shown", true) }
        storeFeed()
        return if (compat.areNotificationsEnabled()) pending.filter { wanted(it) } else emptyList()
    }

    @SuppressLint("MissingPermission")
    fun NotifyStore.Tx.deliver(ids: List<String>) {
        val base = "$PREFIX$key:"
        val permitted = compat.areNotificationsEnabled()
        val valid =
            if (active && permitted && settings.enabled("system"))
                index.keySet().filter { wanted(it) }.toSet()
            else emptySet()
        val summary = root.getAsJsonArray("summary")?.map { it.asString }.orEmpty()
        val summaryValid = summary.isNotEmpty() && summary.all { it in valid }
        val fresh = ids.filter { it in valid }
        val updates = mutableListOf<List<String>>()
        for (notice in manager.activeNotifications) {
            val tag = notice.tag ?: continue
            if (notice.id != ID || !tag.startsWith(PREFIX)) continue
            val suffix = tag.removePrefix(base)
            if (!tag.startsWith(base) || suffix !in valid && !(suffix == "*" && summaryValid)) {
                manager.cancel(tag, ID)
                continue
            }
            val members = if (suffix == "*") summary else listOf(suffix)
            if (members.any { it in fresh }) {
                manager.cancel(tag, ID)
            } else if (notice.notification.extras.getString("digest") != revisionDigest(members)) {
                // Correct an existing card silently. Never recreate one the user swiped away.
                updates.add(members)
            }
        }
        if (fresh.isEmpty() && updates.isEmpty()) return
        // Keep channel IDs and respect the user's actual settings on Android 8+.
        val importance = noticeChannels.mapValues { (_, channel) ->
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(
                    NotificationChannel(channel.id, app.getString(channel.label), channel.importance)
                )
                manager.getNotificationChannel(channel.id)?.importance
                    ?: NotificationManager.IMPORTANCE_NONE
            } else channel.importance
        }
        val document = Document.parse(raw() ?: return).entries.map { it.asJsonObject }
        for (members in updates) post(document, members, importance, true)
        if (fresh.isNotEmpty()) post(document, fresh, importance, false)
    }

    private fun NotifyStore.Tx.revisionDigest(ids: List<String>) =
        sha(ids.joinToString { journal.obj(it).opt("hash")!! })

    @SuppressLint("MissingPermission")
    private fun NotifyStore.Tx.post(
        document: List<JsonObject>,
        ids: List<String>,
        importance: Map<String, Int>,
        silent: Boolean,
    ) {
        val entries = document.filter { it.opt("id") in ids }.forDelivery(importance)
        if (silent && entries.size != ids.size) return
        val item = entries.firstOrNull() ?: return
        val channel = noticeChannels.getValue(item.category())
        val multiple = entries.size > 1
        val id = if (multiple) "*" else item.opt("id")!!
        if (multiple) {
            root.add(
                "summary",
                com.google.gson.JsonArray().apply { entries.forEach { add(it.opt("id")) } },
            )
            storeRoot()
        }
        val title =
            if (multiple) app.getString(R.string.notify_summary, entries.size)
            else item.opt("title")
        val body =
            if (multiple) entries.take(4).joinToString("\n") { it.opt("title")!! }
            else item.opt("message")
        val intent =
            Intent()
                .setClassName(app, "com.gektus.clashx.MainActivity")
                .setAction("com.gektus.clashx.NOTICE.$key.$id")
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val open =
            PendingIntent.getActivity(
                app,
                0,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        val icon = app.resources.getIdentifier("ic_notification", "drawable", app.packageName)
        val b =
            NotificationCompat.Builder(app, channel.id)
                .setSmallIcon(if (icon == 0) app.applicationInfo.icon else icon)
                .setCategory(channel.category)
                .setPriority(channel.priority)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setSilent(silent)
                .addExtras(
                    Bundle().apply {
                        putString("digest", revisionDigest(entries.map { it.opt("id")!! }))
                    }
                )
                .setAutoCancel(true)
                .setContentIntent(open)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
        if (Build.VERSION.SDK_INT < 26 && !silent &&
            channel.priority == NotificationCompat.PRIORITY_DEFAULT
        ) {
            b.setDefaults(NotificationCompat.DEFAULT_SOUND)
        }
        val expiry = entries.minOf { it.end() }
        if (expiry != Long.MAX_VALUE) b.setTimeoutAfter((expiry - now).coerceAtLeast(1))
        manager.notify("$PREFIX$key:$id", ID, b.build())
    }
}
