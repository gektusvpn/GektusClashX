package com.gektus.clashx.common.notify

import java.io.ByteArrayOutputStream
import java.net.URL
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.zip.GZIPInputStream
import javax.net.ssl.HttpsURLConnection
import kotlinx.coroutines.*

internal data class Ticket(
    val source: String,
    val generation: String,
    val token: String,
    val etag: String?,
    val modified: String?,
)

internal data class Reply(
    val raw: String? = null,
    val document: Document? = null,
    val etag: String? = null,
    val modified: String? = null,
    val retryAt: Long = 0,
    val success: Boolean = false,
)

internal fun retryAfter(value: String?, now: Long): Long {
    if (value == null) return 0
    value.toLongOrNull()?.let {
        return now + it.coerceIn(0, 31536000) * 1000
    }
    return runCatching {
            ZonedDateTime.parse(value, DateTimeFormatter.RFC_1123_DATE_TIME)
                .toInstant()
                .toEpochMilli()
        }
        .getOrDefault(0)
}

// No app headers, cookies, redirects, socket protection or custom TLS verifier.
internal suspend fun download(ticket: Ticket): Reply = coroutineScope {
    val c = URL(ticket.source).openConnection() as HttpsURLConnection
    c.connectTimeout = 5000
    c.readTimeout = 9000
    c.instanceFollowRedirects = false
    c.useCaches = false
    c.setRequestProperty("User-Agent", "GektusNotify/1")
    c.setRequestProperty("Accept-Encoding", "gzip")
    if (ticket.etag != null) c.setRequestProperty("If-None-Match", ticket.etag)
    else if (ticket.modified != null) c.setRequestProperty("If-Modified-Since", ticket.modified)
    val watchdog =
        launch(Dispatchers.IO) {
            try {
                delay(10000)
            } finally {
                runCatching { c.disconnect() }
            }
        }
    try {
        when (val status = c.responseCode) {
            304 -> Reply(success = ticket.etag != null || ticket.modified != null)
            429,
            503 ->
                Reply(
                    retryAt =
                        retryAfter(c.getHeaderField("Retry-After"), System.currentTimeMillis())
                )
            200 -> {
                val input =
                    when (c.contentEncoding?.lowercase()) {
                        "gzip" -> GZIPInputStream(c.inputStream)
                        null,
                        "identity" -> c.inputStream
                        else -> error("Unsupported encoding")
                    }
                val raw =
                    input.use {
                        val buf = ByteArray(8192)
                        val bytes = ByteArrayOutputStream()
                        while (true) {
                            ensureActive()
                            val n = it.read(buf)
                            if (n < 0) break
                            require(bytes.size() + n <= LIMIT)
                            bytes.write(buf, 0, n)
                        }
                        bytes.toByteArray().decodeToString(throwOnInvalidSequence = true)
                    }
                fun header(key: String) =
                    c.getHeaderField(key)?.takeIf {
                        it.length <= 512 && !it.contains(Regex("[\\r\\n]"))
                    }
                Reply(
                    raw,
                    Document.parse(raw),
                    header("ETag"),
                    header("Last-Modified"),
                    success = true,
                )
            }
            else -> error("HTTP $status")
        }
    } finally {
        watchdog.cancel()
        c.disconnect()
    }
}
