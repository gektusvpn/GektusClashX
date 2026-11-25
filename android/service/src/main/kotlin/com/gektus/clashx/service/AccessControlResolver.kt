package com.gektus.clashx.service

import com.gektus.clashx.common.AccessControlMode
import com.gektus.clashx.service.models.VpnOptions

internal sealed interface AppRoutingPolicy {
    data object Unrestricted : AppRoutingPolicy
    data class Allow(val packages: Set<String>) : AppRoutingPolicy
    data class Deny(val packages: Set<String>) : AppRoutingPolicy

    fun equivalentTo(other: AppRoutingPolicy): Boolean =
        this == other ||
            (this == Unrestricted && other == Deny(emptySet())) ||
            (this == Deny(emptySet()) && other == Unrestricted)
}

// Keep the UID observed at establishment so reinstalling a package with a
// different UID is visible even when its name is unchanged.
internal class AppliedAppRouting private constructor(
    val policy: AppRoutingPolicy,
    private val packageUids: Map<String, Int>,
) {
    fun equivalentTo(other: AppliedAppRouting): Boolean =
        policy.equivalentTo(other.policy) && packageUids == other.packageUids

    fun withPolicy(policy: AppRoutingPolicy): AppliedAppRouting {
        val packages = when (policy) {
            AppRoutingPolicy.Unrestricted -> emptySet()
            is AppRoutingPolicy.Allow -> policy.packages
            is AppRoutingPolicy.Deny -> policy.packages
        }
        return AppliedAppRouting(policy, packageUids.filterKeys { it in packages })
    }

    companion object {
        fun resolve(options: VpnOptions, ownPackage: String, uidOf: (String) -> Int?): AppliedAppRouting {
            val resolved = mutableMapOf<String, Int?>()
            val policy = AccessControlResolver.resolve(options, ownPackage) { name ->
                if (!resolved.containsKey(name)) resolved[name] = uidOf(name)
                resolved[name]
            }
            return AppliedAppRouting(policy, resolved.mapNotNull { (name, uid) ->
                uid?.let { name to it }
            }.toMap()).withPolicy(policy)
        }
    }
}

internal object AccessControlResolver {
    /** [uidOf] returns null for packages absent from the VPN's Android user. */
    fun resolve(
        options: VpnOptions,
        ownPackage: String,
        uidOf: (String) -> Int?,
    ): AppRoutingPolicy {
        val include = options.includePackage.packageNames()
        val exclude = options.excludePackage.packageNames()
        val user = options.accessControl?.takeIf { it.enable }
        val allowSelected = user?.mode == AccessControlMode.acceptSelected
        val denied = exclude + if (user != null && !allowSelected) {
            user.rejectList.packageNames()
        } else {
            emptySet()
        }

        if (include.isEmpty() && !allowSelected) {
            if (denied.isEmpty() && user == null) return AppRoutingPolicy.Unrestricted
            if (denied.isEmpty()) return AppRoutingPolicy.Deny(emptySet())
            val ownUid = checkNotNull(uidOf(ownPackage)) { "VPN client package is missing" }
            return AppRoutingPolicy.Deny(denied.filterTo(mutableSetOf()) { name ->
                uidOf(name)?.let { it != ownUid } == true
            })
        }

        val ownUid = checkNotNull(uidOf(ownPackage)) { "VPN client package is missing" }
        val selected = if (allowSelected) user?.acceptList.packageNames() else include
        val candidates = if (include.isEmpty()) selected else include intersect selected
        // Android routes by UID. If an excluded package shares a UID with an
        // otherwise allowed app, exclude that UID too. The client UID must
        // remain included for the client itself, including for an empty allowlist.
        // Its outbound core sockets use VpnService.protect(). Android cannot
        // separate any other package sharing that UID from the client.
        val deniedUids = denied.mapNotNullTo(mutableSetOf(), uidOf)
        val allowed = mutableSetOf(ownPackage)
        (candidates - denied - ownPackage).filterTo(allowed) { name ->
            uidOf(name)?.let { it == ownUid || it !in deniedUids } == true
        }
        return AppRoutingPolicy.Allow(allowed)
    }

    private fun List<String?>?.packageNames(): Set<String> =
        orEmpty().filterNotNull().filterNot { it.isBlank() }.toSet()
}
