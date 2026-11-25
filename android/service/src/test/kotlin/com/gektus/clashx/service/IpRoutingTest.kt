package com.gektus.clashx.service

import com.gektus.clashx.service.models.readVpnOptions
import com.google.gson.Gson
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class IpRoutingTest {
    private val gson = Gson()

    @Test(expected = IllegalArgumentException::class)
    fun missingPlanIsAnError() {
        IpRouting.from(gson.readVpnOptions("{}"))
    }

    @Test(expected = IllegalArgumentException::class)
    fun explicitlyEmptyPlanCannotStart() {
        val plan = IpRouting.from(gson.readVpnOptions("""{"routeAddress":[],"ipv4":false,"ipv6":false}"""))
        assertTrue(plan.routes.isEmpty())
        plan.requireStartable()
    }

    @Test
    fun ipv6OnlyPlanCarriesOnlyIpv6AddressAndInternalDns() {
        val plan = IpRouting.from(gson.readVpnOptions("""
            {"routeAddress":["::/0"],"ipv4":false,"ipv6":true,"ipv6Address":"fdfe:dcba:9876::1/126",
             "dnsServerAddress":"fdfe:dcba:9876::2","mtu":1280}
        """))
        plan.requireStartable()
        assertNull(plan.ipv4Address)
        assertEquals("fdfe:dcba:9876::1/126", plan.ipv6Address)
        assertEquals(16, numericAddress(plan.dnsAddress).address.size)
        assertEquals(listOf(128), plan.interfaceAddresses().map { it.second })
    }

    @Test
    fun routeComparisonIncludesBothRoutesAndAppRouting() {
        val options = gson.readVpnOptions("""
            {"routeAddress":["0.0.0.0/0"],"ipv4Address":"172.19.0.1/30",
             "dnsServerAddress":"172.19.0.2","mtu":1500,"stack":"Mixed"}
        """)
        val ip = IpRouting.from(options)
        val apps = AppliedAppRouting.resolve(options, "vpn") { 1 }
        val applied = AppliedVpnRouting(apps, ip)
        assertTrue(applied.equivalentTo(AppliedVpnRouting(apps, IpRouting.from(options.copy(routeRevision = 42)))))
        assertFalse(applied.equivalentTo(AppliedVpnRouting(apps, ip.copy(routes = listOf("128.0.0.0/1")))))
        assertFalse(applied.equivalentTo(AppliedVpnRouting(apps, IpRouting.from(options.copy(mtu = 1400)))))
        assertFalse(applied.equivalentTo(AppliedVpnRouting(apps, IpRouting.from(options.copy(stack = "gVisor")))))
        val mips = IpRouting.from(options.copy(stack = "Mips", congestionController = "cubic"))
        assertFalse(AppliedVpnRouting(apps, mips).equivalentTo(
            AppliedVpnRouting(apps, mips.copy(congestionController = "bbr")),
        ))
        val restricted = AppliedAppRouting.resolve(options.copy(includePackage = listOf("vpn")), "vpn") { 1 }
        assertFalse(applied.equivalentTo(AppliedVpnRouting(restricted, ip)))
    }

    @Test
    fun dualStackBuilderUsesHostPrefixesAndConfirmedMtu() {
        val plan = IpRouting.from(gson.readVpnOptions("""
            {"routeAddress":["0.0.0.0/0","::/0"],"ipv6":true,
             "ipv4Address":"172.19.0.1/30","ipv6Address":"fdfe:dcba:9876::1/126",
             "dnsServerAddress":"172.19.0.2","mtu":9000}
        """))
        plan.requireStartable()
        assertEquals(listOf(32, 128), plan.interfaceAddresses().map { it.second })
        assertEquals(9000, plan.mtu)
    }

    @Test
    fun missingAndNullMtuFailClosed() {
        for (mtu in listOf("", ""","mtu":null""")) {
            val plan = IpRouting.from(gson.readVpnOptions(
                """{"routeAddress":["0.0.0.0/0"],"ipv4Address":"172.19.0.1/30","dnsServerAddress":"172.19.0.2"$mtu}""",
            ))
            assertEquals(0, plan.mtu)
            assertTrue(runCatching { plan.requireStartable() }.exceptionOrNull() is IllegalArgumentException)
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun activeFamilyMustHaveAnAddressFromGo() {
        IpRouting.from(gson.readVpnOptions(
            """{"routeAddress":["::/0"],"ipv4":false,"ipv6":true,"ipv6Address":null,"mtu":1500}""",
        ))
    }

    @Test(expected = IllegalArgumentException::class)
    fun dnsNamesAreRejectedBeforeResolution() {
        numericAddress("example.org")
    }
}
