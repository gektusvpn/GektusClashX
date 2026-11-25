package com.gektus.clashx.service

import com.gektus.clashx.service.models.VpnOptions
import java.net.InetAddress

internal data class IpRouting(
    val routes: List<String>,
    val ipv4Address: String?,
    val ipv6Address: String?,
    val dnsAddress: String,
    val mtu: Int,
    val stack: String?,
    val congestionController: String?,
) {
    fun requireStartable() {
        require(routes.isNotEmpty()) { "Android VPN has no routes after applying route exclusions" }
        require(dnsAddress.isNotBlank()) { "Android VPN is missing its internal DNS address" }
        require(mtu > 0) { "Android VPN is missing its effective TUN MTU" }
    }

    // Android must not install a connected /30 or /126 route. Those prefixes
    // are used inside sing-tun to locate its DNS and TCP peers.
    fun interfaceAddresses(): List<Pair<InetAddress, Int>> = buildList {
        ipv4Address?.let { add(numericAddress(it.substringBefore('/')) to 32) }
        ipv6Address?.let { add(numericAddress(it.substringBefore('/')) to 128) }
    }

    companion object {
        fun from(options: VpnOptions) = IpRouting(
            routes = requireNotNull(options.routeAddress) { "Android VPN route plan is missing" },
            ipv4Address = if (options.ipv4) {
                requireNotNull(options.ipv4Address) { "Android VPN is missing its IPv4 interface address" }
            } else null,
            ipv6Address = if (options.ipv6) {
                requireNotNull(options.ipv6Address) { "Android VPN is missing its IPv6 interface address" }
            } else null,
            dnsAddress = options.dnsServerAddress,
            mtu = options.mtu,
            stack = options.stack,
            congestionController = options.congestionController,
        )
    }
}

internal data class AppliedVpnRouting(val apps: AppliedAppRouting, val ip: IpRouting) {
    fun equivalentTo(other: AppliedVpnRouting): Boolean =
        ip == other.ip && apps.equivalentTo(other.apps)
}

private val ipv4Literal = Regex("""(?:0|[1-9][0-9]{0,2})(?:\.(?:0|[1-9][0-9]{0,2})){3}""")
private val ipv6Literal = Regex("[0-9a-fA-F:.]+")

internal fun numericAddress(value: String): InetAddress {
    require(
        if (':' in value) ipv6Literal.matches(value)
        else ipv4Literal.matches(value) && value.split('.').all { it.toInt() <= 255 },
    ) { "Invalid numeric VPN address: $value" }
    return InetAddress.getByName(value).also {
        require(it.address.size == if (':' in value) 16 else 4) {
            "Unsupported VPN address family: $value"
        }
    }
}
