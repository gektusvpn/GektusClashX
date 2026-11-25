package com.gektus.clashx.service

import com.gektus.clashx.common.AccessControlMode
import com.gektus.clashx.service.models.AccessControlProps
import com.gektus.clashx.service.models.VpnOptions
import com.gektus.clashx.service.models.readVpnOptions
import com.google.gson.Gson
import com.google.gson.JsonSyntaxException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AccessControlResolverTest {
    private val own = "vpn.client"
    private val installed = mapOf(own to 1, "a" to 2, "b" to 3, "c" to 4, "b.alias" to 3, "vpn.alias" to 1)
    private val gson = Gson()

    private fun allow(vararg names: String) = AppRoutingPolicy.Allow(setOf(own, *names))
    private fun deny(vararg names: String) = AppRoutingPolicy.Deny(setOf(*names))
    private fun resolve(options: VpnOptions) = AccessControlResolver.resolve(options, own, installed::get)

    private fun accept(vararg names: String) =
        AccessControlProps(enable = true, mode = AccessControlMode.acceptSelected, acceptList = names.toList())

    private fun reject(vararg names: String) =
        AccessControlProps(enable = true, rejectList = names.toList())

    @Test
    fun providerAndUserMatrix() {
        data class Case(
            val include: List<String> = emptyList(),
            val exclude: List<String> = emptyList(),
            val user: AccessControlProps? = null,
            val expected: AppRoutingPolicy,
        )

        val cases = listOf(
            Case(exclude = listOf("a"), expected = deny("a")),
            Case(exclude = listOf("a"), user = accept("a", "b"), expected = allow("b")),
            Case(exclude = listOf("a"), user = reject("b"), expected = deny("a", "b")),
            Case(include = listOf("a", "b"), user = accept("b", "c"), expected = allow("b")),
            Case(include = listOf("a", "b"), user = reject("b"), expected = allow("a")),
            Case(include = listOf("a", "b"), exclude = listOf("b"), expected = allow("a")),
            Case(include = listOf("a"), exclude = listOf("a"), expected = allow()),
            Case(include = listOf("a"), user = accept("b"), expected = allow()),
            Case(user = accept(), expected = allow()),
            Case(user = reject(), expected = deny()),
            Case(expected = AppRoutingPolicy.Unrestricted),
        )

        for (case in cases) {
            assertEquals(
                case.toString(),
                case.expected,
                resolve(VpnOptions(includePackage = case.include, excludePackage = case.exclude, accessControl = case.user)),
            )
        }
    }

    @Test
    fun disabledOrInactiveListsDoNotRestrictRouting() {
        val profile = VpnOptions(includePackage = listOf("a", "b"), excludePackage = listOf("b"))
        assertEquals(allow("a"), resolve(profile.copy(accessControl = accept("b").copy(
            enable = false, rejectList = listOf("a"),
        ))))
        assertEquals(allow("a"), resolve(profile.copy(accessControl = accept("a").copy(rejectList = listOf("a")))))
        assertEquals(allow("a"), resolve(profile.copy(accessControl = reject("b").copy(acceptList = listOf("b")))))
    }

    @Test
    fun clientPackageAlwaysRemainsReachable() {
        assertEquals(allow(), resolve(VpnOptions(includePackage = listOf(own), excludePackage = listOf(own))))
        assertEquals(allow("a"), resolve(VpnOptions(excludePackage = listOf(own), accessControl = accept("a", own))))
        assertEquals(deny("a"), resolve(VpnOptions(excludePackage = listOf(own), accessControl = reject("a", own))))
    }

    @Test(expected = IllegalStateException::class)
    fun missingClientCannotCreateAnEmptyWhitelist() {
        AccessControlResolver.resolve(VpnOptions(accessControl = accept()), own) { null }
    }

    @Test
    fun uninstalledPackagesAreSkippedAndCannotEmptyTheWhitelist() {
        assertEquals(allow(), resolve(VpnOptions(includePackage = listOf("missing"))))
        assertEquals(allow("a"), resolve(VpnOptions(accessControl = accept("a", "missing"))))
        assertEquals(deny(), resolve(VpnOptions(excludePackage = listOf("missing"))))
    }

    @Test
    fun exclusionsRespectSharedUidsAndKeepTheVpnUid() {
        assertEquals(allow("a"), resolve(VpnOptions(
            includePackage = listOf("a", "b"), excludePackage = listOf("b.alias"),
        )))
        assertEquals(allow("a"), resolve(VpnOptions(
            includePackage = listOf("a", "b"), accessControl = reject("b.alias"),
        )))
        assertEquals(deny("a"), resolve(VpnOptions(excludePackage = listOf("vpn.alias", "a"))))
    }

    @Test
    fun legacyAndNullOptionsUseProviderListsAndSafeDefaults() {
        for (accessControl in listOf(
            "null",
            "{}",
            """{"mode":"acceptSelected","acceptList":["a"]}""",
            """{"enable":null,"mode":null,"acceptList":null,"rejectList":null}""",
            """{"enable":false,"mode":"acceptSelected","acceptList":["a"]}""",
        )) {
            val legacy = gson.readVpnOptions("""{"excludePackage":["a",null],"accessControl":$accessControl}""")
            assertEquals(deny("a"), resolve(legacy))
        }
        assertEquals(AppRoutingPolicy.Unrestricted, resolve(gson.readVpnOptions("{}")))
        assertEquals(allow(), resolve(gson.readVpnOptions("""
            {"includePackage":null,"accessControl":{"enable":true,"mode":"acceptSelected","acceptList":null}}
        """)))
        assertEquals(deny(), resolve(gson.readVpnOptions("""
            {"accessControl":{"enable":true,"mode":null,"rejectList":null}}
        """)))
        assertFalse(gson.readVpnOptions("""{"enable":false}""").enable)
    }

    @Test
    fun missingOrUnreadableOptionsCannotFallBackToAnUnrestrictedVpn() {
        for (json in listOf(null, "", "null")) {
            assertEquals(
                IllegalArgumentException::class.java,
                runCatching { gson.readVpnOptions(json) }.exceptionOrNull()?.javaClass,
            )
        }
        assertEquals(JsonSyntaxException::class.java, runCatching {
            gson.readVpnOptions("[]")
        }.exceptionOrNull()?.javaClass)
    }

    @Test
    fun normalAndRestoredCoreOptionsResolveToTheSamePolicy() {
        val core = gson.readVpnOptions("""
            {"includePackage":["a","b"],"excludePackage":["a"],
             "accessControl":{"enable":true,"mode":"acceptSelected","acceptList":["b","c"],"rejectList":["b"]}}
        """)
        val ui = gson.readVpnOptions("""
            {"includePackage":["a","b"],"excludePackage":["a"],
             "accessControl":{"enable":true,"mode":"acceptSelected","acceptList":["b","c"],"rejectList":["b"],"sort":"none"}}
        """)
        assertEquals(allow("b"), resolve(core))
        assertEquals(resolve(core), resolve(ui))
    }

    @Test
    fun appliedAndUpdatedPolicyComparisonUsesTheEffectivePackageSet() {
        val active = VpnOptions(includePackage = listOf("a", "b"), excludePackage = listOf("c"))
        val applied = resolve(active)
        assertTrue(applied.equivalentTo(resolve(active.copy(includePackage = listOf("b", "a", "b", "missing")))))
        assertTrue(applied.equivalentTo(resolve(active.copy(accessControl = accept("b", "a", "c")))))
        assertFalse(applied.equivalentTo(resolve(active.copy(excludePackage = listOf("a")))))
        assertFalse(applied.equivalentTo(resolve(active.copy(includePackage = listOf("a", "c")))))
        assertFalse(applied.equivalentTo(resolve(VpnOptions())))
        assertFalse(resolve(active.copy(accessControl = accept("a"))).equivalentTo(applied))
        assertTrue(deny().equivalentTo(AppRoutingPolicy.Unrestricted))
        assertFalse(allow().equivalentTo(AppRoutingPolicy.Unrestricted))
    }

    @Test
    fun aLaterInstallationOrNewUidChangesTheDesiredPolicy() {
        val options = VpnOptions(excludePackage = listOf("missing"))
        fun resolveWith(uid: Int?) = AppliedAppRouting.resolve(options, own) {
            if (it == "missing") uid else installed[it]
        }

        val absent = resolveWith(null)
        assertFalse(absent.equivalentTo(resolveWith(5)))
        assertFalse(resolveWith(5).equivalentTo(resolveWith(6)))
        assertTrue(resolveWith(5).equivalentTo(resolveWith(5)))
    }

    @Test
    fun addingAnExcludedSharedUidPackageNarrowsThePreviousAllowlist() {
        val options = VpnOptions(includePackage = listOf("b"), excludePackage = listOf("b.alias"))
        val before = AppliedAppRouting.resolve(options, own) {
            if (it == "b.alias") null else installed[it]
        }
        val after = AppliedAppRouting.resolve(options, own, installed::get)
        assertEquals(allow("b"), before.policy)
        assertEquals(allow(), after.policy)
        assertFalse(before.equivalentTo(after))
    }

    @Test
    fun policyReturnsToAppliedAfterSubscriptionRollsBack() {
        val profile = VpnOptions(includePackage = listOf("a", "b"))
        val applied = AppliedAppRouting.resolve(profile, own, installed::get)
        val changed = AppliedAppRouting.resolve(profile.copy(excludePackage = listOf("b")), own, installed::get)
        val restored = AppliedAppRouting.resolve(profile.copy(includePackage = listOf("b", "a", "b")), own, installed::get)
        assertFalse(applied.equivalentTo(changed))
        assertTrue(applied.equivalentTo(restored))
    }
}
