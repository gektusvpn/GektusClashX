package com.gektus.clashx.service

import com.gektus.clashx.service.models.VpnOptions
import java.net.InetAddress

internal data class IpRouting(
    val routes: List<String>,
    val ipv4Address: String?,
    val ipv6Address: String?,
    val dnsAddress: String,
) {
    fun requireStartable() {
        require(routes.isNotEmpty()) { "Android VPN has no routes after applying route exclusions" }
        require(dnsAddress.isNotBlank()) { "Android VPN is missing its internal DNS address" }
    }

    companion object {
        fun from(options: VpnOptions) = IpRouting(
            routes = requireNotNull(options.routeAddress) { "Android VPN route plan is missing" },
            ipv4Address = options.ipv4Address.takeIf { options.ipv4 },
            ipv6Address = options.ipv6Address.takeIf { options.ipv6 },
            dnsAddress = options.dnsServerAddress,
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
