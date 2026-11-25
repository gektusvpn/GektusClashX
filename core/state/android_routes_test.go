package state

import (
	"fmt"
	"math/rand"
	"net/netip"
	"reflect"
	"strings"
	"testing"
)

func prefixes(values ...string) []netip.Prefix {
	var result []netip.Prefix
	for _, value := range values {
		result = append(result, netip.MustParsePrefix(value))
	}
	return result
}

func TestAndroidRouteDifference(t *testing.T) {
	for _, tc := range []struct {
		name             string
		include, exclude []netip.Prefix
		inside, outside  string
		count            int
	}{
		{"IPv4 default minus 10/8", prefixes("0.0.0.0/0"), prefixes("10.0.0.0/8"), "11.0.0.1", "10.0.0.1", 8},
		{"nested exclusion", prefixes("10.0.0.0/8"), prefixes("10.1.0.0/16"), "10.2.0.1", "10.1.0.1", 8},
		{"unrelated exclusion", prefixes("10.0.0.0/8"), prefixes("192.168.0.0/16"), "10.1.0.1", "192.168.0.1", 1},
		{"equal exclusion", prefixes("10.0.0.0/8"), prefixes("10.0.0.0/8"), "", "10.0.0.1", 0},
		{"containing exclusion", prefixes("10.0.0.0/8"), prefixes("0.0.0.0/0"), "", "10.0.0.1", 0},
		{"IPv6 default minus ULA", prefixes("::/0"), prefixes("fc00::/7"), "2001:db8::1", "fd00::1", 7},
		{"nested IPv6", prefixes("2001:db8::/32"), prefixes("2001:db8:1::/48"), "2001:db8:2::1", "2001:db8:1::1", 16},
		{"IPv6 only", prefixes("::/0", "0.0.0.0/0"), prefixes("0.0.0.0/0"), "::1", "8.8.8.8", 1},
		{"IPv4 only", prefixes("::/0", "0.0.0.0/0"), prefixes("::/0"), "8.8.8.8", "::1", 1},
		{"nothing", prefixes("::/0", "0.0.0.0/0"), prefixes("0.0.0.0/0", "::/0"), "", "::1", 0},
		{"explicit IPv4", prefixes("10.2.3.4/8"), nil, "10.0.0.1", "::1", 1},
		{"default", nil, nil, "0.0.0.0", "", 2},
		{"host boundaries", prefixes("255.255.255.255/32", "ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff/128"),
			prefixes("255.255.255.255/32"), "ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff", "255.255.255.255", 1},
	} {
		t.Run(tc.name, func(t *testing.T) {
			set, _, err := androidRouteSet(tc.include, tc.exclude, nil, true)
			if err != nil {
				t.Fatal(err)
			}
			if got := set.Prefixes(); len(got) != tc.count {
				t.Fatalf("got %v, expected %d prefixes", got, tc.count)
			}
			if tc.inside != "" && !set.Contains(netip.MustParseAddr(tc.inside)) {
				t.Errorf("lost %s", tc.inside)
			}
			if tc.outside != "" && set.Contains(netip.MustParseAddr(tc.outside)) {
				t.Errorf("wrongly included %s", tc.outside)
			}
		})
	}
}

func TestAndroidRoutePlanDNSAndEmptyResult(t *testing.T) {
	for _, tc := range []struct {
		name          string
		inc, exc, lan []netip.Prefix
		ipv6          bool
		want          []netip.Prefix
		dns           string
		wantError     bool
	}{
		{"default v4 only", nil, nil, nil, false, prefixes("0.0.0.0/0"), "172.19.0.2", false},
		{"explicit v4 only", prefixes("10.0.0.0/8"), nil, nil, true, prefixes("10.0.0.0/8", "172.19.0.2/32"), "172.19.0.2", false},
		{"explicit v6 only", prefixes("2001:db8::/32"), nil, nil, true, prefixes("2001:db8::/32", "fdfe:dcba:9876::2/128"), "fdfe:dcba:9876::2", false},
		{"IPv4 completely excluded", nil, prefixes("0.0.0.0/0"), nil, true, prefixes("::/0"), "fdfe:dcba:9876::2", false},
		{"fully excluded", nil, prefixes("0.0.0.0/0", "::/0"), nil, true, []netip.Prefix{}, "", false},
		{"IPv6 disabled", prefixes("::/0"), nil, nil, false, []netip.Prefix{}, "", false},
		{"no internal DNS", prefixes("10.0.0.0/8"), prefixes("172.19.0.0/30"), nil, true, nil, "", true},
		{"local bypass with provider limit", prefixes("10.0.0.0/8", "11.0.0.0/8"), prefixes("11.128.0.0/9"),
			prefixes("11.0.0.0/8", "12.0.0.0/8"), true, prefixes("11.0.0.0/9", "172.19.0.2/32"), "172.19.0.2", false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, err := ResolveAndroidRoutes(tc.inc, tc.exc, AndroidRouteSettings{IPv6: tc.ipv6, BypassInclude: tc.lan}, false)
			if tc.wantError {
				if err == nil || !strings.Contains(err.Error(), "internal DNS") {
					t.Fatalf("expected DNS error, got %v", err)
				}
				return
			}
			if err != nil || !reflect.DeepEqual(got.RouteAddress, tc.want) || got.DnsServerAddress != tc.dns {
				t.Fatalf("got %+v (%v), wanted %v with DNS %s", got, err, tc.want, tc.dns)
			}
		})
	}
}

func TestAndroidRouteValidationAndBounds(t *testing.T) {
	for _, input := range []string{"10.0.0.0/33", "::/129", "example.org/24", "fe80::1%wlan0/64", "foo", "192.0.2.1/024"} {
		if _, err := netip.ParsePrefix(input); err == nil {
			t.Errorf("accepted invalid input %q", input)
		}
	}
	for _, input := range [][]netip.Prefix{{{}}, prefixes("::ffff:192.0.2.1/128"), make([]netip.Prefix, maxAndroidRoutes+1)} {
		if _, err := ResolveAndroidRoutes(input, nil, AndroidRouteSettings{}, false); err == nil {
			t.Errorf("accepted invalid route input with %d entries", len(input))
		}
	}
	var excluded []netip.Prefix
	for i := 0; i < 64; i++ {
		excluded = append(excluded, netip.MustParsePrefix(fmt.Sprintf("2001:%x::1/128", i)))
	}
	if _, err := ResolveAndroidRoutes(nil, excluded, AndroidRouteSettings{IPv6: true}, false); err == nil ||
		!strings.Contains(err.Error(), "result exceeds") {
		t.Fatalf("expected route result limit, got %v", err)
	}
}

func TestAndroidRouteDifferenceProperties(t *testing.T) {
	random := rand.New(rand.NewSource(42))
	for iteration := 0; iteration < 100; iteration++ {
		var included, excluded []netip.Prefix
		for i := 0; i < 20; i++ {
			addr := netip.AddrFrom4([4]byte{192, 0, 2, byte(random.Intn(256))})
			p := netip.PrefixFrom(addr, 24+random.Intn(9))
			if i%2 == 0 {
				included = append(included, p)
			} else {
				excluded = append(excluded, p)
			}
		}
		networks, _, err := androidRouteSet(included, excluded, nil, true)
		if err != nil {
			t.Fatal(err)
		}
		for i := 0; i < 256; i++ {
			addr := netip.AddrFrom4([4]byte{192, 0, 2, byte(i)})
			match := func(list []netip.Prefix) bool {
				for _, p := range list {
					if p.Contains(addr) {
						return true
					}
				}
				return false
			}
			if want := match(included) && !match(excluded); networks.Contains(addr) != want {
				t.Fatalf("unexpected coverage of %s (iteration %d)", addr, iteration)
			}
		}
		random.Shuffle(len(included), func(i, j int) { included[i], included[j] = included[j], included[i] })
		random.Shuffle(len(excluded), func(i, j int) { excluded[i], excluded[j] = excluded[j], excluded[i] })
		shuffled, _, err := androidRouteSet(included, excluded, nil, true)
		if err != nil || !shuffled.Equal(networks) {
			t.Fatalf("the result depends on order: %v", err)
		}
		again, _, err := androidRouteSet(networks.Prefixes(), excluded, nil, true)
		if len(networks.Ranges()) != 0 && (err != nil || !again.Equal(networks)) {
			t.Fatalf("the result is not idempotent: %v", err)
		}
	}
}

func TestAndroidRoutePlanCanonicalRepresentation(t *testing.T) {
	a, err := ResolveAndroidRoutes(prefixes("10.0.0.0/8"), nil, AndroidRouteSettings{IPv6: true}, false)
	if err != nil {
		t.Fatal(err)
	}
	b, err := ResolveAndroidRoutes(prefixes("10.128.1.1/9", "10.0.0.0/9", "10.0.1.0/24", "10.0.0.0/9"),
		prefixes("192.168.0.0/16"), AndroidRouteSettings{IPv6: true}, false)
	if err != nil || !reflect.DeepEqual(a, b) {
		t.Fatalf("equivalent input produces different VPN plans: %v vs %v (%v)", a, b, err)
	}
}

func BenchmarkAndroidRoutePlan(b *testing.B) {
	var excluded []netip.Prefix
	for i := 0; i < 2048; i++ {
		excluded = append(excluded, netip.PrefixFrom(netip.AddrFrom4([4]byte{10, byte(i >> 8), byte(i), 0}), 24))
	}
	for i := 0; i < b.N; i++ {
		if _, err := ResolveAndroidRoutes(nil, excluded, AndroidRouteSettings{IPv6: true}, false); err != nil {
			b.Fatal(err)
		}
	}
}

func TestAndroidSystemAndMixedStacksRequireBothRoutedPeers(t *testing.T) {
	routes := prefixes("10.0.0.0/8", "2001:db8::/32")
	plan, err := ResolveAndroidRoutes(routes, nil, AndroidRouteSettings{IPv6: true}, true)
	want := prefixes("10.0.0.0/8", "172.19.0.2/32", "2001:db8::/32", "fdfe:dcba:9876::2/128")
	if err != nil || !reflect.DeepEqual(plan.RouteAddress, want) {
		t.Fatalf("got %+v, %v, want %v", plan, err, want)
	}
	_, err = ResolveAndroidRoutes(routes, prefixes("fc00::/7"), AndroidRouteSettings{IPv6: true}, true)
	if err == nil || !strings.Contains(err.Error(), "TCP peer") {
		t.Fatalf("expected a TCP peer conflict, got %v", err)
	}
	plan, err = ResolveAndroidRoutes(routes, prefixes("172.19.0.2/32"), AndroidRouteSettings{IPv6: true}, false)
	if err != nil || plan.DnsServerAddress != "fdfe:dcba:9876::2" {
		t.Fatalf("gVisor should use the other allowed DNS address: %+v, %v", plan, err)
	}
}
