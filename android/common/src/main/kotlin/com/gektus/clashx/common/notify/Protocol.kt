package com.gektus.clashx.common.notify

import com.google.gson.*
import com.google.gson.stream.JsonReader
import com.google.gson.stream.JsonToken
import java.io.StringReader
import java.security.MessageDigest
import java.time.Instant

internal const val LIMIT = 512 * 1024
internal val categories =
    mapOf(
        "info" to "news",
        "news" to "news",
        "maintenance" to "maintenance",
        "warning" to "maintenance",
        "critical" to "maintenance",
        "update" to "updates",
        "promo" to "promotions",
    )
internal val settingKeys = categories.values + listOf("background", "system", "enabled", "banners")

internal fun JsonObject.opt(key: String) = get(key)?.takeUnless { it.isJsonNull }?.asString

internal fun JsonObject.num(key: String) = get(key)?.asLong ?: 0L

internal fun JsonObject.flag(key: String) = get(key)?.asBoolean ?: false

internal fun JsonObject.enabled(key: String) = get(key)?.asBoolean ?: (key != "promotions")

internal fun JsonObject.obj(key: String): JsonObject =
    getAsJsonObject(key) ?: JsonObject().also { add(key, it) }

internal fun sha(value: String): String =
    MessageDigest.getInstance("SHA-256").digest(value.toByteArray()).joinToString("") {
        (it.toInt() and 255).toString(16).padStart(2, '0')
    }

private val identifier = Regex("[A-Za-z0-9._-]{1,128}")
private val datePattern = Regex("""\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{3})?Z""")
private val semver =
    Regex(
        """(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})(?:-([0-9a-zA-Z-]+(?:\.[0-9a-zA-Z-]+)*))?(?:\+[0-9a-zA-Z-]+(?:\.[0-9a-zA-Z-]+)*)?"""
    )

internal fun compareVersions(a: String, b: String): Int {
    fun parts(s: String) = requireNotNull(semver.matchEntire(s)).groupValues
    val x = parts(a)
    val y = parts(b)
    for (i in 1..3) x[i].toInt().compareTo(y[i].toInt()).let { if (it != 0) return it }
    if (x[4].isEmpty() || y[4].isEmpty()) return x[4].isEmpty().compareTo(y[4].isEmpty())
    val l = x[4].split('.')
    val r = y[4].split('.')
    for (i in 0 until minOf(l.size, r.size)) {
        val n = l[i].toBigIntegerOrNull()
        val m = r[i].toBigIntegerOrNull()
        val d =
            when {
                n != null && m != null -> n.compareTo(m)
                n != null -> -1
                m != null -> 1
                else -> l[i].compareTo(r[i])
            }
        if (d != 0) return d
    }
    return l.size.compareTo(r.size)
}

private fun JsonObject.text(k: String, max: Int): String {
    val v = getAsJsonPrimitive(k)
    require(v.isString)
    return v.asString.also { require(it.isNotBlank() && it.codePointCount(0, it.length) <= max) }
}

private fun JsonObject.number(k: String): Long {
    val v = getAsJsonPrimitive(k)
    require(v.isNumber)
    return v.asString.toLong().also { require(it in 1L..9007199254740991L) }
}

internal fun JsonObject.date(k: String): Long {
    val s = text(k, 24)
    require(datePattern.matches(s))
    val time = Instant.parse(s)
    require(
        time.toString().removeSuffix(".000Z").removeSuffix("Z") ==
            s.removeSuffix(".000Z").removeSuffix("Z")
    )
    return time.toEpochMilli()
}

internal fun JsonObject.end() =
    if (opt("expires_at") == null) Long.MAX_VALUE else date("expires_at")

internal fun JsonObject.category() = categories.getValue(opt("type")!!)

internal fun JsonObject.accepts(version: String, settings: JsonObject): Boolean {
    val platforms = getAsJsonArray("platforms")
    return (platforms.size() == 0 || platforms.contains(JsonPrimitive("android"))) &&
        settings.enabled(category()) &&
        (opt("min_version")?.let { compareVersions(version, it) >= 0 } ?: true) &&
        (opt("max_version")?.let { compareVersions(version, it) <= 0 } ?: true)
}

internal data class Document(val version: Long, val entries: JsonArray) {
    companion object {
        fun parse(raw: String): Document {
            require(raw.toByteArray().size <= LIMIT)
            // Gson's convenience parser silently enables lenient mode.
            val reader = JsonReader(StringReader(raw))
            val root = Gson().getAdapter(JsonElement::class.java).read(reader).asJsonObject
            require(reader.peek() == JsonToken.END_DOCUMENT && root.number("schema_version") == 1L)
            root.date("generated_at")
            val entries = root.getAsJsonArray("notifications")
            require(entries.size() <= 200)
            val ids = mutableSetOf<String>()
            for (item in entries) with(item.asJsonObject) {
                val id = text("id", 128)
                require(identifier.matches(id) && ids.add(id))
                number("revision")
                text("title", 120)
                text("message", 4000)
                require(
                    text("type", 32) in categories &&
                        text("priority", 16) in listOf("low", "normal", "high", "critical")
                )
                require(date("published_at") < end())
                val (min, max) =
                    listOf("min_version", "max_version").map { key ->
                        if (opt(key) == null) null
                        else text(key, 100).also { require(semver.matches(it)) }
                    }
                require(min == null || max == null || compareVersions(min, max) <= 0)
                require(
                    getAsJsonArray("platforms").all {
                        it.asString in listOf("android", "windows", "macos", "linux", "ios") &&
                            it.isJsonPrimitive
                    }
                )
                for (key in
                    listOf(
                        "renotify",
                        "pinned",
                        "show_banner",
                        "show_notification",
                        "dismissible",
                    )) {
                    if (key == "show_banner" && opt("type") == "news" && !has(key)) continue
                    require(getAsJsonPrimitive(key).isBoolean)
                }
                get("action")
                    ?.takeUnless { it.isJsonNull }
                    ?.asJsonObject
                    ?.let { a ->
                        val type = a.text("type", 64)
                        if (type != "none" || a.opt("label") != null) a.text("label", 60)
                        if (type == "open_url" || a.opt("url") != null) a.text("url", 2048)
                    }
            }
            return Document(root.number("version"), entries)
        }
    }

    fun merge(old: JsonObject, now: Long): JsonObject {
        val journal = old.deepCopy()
        val active = mutableSetOf<String>()
        for (item in entries) {
            val n = item.asJsonObject
            val id = n.opt("id")!!
            active.add(id)
            val rev = n.num("revision")
            val hash = sha(n.toString())
            val prior = journal.obj(id)
            val prev = prior.num("revision")
            require(rev > prev || rev == prev && prior.opt("hash") == hash)
            if (rev > prev && n.flag("renotify")) journal.remove(id)
            journal.obj(id).apply {
                addProperty("hash", hash)
                addProperty("revision", rev)
                addProperty("seen", now)
            }
        }
        journal
            .keySet()
            .minus(active)
            .sortedByDescending { journal.obj(it).num("seen") }
            .forEachIndexed { i, id ->
                if (i >= 800 || now - journal.obj(id).num("seen") > 90L * 86400000)
                    journal.remove(id)
            }
        return journal
    }
}

internal fun retryDelay(failures: Int) =
    listOf(5, 10, 20, 30, 60)[(failures - 1).coerceIn(0, 4)] * 60000L
