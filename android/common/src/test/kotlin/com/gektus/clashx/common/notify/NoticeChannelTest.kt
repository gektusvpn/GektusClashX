package com.gektus.clashx.common.notify

import android.app.NotificationManager
import androidx.core.app.NotificationCompat
import com.google.gson.JsonObject
import org.junit.Assert.*
import org.junit.Test

class NoticeChannelTest {
    private val defaults = noticeChannels.mapValues { it.value.importance }

    private fun entry(type: String) = JsonObject().apply { addProperty("type", type) }

    @Test
    fun defaultImportanceAndLegacyPriority() {
        assertEquals(categories.values.toSet(), defaults.keys)
        assertEquals(NotificationManager.IMPORTANCE_LOW, defaults["news"])
        assertEquals(NotificationCompat.PRIORITY_LOW, noticeChannels["news"]?.priority)
        assertEquals(NotificationManager.IMPORTANCE_MIN, defaults["promotions"])
        assertEquals(NotificationCompat.PRIORITY_MIN, noticeChannels["promotions"]?.priority)
        for (key in listOf("maintenance", "updates")) {
            assertEquals(NotificationManager.IMPORTANCE_DEFAULT, defaults[key])
            assertEquals(NotificationCompat.PRIORITY_DEFAULT, noticeChannels[key]?.priority)
        }
    }

    @Test
    fun summaryRespectsUserSettingsAndIgnoresBlockedChannels() {
        val promo = entry("promo")
        val news = entry("news")
        val warning = entry("warning")
        val update = entry("update")
        val items = listOf(promo, news, warning, update)
        assertEquals(listOf(warning, update, news, promo), items.forDelivery(defaults))
        assertEquals(listOf(update, warning, news, promo), items.reversed().forDelivery(defaults))
        val muted = defaults + ("maintenance" to NotificationManager.IMPORTANCE_NONE)
        assertEquals(listOf(update, news, promo), items.forDelivery(muted))
        val custom = defaults + ("news" to NotificationManager.IMPORTANCE_HIGH)
        assertEquals(news, items.forDelivery(custom).first())
        assertTrue(listOf(entry("critical")).forDelivery(muted).isEmpty())
    }
}
