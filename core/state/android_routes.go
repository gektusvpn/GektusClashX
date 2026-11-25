package state

import (
	"fmt"
	"net/netip"

	"go4.org/netipx"
)

// Keep both computation and the Parcelable payload bounded. 4096 IPv6
// strings, even in expanded notation, fit comfortably below Binder's limit.
const maxAndroidRoutes = 4096

type AndroidRouteSettings struct {
	IPv6          bool           `json:"ipv6"`
	BypassInclude []netip.Prefix `json:"bypass-include,omitempty"`
}

type AndroidRoutePlan struct {
	RouteAddress     []netip.Prefix `json:"routeAddress"`
	IPv4             bool           `json:"ipv4"`
	IPv6             bool           `json:"ipv6"`
	DnsServerAddress string         `json:"dnsServerAddress"`
}

var (
	defaultRoute4 = netip.MustParsePrefix("0.0.0.0/0")
	defaultRoute6 = netip.MustParsePrefix("::/0")
)

func androidRouteSet(include, exclude, bypassInclude []netip.Prefix, ipv6 bool) (*netipx.IPSet, *netipx.IPSet, error) {
	if len(include)+len(exclude)+len(bypassInclude) > maxAndroidRoutes {
		return nil, nil, fmt.Errorf("Android VPN route input exceeds %d CIDRs", maxAndroidRoutes)
	}
	build := func(prefixes []netip.Prefix, field string) (*netipx.IPSet, error) {
		var builder netipx.IPSetBuilder
		for _, prefix := range prefixes {
			if !prefix.IsValid() || prefix.Addr().Is4In6() {
				return nil, fmt.Errorf("%s: unsupported Android VPN prefix %s", field, prefix)
			}
			builder.AddPrefix(prefix.Masked())
		}
		return builder.IPSet()
	}
	if len(include) == 0 {
		include = []netip.Prefix{defaultRoute4, defaultRoute6}
	}
	included, err := build(include, "route-address")
	if err != nil {
		return nil, nil, err
	}
	excluded, err := build(exclude, "route-exclude-address")
	if err != nil {
		return nil, nil, err
	}
	var result netipx.IPSetBuilder
	result.AddSet(included)
	if len(bypassInclude) != 0 {
		limit, err := build(bypassInclude, "local-network bypass")
		if err != nil {
			return nil, nil, err
		}
		result.Intersect(limit)
	}
	result.RemoveSet(excluded)
	if !ipv6 {
		result.RemovePrefix(defaultRoute6)
	}
	resolved, err := result.IPSet()
	return resolved, excluded, err
}

func ResolveAndroidRoutes(include, exclude []netip.Prefix, settings AndroidRouteSettings, tcpPeers bool) (AndroidRoutePlan, error) {
	plan := AndroidRoutePlan{RouteAddress: []netip.Prefix{}}
	routes, excluded, err := androidRouteSet(include, exclude, settings.BypassInclude, settings.IPv6)
	if err != nil {
		return plan, err
	}
	plan.IPv4 = routes.OverlapsPrefix(defaultRoute4)
	plan.IPv6 = routes.OverlapsPrefix(defaultRoute6)
	if !plan.IPv4 && !plan.IPv6 {
		return plan, nil
	}

	dns4 := netip.MustParseAddr(GetDnsServerAddress())
	dns6 := netip.MustParsePrefix(DefaultIpv6Address).Addr().Next()
	var dns netip.Addr
	switch {
	case plan.IPv4 && !excluded.Contains(dns4):
		dns = dns4
	case plan.IPv6 && !excluded.Contains(dns6):
		dns = dns6
	default:
		return plan, fmt.Errorf("Android VPN route-exclude-address blocks the internal DNS in every routed IP family")
	}
	plan.DnsServerAddress = dns.String()

	// TCP in Mihomo's system and mixed stacks also uses each family's
	// peer address for the local forwarder. Never punch one through a
	// subscription exclusion, even when DNS can use the other family.
	var services netipx.IPSetBuilder
	services.AddSet(routes)
	services.Add(dns)
	if tcpPeers {
		for _, peer := range []struct {
			active bool
			addr   netip.Addr
		}{{plan.IPv4, dns4}, {plan.IPv6, dns6}} {
			if !peer.active {
				continue
			}
			if excluded.Contains(peer.addr) {
				return plan, fmt.Errorf("Android VPN route-exclude-address blocks TUN TCP peer %s required by the system or mixed stack", peer.addr)
			}
			services.Add(peer.addr)
		}
	}
	routes, err = services.IPSet()
	if err != nil {
		return plan, err
	}
	for _, r := range routes.Ranges() {
		start := len(plan.RouteAddress)
		plan.RouteAddress = r.AppendPrefixes(plan.RouteAddress)
		for _, route := range plan.RouteAddress[start:] {
			if route.Addr().Is4In6() {
				return AndroidRoutePlan{}, fmt.Errorf("Android VPN route plan contains an unsupported IPv4-mapped IPv6 prefix: %s", route)
			}
		}
		if len(plan.RouteAddress) > maxAndroidRoutes {
			return AndroidRoutePlan{}, fmt.Errorf("Android VPN route result exceeds %d CIDRs", maxAndroidRoutes)
		}
	}
	return plan, nil
}
