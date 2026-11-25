package tun

import (
	"core/state"
	"net/netip"

	LC "github.com/metacubex/mihomo/listener/config"
)

func androidListenerOptions(fd int, cfg LC.Tun, plan state.AndroidRoutePlan) LC.Tun {
	options := LC.Tun{
		Enable:         true,
		FileDescriptor: fd,
		Stack:          cfg.Stack,
		// Mihomo also hijacks DNS on Addr().Next() for each supplied prefix,
		// including when the profile has no explicit DNSHijack entries.
		DNSHijack:              cfg.DNSHijack,
		MTU:                    plan.MTU,
		CongestionController:   cfg.CongestionController,
		EndpointIndependentNat: cfg.EndpointIndependentNat,
		UDPTimeout:             cfg.UDPTimeout,
		DisableICMPForwarding:  cfg.DisableICMPForwarding,
	}
	if plan.IPv4 {
		options.Inet4Address = []netip.Prefix{netip.MustParsePrefix(state.DefaultIpv4Address)}
	}
	if plan.IPv6 {
		options.Inet6Address = []netip.Prefix{netip.MustParsePrefix(state.DefaultIpv6Address)}
	}
	return options
}
