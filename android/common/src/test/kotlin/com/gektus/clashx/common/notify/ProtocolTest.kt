package com.gektus.clashx.common.notify

import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.io.File
import org.junit.Assert.*
import org.junit.Test

class ProtocolTest {
    private fun fixture(name: String) =
        File("../../test/fixtures/notify/$name.json").readText()

    private fun changed(revision: Int, renotify: Boolean = false): String {
        val root = JsonParser.parseString(fixture("maintenance")).asJsonObject
        root.getAsJsonArray("notifications").first().asJsonObject.apply {
            addProperty("revision", revision)
            addProperty("renotify", renotify)
        }
        return root.toString()
    }

    @Test
    fun sharedFixturesAndRevocation() {
        val doc = Document.parse(fixture("latest"))
        assertEquals(4, doc.entries.size())
        val saved = doc.merge(JsonObject(), 10)
        val empty = Document.parse(fixture("empty"))
        assertEquals(0, empty.entries.size())
        assertEquals(4, empty.merge(saved, 20).size())
        assertEquals(0, empty.merge(saved, 91L * 86400000).size())
    }

    @Test
    fun newsBannerIsOptIn() {
        val root = JsonParser.parseString(fixture("news")).asJsonObject
        val item = root.getAsJsonArray("notifications").first().asJsonObject
        item.remove("show_banner")
        assertFalse(Document.parse(root.toString()).entries.first().asJsonObject.flag("show_banner"))
        item.addProperty("show_banner", true)
        assertTrue(Document.parse(root.toString()).entries.first().asJsonObject.flag("show_banner"))
        item.addProperty("show_banner", "true")
        assertTrue(runCatching { Document.parse(root.toString()) }.isFailure)
        item.remove("show_banner")
        item.addProperty("type", "maintenance")
        assertTrue(runCatching { Document.parse(root.toString()) }.isFailure)
    }

    @Test
    fun malformedDoesNotApply() {
        val raw = fixture("maintenance")
        val n = Document.parse(raw).entries.first()
        for (bad in
            listOf(
                "x",
                raw + ";",
                raw.replace("\"schema_version\": 1", "\"schema_version\": 2"),
                raw.replace("2026-12-24", "2026-13-45"),
                raw.replace("\"renotify\": false", "\"renotify\": 123"),
                raw.replace("\"notifications\": [", "\"notifications\": [$n,"),
                raw.replace("Плановые работы", "x".repeat(LIMIT)),
                changed(0),
            )) {
            assertTrue(runCatching { Document.parse(bad) }.isFailure)
        }
    }

    @Test
    fun dedupRevisionsReadAndHidden() {
        val id = "maintenance-2026-12"
        val first = Document.parse(changed(1))
        val saved = first.merge(JsonObject(), 100)
        for (k in listOf("shown", "read", "hidden", "dismissed")) saved.obj(id).addProperty(k, true)
        val later = Document.parse(changed(2)).merge(saved, 200)
        assertTrue(later.obj(id).flag("read"))
        assertTrue(later.obj(id).flag("shown"))
        assertTrue(runCatching { first.merge(later, 300) }.isFailure)
        assertTrue(runCatching { Document.parse(changed(2, true)).merge(later, 300) }.isFailure)
        val urgent = Document.parse(changed(3, true))
        val reset = urgent.merge(later, 400)
        assertFalse(reset.obj(id).flag("shown"))
        assertFalse(reset.obj(id).flag("hidden"))
        reset.obj(id).addProperty("shown", true)
        assertTrue(urgent.merge(reset, 500).obj(id).flag("shown"))
    }

    @Test
    fun localFilters() {
        val settings = JsonObject()
        val promo = Document.parse(fixture("promo")).entries.first().asJsonObject
        assertTrue(promo.accepts("1.0.0", settings))
        settings.addProperty("promotions", false)
        assertFalse(promo.accepts("1.0.0", settings))
        settings.addProperty("promotions", true)
        promo.addProperty("min_version", "1.0.0")
        promo.addProperty("max_version", "1.10.0")
        assertTrue(promo.accepts("1.9.0", settings))
        assertFalse(promo.accepts("1.0.0-pre.1", settings))
        assertFalse(promo.accepts("2.0.0", settings))
        promo.getAsJsonArray("platforms").add("linux")
        assertFalse(promo.accepts("1.9.0", settings))
        assertTrue(compareVersions("1.0.0-pre.10", "1.0.0-pre.2") > 0)
        assertEquals(0, compareVersions("1.0.0+build", "1.0.0"))
    }

    @Test
    fun retryAndThrottle() {
        assertEquals(61000L, retryAfter("60", 1000))
        assertEquals(0L, retryAfter("broken", 1000))
        assertEquals(60000L, retryAfter("Thu, 1 Jan 1970 00:01:00 GMT", 1000))
        assertEquals(listOf(5L, 10L, 20L, 30L, 60L, 60L), (1..6).map { retryDelay(it) / 60000 })
    }
}
