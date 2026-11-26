package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

type pickFixture struct {
	url    string
	status atomic.Int32
	delay  atomic.Int64
}

func newPickFixture(t *testing.T) *pickFixture {
	t.Helper()
	f := &pickFixture{}
	s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		time.Sleep(time.Duration(f.delay.Load()))
		w.WriteHeader(int(f.status.Load()))
	}))
	t.Cleanup(s.Close)
	f.status.Store(http.StatusNoContent)
	f.url = s.URL
	return f
}

func (f *pickFixture) params(groupType string) *SetupParams {
	raw := config.DefaultRawConfig()
	raw.Proxy = []map[string]any{
		{"name": "A", "type": "direct"},
		{"name": "B", "type": "direct"},
		{"name": "C", "type": "direct"},
	}
	raw.ProxyGroup = []map[string]any{
		{"name": "Auto", "type": groupType, "proxies": []string{"A", "B", "C"}, "url": f.url, "expected-status": "204"},
	}
	return &SetupParams{Config: raw, ProfileID: "profile-1"}
}

func (f *pickFixture) probe(t *testing.T, candidate *config.Config, name string, status int, delay time.Duration) {
	t.Helper()
	f.status.Store(int32(status))
	f.delay.Store(int64(delay))
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	check := automaticGroupOf(candidate.Proxies["Auto"]).AutomaticTest()
	if _, err := candidate.Proxies[name].URLTest(ctx, check.URL, check.Expected); err != nil {
		t.Fatal(err)
	}
}

func parsePickFixture(t *testing.T, params *SetupParams) *config.Config {
	t.Helper()
	runLock.Lock()
	defer runLock.Unlock()
	candidate, err := parseSetupConfig(params, false)
	if err != nil {
		t.Fatal(err)
	}
	return candidate
}

func publishPickFixture(t *testing.T, params *SetupParams, candidate *config.Config) {
	t.Helper()
	runLock.Lock()
	proxies, providers := tunnel.Proxies(), tunnel.Providers()
	oldConfig, oldProfile := currentConfig, currentPickProfile
	tunnel.UpdateProxies(candidate.Proxies, candidate.Providers)
	currentConfig, currentPickProfile = candidate, profileForPicks(params)
	runLock.Unlock()
	t.Cleanup(func() {
		runLock.Lock()
		defer runLock.Unlock()
		tunnel.UpdateProxies(proxies, providers)
		currentConfig, currentPickProfile = oldConfig, oldProfile
	})
}

func preparePickFixture(t *testing.T, params *SetupParams) *config.Config {
	t.Helper()
	candidate := parsePickFixture(t, params)
	runLock.Lock()
	_, restoreProviderPicks := prepareAutomaticPicks(params, candidate)
	if restoreProviderPicks != nil {
		restoreProviderPicks()
	}
	runLock.Unlock()
	return candidate
}

func expectPick(t *testing.T, candidate *config.Config, expected string) {
	t.Helper()
	if actual := automaticGroupOf(candidate.Proxies["Auto"]).Now(); actual != expected {
		t.Fatalf("current proxy = %q, want %q", actual, expected)
	}
}

func (f *pickFixture) previous(t *testing.T, groupType string, healthy bool) *config.Config {
	t.Helper()
	params := f.params(groupType)
	candidate := parsePickFixture(t, params)
	f.probe(t, candidate, "A", http.StatusServiceUnavailable, 0)
	if healthy {
		f.probe(t, candidate, "B", http.StatusNoContent, 10*time.Millisecond)
	}
	expectPick(t, candidate, "B")
	publishPickFixture(t, params, candidate)
	return candidate
}

func TestHeldURLTestUntilAllMembersChecked(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "url-test", true)
	params := f.params("url-test")
	next := preparePickFixture(t, params)
	expectPick(t, next, "B")
	data, err := json.Marshal(next.Proxies["Auto"])
	var public struct{ Now, Fixed string }
	if err != nil || json.Unmarshal(data, &public) != nil || public.Now != "B" || public.Fixed != "" || len(params.SelectedMap) != 0 {
		t.Fatalf("held choice leaked into public or saved manual selection: %s", data)
	}
	f.probe(t, next, "A", http.StatusNoContent, 0)
	f.probe(t, next, "B", http.StatusNoContent, 40*time.Millisecond)
	expectPick(t, next, "B")
	f.probe(t, next, "C", http.StatusNoContent, 30*time.Millisecond)
	expectPick(t, next, "A")
}

func TestHeldFallbackUntilPrecedingMembersChecked(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	next := preparePickFixture(t, f.params("fallback"))
	f.probe(t, next, "B", http.StatusNoContent, 0)
	expectPick(t, next, "B")
	f.probe(t, next, "A", http.StatusNoContent, 0)
	expectPick(t, next, "A") // C has not run and cannot affect the earlier pick.
}

func TestHeldFallbackReleasesOnFreshFailure(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	next := preparePickFixture(t, f.params("fallback"))
	f.probe(t, next, "B", http.StatusServiceUnavailable, 0)
	expectPick(t, next, "A")
}

func TestHeldPickRejectsUnverifiedPreviousProxy(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", false)
	expectPick(t, preparePickFixture(t, f.params("fallback")), "A")
}

func TestHeldPickCompatibility(t *testing.T) {
	for _, tc := range []struct {
		name   string
		change func(*SetupParams)
	}{
		{"different profile", func(p *SetupParams) { p.ProfileID = "profile-2" }},
		{"legacy profile", func(p *SetupParams) { p.ProfileID = "" }},
		{"different test URL", func(p *SetupParams) { p.Config.ProxyGroup[0]["url"] = "http://127.0.0.1:1/other" }},
		{"different expected status", func(p *SetupParams) { p.Config.ProxyGroup[0]["expected-status"] = "200" }},
		{"different type", func(p *SetupParams) { p.Config.ProxyGroup[0]["type"] = "url-test" }},
		{"removed proxy", func(p *SetupParams) { p.Config.ProxyGroup[0]["proxies"] = []string{"A", "C"} }},
		{"changed endpoint", func(p *SetupParams) {
			p.Config.Proxy[1] = map[string]any{"name": "B", "type": "socks5", "server": "127.0.0.1", "port": 1}
		}},
		{"explicit manual pin", func(p *SetupParams) { p.SelectedMap = map[string]string{"Auto": "A"} }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			f := newPickFixture(t)
			f.previous(t, "fallback", true)
			params := f.params("fallback")
			tc.change(params)
			expectPick(t, preparePickFixture(t, params), "A")
		})
	}
}

func TestHeldPickManualSelectionAndReset(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "url-test", true)
	next := preparePickFixture(t, f.params("url-test"))
	expectPick(t, next, "B")
	group := next.Proxies["Auto"].Adapter().(interface {
		Set(string) error
		ForceSet(string)
	})
	if err := group.Set("C"); err != nil {
		t.Fatal(err)
	}
	expectPick(t, next, "C")
	group.ForceSet("")
	expectPick(t, next, "A")
}

func TestHeldPickExpiryReapplyAndShutdown(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	params := f.params("fallback")
	next := preparePickFixture(t, params)
	expectPick(t, next, "B")
	publishPickFixture(t, params, next)

	// A second reload cannot renew a hold using untested objects or let
	// the old group's eventual expiry mutate the replacement.
	newer := preparePickFixture(t, params)
	expectPick(t, newer, "A")
	group := automaticGroupOf(next.Proxies["Auto"])
	group.HoldAutomaticPick(next.Proxies["B"], time.Now().Add(-time.Second))
	expectPick(t, next, "A")
	expectPick(t, newer, "A")

	group.HoldAutomaticPick(next.Proxies["B"], time.Now().Add(time.Minute))
	expectPick(t, next, "B")
	handleShutdown()
	expectPick(t, next, "A")
}

func TestHeldPickSurvivesRejectedConfig(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	p := f.params("fallback")
	next := preparePickFixture(t, p)
	publishPickFixture(t, p, next)
	if err := handleSetupConfig([]byte(`{"profile-id":"profile-2","config":{"proxies":[{"name":"bad","type":"invalid-type"}]}}`)); err == "" {
		t.Fatal("invalid candidate was accepted")
	}
	if currentConfig != next || currentPickProfile.id != p.ProfileID {
		t.Fatal("rejected config replaced the live profile")
	}
	expectPick(t, next, "B")
}

func TestHeldPickNestedGroup(t *testing.T) {
	f := newPickFixture(t)
	params := f.params("fallback")
	params.Config.ProxyGroup = append(params.Config.ProxyGroup, map[string]any{
		"name": "Outer", "type": "fallback", "proxies": []string{"Auto", "C"}, "url": f.url,
	})
	previous := parsePickFixture(t, params)
	f.probe(t, previous, "A", http.StatusServiceUnavailable, 0)
	f.probe(t, previous, "B", http.StatusNoContent, 0)
	publishPickFixture(t, params, previous)
	next := preparePickFixture(t, params)
	group := automaticGroupOf(next.Proxies["Outer"])
	if group.Now() != "Auto" || group.Proxies()[0].Unwrap(nil, false).Name() != "B" {
		t.Fatal("outer group did not see the inner group's held leaf")
	}
}

func TestHeldPickConcurrentApplyChooseAndList(t *testing.T) {
	f := newPickFixture(t)
	apply := func(stale string) error {
		params := f.params("url-test")
		params.SelectedMap = map[string]string{"Auto": stale}
		return setupConfig(params)
	}
	if err := apply(""); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { handleShutdown() })
	var wg sync.WaitGroup
	wg.Add(3)
	go func() {
		defer wg.Done()
		for i := 0; i < 12; i++ {
			if err := apply("A"); err != nil {
				t.Error(err)
			}
		}
	}()
	go func() {
		defer wg.Done()
		for i := 0; i < 12; i++ {
			done := make(chan string, 1)
			handleChangeProxy(`{"group-name":"Auto","proxy-name":"C"}`, func(err string) { done <- err })
			if err := <-done; err != "" {
				t.Error(err)
			}
		}
	}()
	go func() {
		defer wg.Done()
		for i := 0; i < 24; i++ {
			handleGetProxies()
			if proxy := tunnel.Proxies()["Auto"]; proxy != nil {
				// Simulate traffic using the group without runLock.
				_ = proxy.Unwrap(nil, true)
				_, _ = json.Marshal(proxy)
			}
		}
	}()
	wg.Wait()
	if err := apply("A"); err != nil {
		t.Fatal(err)
	}
	expectPick(t, currentConfig, "C")
	done := make(chan string, 1)
	handleChangeProxy(`{"group-name":"Auto","proxy-name":""}`, func(err string) { done <- err })
	if err := <-done; err != "" {
		t.Fatal(err)
	}
	if err := apply("C"); err != nil {
		t.Fatal(err)
	}
	if fixed, _ := automaticGroupOf(currentConfig.Proxies["Auto"]).AutomaticSelection(); fixed != "" {
		t.Fatalf("live reset was overwritten: %q", fixed)
	}
}

func TestHeldPickQuickStartUsesOnlyLiveHistory(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	home := C.Path.HomeDir()
	t.Cleanup(func() {
		handleShutdown()
		C.SetHomeDir(home)
	})
	init, err := json.Marshal(InitParams{HomeDir: t.TempDir(), Version: 1})
	if err != nil {
		t.Fatal(err)
	}
	snapshot, err := json.Marshal(f.params("fallback"))
	if err != nil {
		t.Fatal(err)
	}
	f.delay.Store(int64(250 * time.Millisecond))
	isInit.Store(true)
	if failure := handleQuickStart(string(init), snapshot, "{}"); failure != "" {
		t.Fatal(failure)
	}
	expectPick(t, currentConfig, "B")

	handleShutdown()
	if failure := handleQuickStart(string(init), snapshot, "{}"); failure != "" {
		t.Fatal(failure)
	}
	expectPick(t, currentConfig, "A")
}

func TestHeldPickProfileIDRoundTrip(t *testing.T) {
	data, err := json.Marshal(newPickFixture(t).params("fallback"))
	if err != nil {
		t.Fatal(err)
	}
	params, err := decodeSetupParams(data)
	if err != nil || params.ProfileID != "profile-1" {
		t.Fatalf("saved profile ID not preserved: %v, %v", params, err)
	}
	legacy, err := decodeSetupParams([]byte(`{"config":{}}`))
	if err != nil || legacy.ProfileID != "" {
		t.Fatalf("legacy snapshot rejected: %v, %v", legacy, err)
	}
}
