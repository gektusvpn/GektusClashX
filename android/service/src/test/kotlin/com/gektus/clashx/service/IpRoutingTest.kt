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
            {"routeAddress":["::/0"],"ipv4":false,"ipv6":true,"dnsServerAddress":"fdfe:dcba:9876::2"}
        """))
        plan.requireStartable()
        assertNull(plan.ipv4Address)
        assertEquals("fdfe:dcba:9876::1/126", plan.ipv6Address)
        assertEquals(16, numericAddress(plan.dnsAddress).address.size)
    }

    @Test
    fun routeComparisonIncludesBothRoutesAndAppRouting() {
        val options = gson.readVpnOptions("""
            {"routeAddress":["0.0.0.0/0"],"dnsServerAddress":"172.19.0.2"}
        """)
        val ip = IpRouting.from(options)
        val apps = AppliedAppRouting.resolve(options, "vpn") { 1 }
        val applied = AppliedVpnRouting(apps, ip)
        assertTrue(applied.equivalentTo(AppliedVpnRouting(apps, IpRouting.from(options.copy(routeRevision = 42)))))
        assertFalse(applied.equivalentTo(AppliedVpnRouting(apps, ip.copy(routes = listOf("128.0.0.0/1")))))
        val restricted = AppliedAppRouting.resolve(options.copy(includePackage = listOf("vpn")), "vpn") { 1 }
        assertFalse(applied.equivalentTo(AppliedVpnRouting(restricted, ip)))
    }

    @Test(expected = IllegalArgumentException::class)
    fun dnsNamesAreRejectedBeforeResolution() {
        numericAddress("example.org")
    }
}
