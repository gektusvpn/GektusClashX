package main

import (
	"core/state"
	"encoding/json"
	"fmt"
	"reflect"
	"strings"
	"testing"

	"github.com/metacubex/mihomo/config"
)

func TestAndroidMTUFromProfileAndSavedSetup(t *testing.T) {
	for _, tc := range []struct {
		name, yaml string
		want       uint32
	}{
		{"no profile", "", 1500},
		{"missing", "tun: {}", 1500},
		{"null", "tun: {mtu: null}", 1500},
		{"zero", "tun: {mtu: 0}", 1500},
		{"explicit default", "tun: {mtu: 1500}", 1500},
		{"clash raw", "tun: {mtu: 1400}", 1400},
		{"yaml merge", "tun: {<<: &defaults {mtu: 9000}}", 9000},
	} {
		t.Run(tc.name, func(t *testing.T) {
			raw, err := decodeAndroidProfileConfig([]byte(tc.yaml))
			if err != nil {
				t.Fatal(err)
			}
			// The Flutter bridge preserves the raw config map, which is also
			// used as the SetupParams payload of the saved autonomous snapshot.
			data, err := json.Marshal(&SetupParams{Config: raw, AndroidRoutes: &state.AndroidRouteSettings{IPv6: true}})
			if err != nil {
				t.Fatal(err)
			}
			params, err := decodeSetupParams(data)
			if err != nil {
				t.Fatal(err)
			}
			runLock.Lock()
			_, err = parseSetupConfig(params, false)
			runLock.Unlock()
			if err != nil || params.androidRoutePlan.MTU != tc.want {
				t.Fatalf("confirmed MTU = %d, want %d (error: %v)", params.androidRoutePlan.MTU, tc.want, err)
			}
		})
	}

	for _, yaml := range []string{
		"tun: {mtu: -1}", "tun: {mtu: 1400.0}", "tun: {mtu: '1400'}",
		"tun: {mtu: true}", "tun: {mtu: []}", "tun: {<<: {mtu: 1400.5}}",
		"tun: {congestion-controller: cubic}",
	} {
		if _, err := decodeAndroidProfileConfig([]byte(yaml)); err == nil {
			t.Errorf("accepted invalid YAML: %s", yaml)
		}
	}
	for _, field := range []string{
		`"mtu": -1`, `"mtu": 1400.0`, `"mtu": "1400"`, `"mtu": true`,
		`"mtu": []`, `"mtu": 4294967296`, `"congestion-controller": "cubic"`,
	} {
		if _, err := decodeSetupParams([]byte(`{"android-routes":{},"config":{"tun":{` + field + `}}}`)); err == nil {
			t.Errorf("accepted invalid JSON: %s", field)
		}
	}
}

func TestAndroidMTUDependsOnRoutedFamilies(t *testing.T) {
	for _, tc := range []struct {
		routes string
		mtu    uint32
		want6  bool
		err    bool
	}{
		{`"route-address":["10.0.0.0/8"]`, 68, false, false},
		{`"route-address":["10.0.0.0/8"]`, 67, false, true},
		{`"route-exclude-address":["::/0"]`, 1279, false, false},
		{`"route-exclude-address":["0.0.0.0/0"]`, 1279, false, true},
		{`"route-address":["2001:db8::/32"]`, 1280, true, false},
		{`"route-address":[]`, 65535, true, false},
		{`"route-address":[]`, 65536, false, true},
		{`"route-exclude-address":["0.0.0.0/0","::/0"]`, 1500, false, false},
	} {
		t.Run(fmt.Sprintf("%s/mtu=%d", tc.routes, tc.mtu), func(t *testing.T) {
			data := []byte(`{"android-routes":{"ipv6":true},"config":{"tun":{` + tc.routes + `}}}`)
			params, err := decodeSetupParams(data)
			if err != nil {
				t.Fatal(err)
			}
			params.Config.Tun.MTU = tc.mtu
			runLock.Lock()
			_, err = parseSetupConfig(params, false)
			runLock.Unlock()
			if tc.err {
				if err == nil || !strings.Contains(err.Error(), "tun.mtu") {
					t.Fatalf("expected MTU rejection, got %v", err)
				}
			} else if err != nil || params.androidRoutePlan.MTU != tc.mtu || params.androidRoutePlan.IPv6 != tc.want6 {
				t.Fatalf("unexpected plan: %+v (error: %v)", params.androidRoutePlan, err)
			}
		})
	}
}

func TestAndroidNTPPlatformLimit(t *testing.T) {
	for _, tc := range []struct {
		platform string
		enabled  bool
		request  bool
		write    bool
	}{
		{"android", true, true, false},
		{"android", true, false, false},
		{"android", false, true, false},
		{"linux", true, true, true},
		{"windows", true, true, true},
		{"darwin", true, true, true},
	} {
		raw := config.DefaultRawConfig()
		raw.NTP = config.RawNTP{
			Enable: tc.enabled, WriteToSystem: tc.request,
			Server: "ntp.example", Port: 8123, Interval: 29, DialerProxy: "DIRECT",
		}
		candidate, err := config.ParseRawConfig(raw)
		if err != nil {
			t.Fatal(err)
		}
		want := *candidate.NTP
		want.WriteToSystem = tc.write
		applyPlatformConfigLimits(candidate, tc.platform)
		if !reflect.DeepEqual(*candidate.NTP, want) || raw.NTP.WriteToSystem != tc.request {
			t.Errorf("%+v: got %+v, source flag %t, want %+v", tc, candidate.NTP, raw.NTP.WriteToSystem, want)
		}
	}
}
