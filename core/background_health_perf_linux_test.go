//go:build perf_diagnostics

package main

import (
	"fmt"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
)

type backgroundFixture struct {
	checks   atomic.Int64
	fetches  atomic.Int64
	revision atomic.Int64
	params   *SetupParams
}

func newBackgroundFixture(t *testing.T, lazy bool, interval int, kind string) *backgroundFixture {
	t.Helper()
	fixture := &backgroundFixture{}
	home := perfInit(t)
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/feed":
			fixture.fetches.Add(1)
			fmt.Fprintf(w, `{"proxies":[{"name":"A","type":"direct"},{"name":"B%d","type":"direct"}]}`, fixture.revision.Load())
		case "/generate_204":
			fixture.checks.Add(1)
			w.WriteHeader(http.StatusNoContent)
		default:
			http.NotFound(w, r)
		}
	}))
	t.Cleanup(server.Close)
	raw := config.DefaultRawConfig()
	raw.LogLevel = log.ERROR
	raw.ProxyProvider = map[string]map[string]any{"lte": {
		"type": "http", "url": server.URL + "/feed", "path": filepath.Join(home, "lte.yaml"),
		"interval": 3600, "proxy": "DIRECT", "health-check": map[string]any{
			"enable": true, "url": server.URL + "/generate_204", "interval": interval,
			"timeout": 2000, "lazy": lazy, "expected-status": "204",
		},
	}}
	raw.ProxyGroup = []map[string]any{
		{"name": "Auto", "type": kind, "use": []string{"lte"}},
		{"name": "Nested", "type": "select", "proxies": []string{"Auto", "DIRECT"}},
	}
	raw.Rule = []string{"MATCH,Nested"}
	fixture.params = &SetupParams{Config: raw, ProfileID: "background-perf"}
	// Model the Android flags only. There is no actual VPN or TUN in this test.
	tunUp.Store(true)
	t.Cleanup(func() { tunUp.Store(false) })
	return fixture
}

func (f *backgroundFixture) awaitChecks(t *testing.T, label string, count int64) {
	t.Helper()
	deadline := time.Now().Add(4 * time.Second)
	for f.checks.Load() < count && time.Now().Before(deadline) {
		time.Sleep(10 * time.Millisecond)
	}
	f.report(t, label, count)
}

func (f *backgroundFixture) report(t *testing.T, label string, expected int64) {
	t.Helper()
	got := f.checks.Load()
	t.Logf("phase=%s checks_total=%d feed_fetches_total=%d", label, got, f.fetches.Load())
	if got != expected {
		t.Fatalf("expected %d checks, got %d", expected, got)
	}
}

func TestPerfBackgroundLTETransitions(t *testing.T) {
	f := newBackgroundFixture(t, false, 120, "fallback")
	handleSetUiActive(false)
	handleSetScreenActive(false)
	if err := setupConfig(f.params); err != nil {
		t.Fatal(err)
	}
	f.awaitChecks(t, "initial", 2)

	// After native batch coalescing has expired, a fresh screen transition
	// and a cache replay must still avoid extra HTTP probes.
	time.Sleep(1200 * time.Millisecond)
	handleSetScreenActive(true)
	handleSetUiActive(true)
	handleSetUiActive(true) // Registration/replay may be repeated.
	time.Sleep(150 * time.Millisecond)
	f.report(t, "wake-fresh-ui-replayed-twice", 2)

	handleSetUiActive(false)
	handleSetScreenActive(false)
	lastProviderTouchNs.Store(time.Now().Add(-time.Hour).UnixNano())
	handleSetScreenActive(true)
	f.awaitChecks(t, "wake-simulated-stale-touch", 4)
	handleSetScreenActive(true)
	time.Sleep(150 * time.Millisecond)
	f.report(t, "duplicate-screen-on", 4)

	handleSetScreenActive(false)
	f.revision.Add(1)
	if err := tunnel.Providers()["lte"].Update(); err != nil {
		t.Fatal(err)
	}
	f.awaitChecks(t, "provider-replaced-screen-off", 6)
	if err := setupConfig(f.params); err != nil {
		t.Fatal(err)
	}
	f.awaitChecks(t, "profile-reapplied", 8)
}

func TestPerfBackgroundLazyProvider(t *testing.T) {
	// This shorter ticker is used only to verify routing-provider behaviour.
	f := newBackgroundFixture(t, true, 2, "url-test")
	handleSetUiActive(false)
	handleSetScreenActive(false)
	if err := setupConfig(f.params); err != nil {
		t.Fatal(err)
	}
	f.awaitChecks(t, "initial-lazy", 2)
	time.Sleep(2200 * time.Millisecond)
	f.report(t, "native-tick-without-touch", 2)
	tunnel.Providers()["lte"].Touch()
	f.awaitChecks(t, "native-tick-after-touch", 4)
}
