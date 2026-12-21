package com.gektus.clashx.service

import com.gektus.clashx.common.SavedParams.QuickStartParams
import com.google.gson.JsonParser
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Test

class SavedAccessControlTest {
    private val reject = JsonParser.parseString(
        """{"enable":true,"mode":"rejectSelected","rejectList":["excluded.app"]}"""
    ).asJsonObject

    @Test
    fun missingAndNullFlagsRecoverTheExplicitFlutterPreference() {
        for (legacy in listOf(
            """{"mode":"rejectSelected","rejectList":["old.app"]}""",
            """{"enable":null,"rejectList":["old.app"]}""",
            "null",
        )) {
            val saved = QuickStartParams("init", "working", """{"vpn-props":{"accessControl":$legacy}}""")
            val restored = saved.restoreAccessControl { reject }
            assertEquals(reject, accessControl(restored))
            assertEquals(saved.setup, restored.setup)
        }
    }

    @Test
    fun explicitSavedFalseWinsOverAnEnabledPreference() {
        val saved = QuickStartParams(
            "init", "working", """{"vpn-props":{"accessControl":{"enable":false,"rejectList":["old.app"]}}}"""
        )
        assertSame(saved, saved.restoreAccessControl { error("Preferences should not be read") })
    }

    @Test
    fun missingDurableEvidenceDoesNotGuessFromDormantLists() {
        val saved = QuickStartParams(
            "init", "working", """{"vpn-props":{"accessControl":{"rejectList":["old.app"]}}}"""
        )
        assertSame(saved, saved.restoreAccessControl { null })
    }

    @Test
    fun settingsPatchPreservesTheWorkingProfileAndOtherState() {
        val saved = QuickStartParams(
            "init", """{"config":{"tun":{"exclude-package":["provider.app"]}}}""",
            """{"current-profile-name":"working","vpn-props":{"allowBypass":true}}"""
        )
        val patched = saved.withAccessControl(reject)

        assertEquals(saved.init, patched.init)
        assertEquals(saved.setup, patched.setup)
        assertEquals(reject, accessControl(patched))
        val state = JsonParser.parseString(patched.state).asJsonObject
        assertEquals("working", state.get("current-profile-name").asString)
        assertEquals(true, state.getAsJsonObject("vpn-props").get("allowBypass").asBoolean)
    }

    @Test
    fun savedReceiptRequiresTheExactOperationAndProfile() {
        val snapshot = QuickStartParams(
            "init", """{"operation-id":"op","profile-id":"profile","config":{}}""",
            """{"vpn-props":{"accessControl":{"enable":true}}}""",
        )
        assertEquals(true, snapshot.matchesOperation("op", "profile"))
        assertEquals(false, snapshot.matchesOperation("op", "other-profile"))
        assertEquals(false, snapshot.matchesOperation("earlier-op", "profile"))
        assertEquals(false, snapshot.copy(setup = """{"config":{}}""").matchesOperation("op", "profile"))
        assertEquals(true, snapshot.withAccessControl(reject).matchesOperation("op", "profile"))
    }

    @Test
    fun updatingProxySelectionRequiresTheSameSnapshotAndPreservesItsConfiguration() {
        val original = QuickStartParams("init",
            """{"profile-id":"p","operation-id":"old-op","snapshot-key":"v1","selected-map":{"other":"old"},"config":{"tun":{"mtu":1500}}}""",
            """{"vpn-props":{"accessControl":{"enable":true}}}""")
        val updated = original.withProxySelection("p", "v1", "group", "new")!!
        assertEquals(original.state, updated.state)
        assertEquals(original.init, updated.init)
        val fields = JsonParser.parseString(updated.setup).asJsonObject
        assertEquals(1500, fields.getAsJsonObject("config").getAsJsonObject("tun").get("mtu").asInt)
        assertEquals("old", fields.getAsJsonObject("selected-map").get("other").asString)
        assertEquals("new", fields.getAsJsonObject("selected-map").get("group").asString)
        assertEquals(true, updated.matchesOperation("old-op", "p"))
        assertEquals(null, updated.withProxySelection("p", "v0", "group", "late"))
        assertEquals(null, updated.withProxySelection("other", "v1", "group", "late"))

        val legacy = QuickStartParams("init", """{"profile-id":"p","operation-id":"op","config":{}}""", "{}")
        assertEquals(true, legacy.withProxySelection("p", "op", "group", "")!!.matchesOperation("op", "p"))
    }

    @Test
    fun routingModeOnlyChangesTheMatchingSnapshot() {
        val original = QuickStartParams("init",
            """{"profile-id":"p","snapshot-key":"v1","selected-map":{"GLOBAL":"B"},"config":{"mode":"rule"}}""", "{}")
        assertEquals(null, original.withRoutingMode("p", "old", "global"))
        assertEquals(null, original.withRoutingMode("other", "v1", "global"))
        assertEquals(null, original.withRoutingMode("p", "v1", "unknown"))
        val updated = original.withRoutingMode("p", "v1", "global")!!
        val fields = JsonParser.parseString(updated.setup).asJsonObject
        assertEquals("global", fields.getAsJsonObject("config").get("mode").asString)
        assertEquals("B", fields.getAsJsonObject("selected-map").get("GLOBAL").asString)
    }

    private fun accessControl(params: QuickStartParams) = JsonParser.parseString(params.state)
        .asJsonObject.getAsJsonObject("vpn-props").getAsJsonObject("accessControl")
}
