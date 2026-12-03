package main

import (
	"core/state"
	"encoding/json"
	"os"
	"path/filepath"
	"reflect"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/hub/executor"
	"github.com/metacubex/mihomo/tunnel"
)

// The selector has no auto health check and the DNS responder is local to
// Mihomo, so these tests exercise config state without live network traffic.
const workingSetup = `{
  "android-routes":{"ipv6":true},
  "config": {
    "mode": "rule",
    "interface-name": "",
    "proxy-groups": [{"name":"working","type":"select","proxies":["DIRECT","REJECT"]}],
    "rule": ["MATCH,working"],
    "dns": {"enable":true,"nameserver":["rcode://success"]},
    "ntp": {"enable":false,"write-to-system":true},
    "tun":{
      "mtu":1400,
      "include-package":["working.app"],"exclude-package":["excluded.app"],
      "route-address":["10.0.0.0/8"],"route-exclude-address":["10.1.0.0/16"]
    }
  },
  "selected-map": {"working":"REJECT"},
  "test-url": "https://working.example/generate_204"
}`

// Invalid DNS is discovered late, after Mihomo has temporarily applied mode,
// interface, and other general settings while parsing the candidate.
const rejectedSetup = `{
  "config": {
    "mode":"global",
    "interface-name":"candidate-interface",
    "proxy-groups": [{"name":"wrong","type":"select","proxies":["DIRECT","REJECT"],"interval":240}],
    "rule": ["MATCH,wrong"],
    "dns":{"enable":true,"nameserver":[]},
    "tun":{"include-package":["wrong.app"],"exclude-package":["different.app"]}
  },
  "selected-map":{"working":"DIRECT"},
  "test-url":"https://rejected.example/generate_204"
}`

func TestSetupConfigPreservesRunningConfiguration(t *testing.T) {
	oldHome := constant.Path.HomeDir()
	oldState := *state.CurrentState
	t.Cleanup(func() {
		handleShutdown()
		constant.SetHomeDir(oldHome)
		*state.CurrentState = oldState
	})

	t.Run("bad first start keeps core unconfigured", func(t *testing.T) {
		home := constant.Path.HomeDir()
		result := handleQuickStart(`{"home-dir":"unused-candidate-home","version":1}`, []byte(rejectedSetup),
			`{"current-profile-name":"rejected","vpn-props":{"accessControl":{"enable":true}}}`)
		if !strings.Contains(result, "NameServer cannot be empty") {
			t.Fatalf("unexpected startup error: %q", result)
		}
		if currentConfig != nil || isInit.Load() || isRunning || tunUp.Load() || handleStartListener() {
			t.Fatal("rejected first start initialized or started a VPN")
		}
		if constant.Path.HomeDir() != home || !reflect.DeepEqual(*state.CurrentState, oldState) {
			t.Fatal("rejected startup published init or VPN state")
		}
	})

	t.Run("invalid MTU cannot start a cold Android VPN", func(t *testing.T) {
		bad := strings.Replace(workingSetup, `"mtu":1400`, `"mtu":65536`, 1)
		if result := handleQuickStart(`{}`, []byte(bad), `{}`); !strings.Contains(result, "tun.mtu") {
			t.Fatalf("unexpected startup error: %q", result)
		}
		if currentConfig != nil || isInit.Load() || isRunning || tunUp.Load() || handleStartListener() {
			t.Fatal("rejected MTU initialized or started a VPN")
		}
	})

	initJSON, err := json.Marshal(InitParams{HomeDir: t.TempDir(), Version: 1})
	if err != nil || !handleInitClash(string(initJSON)) {
		t.Fatalf("test core init failed: %v", err)
	}

	t.Run("explicit empty config initializes the core without a profile", func(t *testing.T) {
		if result := handleSetupConfig([]byte(`{"config":{}}`)); result != "" || currentConfig == nil {
			t.Fatalf("no-profile setup failed: %q", result)
		}
	})

	if result := handleSetupConfig([]byte(workingSetup)); result != "" {
		t.Fatal(result)
	}
	beforeStart := healthCheckStopCh
	if !handleStartListener() {
		t.Fatal("confirmed profile could not start")
	}
	select {
	case <-beforeStart:
	case <-time.After(time.Second):
		t.Fatal("listener startup did not refresh the health-check forwarder")
	}
	healthCheckChMu.Lock()
	live := healthCheckStopCh
	healthCheckChMu.Unlock()
	active := currentConfig
	activeRoutes := currentAndroidRoutes
	activeRouteRevision := androidRouteRevision
	if !activeRoutes.IPv4 || activeRoutes.IPv6 || len(activeRoutes.RouteAddress) != 9 || activeRoutes.MTU != 1400 {
		t.Fatalf("unexpected committed Android route plan: %+v", activeRoutes)
	}
	activeDNS := resolver.DefaultResolver()
	if activeDNS == nil {
		t.Fatal("working setup did not install a resolver")
	}
	proxy := tunnel.Proxies()["working"]
	rules := tunnel.Rules()
	if len(rules) != 1 {
		t.Fatalf("working config has %d rules, want 1", len(rules))
	}
	rule := rules[0]
	selection := proxy.Adapter().(*outboundgroup.Selector)
	assertWorking := func(t *testing.T) {
		t.Helper()
		liveRules := tunnel.Rules()
		if !isRunning || currentConfig != active || tunnel.Proxies()["working"] != proxy ||
			len(liveRules) != 1 || liveRules[0] != rule || selection.Now() != "REJECT" {
			t.Fatal("rejected profile changed the live executor")
		}
		if !reflect.DeepEqual(active.General.Tun.IncludePackage, []string{"working.app"}) ||
			!reflect.DeepEqual(active.General.Tun.ExcludePackage, []string{"excluded.app"}) ||
			!active.DNS.Enable || resolver.DefaultResolver() != activeDNS {
			t.Fatal("rejected profile changed package or DNS options")
		}
		if androidRouteRevision != activeRouteRevision || !reflect.DeepEqual(currentAndroidRoutes, activeRoutes) {
			t.Fatal("rejected profile changed the Android route plan")
		}
		if currentTestURL != "https://working.example/generate_204" ||
			minHealthCheckInterval != 5*time.Minute || healthCheckStopCh != live {
			t.Fatal("rejected profile changed setup side effects")
		}
		if general := executor.GetGeneral(); general.Mode != tunnel.Rule || general.Interface != "" {
			t.Fatal("Mihomo did not restore the temporary general settings")
		}
	}

	t.Run("malformed envelope leaves the live executor intact", func(t *testing.T) {
		for _, payload := range []string{`{"config":`, `null`, `{}`, `{"config":null}`, `{"config":[]}`, `{"config":{}} trailing`} {
			if result := handleSetupConfig([]byte(payload)); result == "" {
				t.Fatalf("accepted %q", payload)
			}
			assertWorking(t)
		}
	})

	t.Run("semantic error leaves the live executor intact", func(t *testing.T) {
		if result := handleSetupConfig([]byte(rejectedSetup)); !strings.Contains(result, "NameServer cannot be empty") {
			t.Fatalf("unexpected setup error: %q", result)
		}
		assertWorking(t)
	})

	t.Run("Android route validation rejects candidates before applying them", func(t *testing.T) {
		for _, test := range []struct{ exclusion, errorText string }{
			{"fe80::1%wlan0/64", "zone"},
			{"::ffff:10.0.0.1/128", "unsupported Android VPN prefix"},
			{"172.19.0.0/30", "172.19.0.0/30 blocks IPv4 internal DNS (172.19.0.2)"},
		} {
			bad := strings.Replace(workingSetup, "10.1.0.0/16", test.exclusion, 1)
			if result := handleSetupConfig([]byte(bad)); !strings.Contains(result, test.errorText) {
				t.Fatalf("unexpected error for %q: %q", test.exclusion, result)
			}
			assertWorking(t)
		}
	})

	t.Run("invalid Android TUN parameters leave the live executor intact", func(t *testing.T) {
		for _, tc := range []struct{ field, errorText string }{
			{`"mtu": 65536`, "tun.mtu"},
			{`"mtu": -1`, "mtu"},
			{`"mtu": 1400.5`, "mtu"},
			{`"congestion-controller":"cubic"`, "tun.congestion-controller"},
			{`"dns-hijack":["invalid:53"]`, "tun.dns-hijack entry 1"},
		} {
			bad := strings.Replace(workingSetup, `"mtu":1400`, tc.field, 1)
			if result := handleSetupConfig([]byte(bad)); !strings.Contains(result, tc.errorText) {
				t.Fatalf("unexpected error for %s: %q", tc.field, result)
			}
			assertWorking(t)
		}
	})

	t.Run("quick start rejects candidate without publishing saved VPN settings", func(t *testing.T) {
		if result := handleQuickStart(`{}`, []byte(rejectedSetup),
			`{"vpn-props":{"accessControl":{"enable":true,"rejectList":["wrong.app"]}}}`); result == "" {
			t.Fatal("invalid quick start succeeded")
		}
		if !reflect.DeepEqual(*state.CurrentState, oldState) {
			t.Fatal("rejected quick start changed VPN options")
		}
		assertWorking(t)
	})

	t.Run("incremental config still applies after a rejection", func(t *testing.T) {
		if result := handleUpdateConfig([]byte(`{"unified-delay":true,"ntp":{"enable":true,"write-to-system":true}}`)); result != "" {
			t.Fatal(result)
		}
		if currentConfig != active || !active.General.UnifiedDelay || !executor.GetGeneral().UnifiedDelay {
			t.Fatal("incremental update did not apply to the working config")
		}
		if active.NTP.Enable || active.NTP.WriteToSystem != (runtime.GOOS != "android") {
			t.Fatalf("incremental update changed the full setup's NTP options: %+v", active.NTP)
		}
	})

	t.Run("valid setup replaces the previous config after rejection", func(t *testing.T) {
		next := strings.ReplaceAll(workingSetup, "working", "replacement")
		if result := handleSetupConfig([]byte(next)); result != "" {
			t.Fatal(result)
		}
		if currentConfig == active || tunnel.Proxies()["replacement"] == nil ||
			tunnel.Proxies()["working"] != nil || currentConfig.General.Tun.IncludePackage[0] != "replacement.app" {
			t.Fatal("valid replacement was not applied")
		}
	})

	t.Run("saved setup replays without reopening the profile YAML", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "profile.yaml")
		if err := os.WriteFile(path, []byte("tun:\n  include-package: [working.app]\n"), 0600); err != nil {
			t.Fatal(err)
		}
		if _, err := handleGetConfig(path); err != nil {
			t.Fatalf("working profile fixture: %v", err)
		}
		if err := os.WriteFile(path, []byte("tun: ["), 0600); err != nil {
			t.Fatal(err)
		}
		if _, err := handleGetConfig(path); err == nil {
			t.Fatal("expected profile file to be unreadable")
		}
		handleShutdown()
		if result := handleQuickStart(string(initJSON), []byte(workingSetup),
			`{"current-profile-name":"working","vpn-props":{"accessControl":{"enable":true}}}`); result != "" {
			t.Fatalf("confirmed setup cannot replay: %s", result)
		}
		if !reflect.DeepEqual(currentAndroidRoutes, activeRoutes) ||
			state.CurrentState.CurrentProfileName != "working" ||
			currentConfig.General.Tun.IncludePackage[0] != "working.app" ||
			tunnel.Proxies()["working"] == nil {
			t.Fatal("quick start failed to restore the confirmed snapshot")
		}
	})
}
