package tun

import (
	"core/state"
	"net/netip"
	"reflect"
	"testing"

	"github.com/metacubex/mihomo/constant"
	LC "github.com/metacubex/mihomo/listener/config"
)

func TestAndroidListenerUsesCommittedMTUAndAddresses(t *testing.T) {
	for _, stack := range []constant.TUNStack{constant.TunSystem, constant.TunMixed, constant.TunGvisor} {
		for _, tc := range []struct {
			name   string
			routes []netip.Prefix
			dns    string
			ipv4   []netip.Prefix
			ipv6   []netip.Prefix
		}{
			{"IPv4 only", []netip.Prefix{netip.MustParsePrefix("10.0.0.0/8")}, "172.19.0.2",
				[]netip.Prefix{netip.MustParsePrefix("172.19.0.1/30")}, nil},
			{"IPv6 only", []netip.Prefix{netip.MustParsePrefix("2001:db8::/32")}, "fdfe:dcba:9876::2",
				nil, []netip.Prefix{netip.MustParsePrefix("fdfe:dcba:9876::1/126")}},
			{"dual stack", nil, "172.19.0.2", []netip.Prefix{netip.MustParsePrefix("172.19.0.1/30")},
				[]netip.Prefix{netip.MustParsePrefix("fdfe:dcba:9876::1/126")}},
		} {
			t.Run(stack.String()+"/"+tc.name, func(t *testing.T) {
				plan, err := state.ResolveAndroidRoutes(tc.routes, nil, state.AndroidRouteSettings{IPv6: true}, stack != constant.TunGvisor)
				if err != nil {
					t.Fatal(err)
				}
				plan.MTU, err = state.ResolveAndroidMTU(1400, plan.IPv6)
				if err != nil {
					t.Fatal(err)
				}
				vpnOptions := state.AndroidVpnOptions{AndroidRoutePlan: plan}
				cfg := LC.Tun{MTU: 9000, Stack: stack}
				listener := androidListenerOptions(42, cfg, plan)
				if listener.MTU != vpnOptions.MTU || listener.MTU != 1400 || listener.FileDescriptor != 42 ||
					listener.Stack != stack || !reflect.DeepEqual(listener.Inet4Address, tc.ipv4) ||
					!reflect.DeepEqual(listener.Inet6Address, tc.ipv6) || plan.DnsServerAddress != tc.dns {
					t.Fatalf("inconsistent Android plan %+v and Go TUN %+v", plan, listener)
				}
			})
		}
	}
}
