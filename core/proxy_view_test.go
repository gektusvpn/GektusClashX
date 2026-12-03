package main

import (
	"encoding/json"
	"net/http"
	"reflect"
	"sync"
	"testing"
	"time"

	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

func decodeProxyViews(t *testing.T, views any) map[string]map[string]any {
	t.Helper()
	data, err := json.Marshal(views)
	if err != nil {
		t.Fatal(err)
	}
	var decoded map[string]map[string]any
	if err := json.Unmarshal(data, &decoded); err != nil {
		t.Fatal(err)
	}
	return decoded
}

func TestProxyViewsMatchLegacyUIFields(t *testing.T) {
	geoHome(t)
	f := newPickFixture(t)
	params := f.params("url-test")
	const unicode = "Łódź 🌍 \"A\"\\B"
	params.Config.Proxy[0]["name"] = unicode
	params.Config.Proxy[0]["serverDescription"] = "регион \"Б\" 🚉"
	params.Config.ProxyGroup[0]["proxies"] = []string{"B", unicode, "C"}
	for _, kind := range []string{"select", "fallback", "load-balance"} {
		params.Config.ProxyGroup = append(params.Config.ProxyGroup, map[string]any{
			"name": kind, "type": kind, "proxies": []string{"Auto", unicode, "C"},
			"url": f.url, "icon": "example.svg", "hidden": true,
		})
	}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	f.probe(t, currentConfig, unicode, http.StatusNoContent, 0)
	f.probe(t, currentConfig, "C", http.StatusServiceUnavailable, 0)

	views := decodeProxyViews(t, handleGetProxies())
	for name, proxy := range proxiesWithProviders() {
		data, err := proxy.MarshalJSON()
		if err != nil {
			t.Fatal(err)
		}
		var old map[string]any
		if err := json.Unmarshal(data, &old); err != nil {
			t.Fatal(err)
		}
		item := views[name]
		for _, key := range []string{"name", "type", "all", "now", "hidden", "icon", "testUrl", "expectedStatus", "emptyFallback", "fixed"} {
			want := old[key]
			if key == "fixed" && proxy.Type() == C.Selector {
				want = proxy.Adapter().(interface{ Selected() string }).Selected()
			}
			if !reflect.DeepEqual(item[key], want) {
				t.Errorf("%s field %s = %v, want %v", name, key, item[key], want)
			}
		}
		if _, hasHistory := item["history"]; hasHistory {
			t.Errorf("%s exposed the unused history in app IPC", name)
		}
	}
	if views[unicode]["serverDescription"] != params.Config.Proxy[0]["serverDescription"] ||
		views["B"]["serverDescription"] != nil {
		t.Fatal("description or missing description changed")
	}
	if !reflect.DeepEqual(views["Auto"]["all"], []any{"B", unicode, "C"}) {
		t.Fatalf("member order changed: %v", views["Auto"]["all"])
	}
}

func TestProxyViewsReportHeldAndManualSelections(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("url-test")
	_, _, _ = f.previous(t, params)
	releaseA, releaseB := f.a.block(t), f.b.block(t)
	_, _ = applyProviderPickFixture(t, params)

	snapshot := handleGetProxies()
	first := decodeProxyViews(t, snapshot)
	if first["Auto"]["now"] != "B" || first["Auto"]["fixed"] != "" || first["B"]["provider-name"] != "lte" {
		t.Fatalf("invalid held snapshot: %v", first["Auto"])
	}

	legacySelect := func(name string) {
		t.Helper()
		data, _ := json.Marshal(map[string]string{"group-name": "Auto", "proxy-name": name})
		done := make(chan string, 1)
		handleChangeProxy(string(data), func(err string) { done <- err })
		if err := <-done; err != "" {
			t.Fatal(err)
		}
	}
	legacySelect("B")
	if got := decodeProxyViews(t, handleGetProxies())["Auto"]["fixed"]; got != "B" {
		t.Fatalf("missing manual pin: %v", got)
	}
	legacySelect("")
	if got := decodeProxyViews(t, handleGetProxies())["Auto"]["fixed"]; got != "" {
		t.Fatalf("missing automatic mode: %v", got)
	}
	releaseA()
	releaseB()

	changed := f.c.config("C")
	f.feed.set(changed, f.a.config("A"))
	if err := tunnel.Providers()["lte"].Update(); err != nil {
		t.Fatal(err)
	}
	fresh := decodeProxyViews(t, handleGetProxies())
	if fresh["B"] != nil || fresh["C"]["provider-name"] != "lte" ||
		!reflect.DeepEqual(fresh["Auto"]["all"], []any{"C", "A"}) {
		t.Fatalf("stale provider view: %v", fresh["Auto"])
	}
	handleShutdown()
	if again := decodeProxyViews(t, snapshot); !reflect.DeepEqual(first, again) {
		t.Fatal("response retained mutable data from a live group or provider")
	}
}

func TestProxyViewsConcurrentProviderRefreshAndHealth(t *testing.T) {
	f := newProviderPickFixture(t)
	cfg, _, _ := f.previous(t, f.params("url-test"))
	provider := cfg.Providers["lte"]

	var wg sync.WaitGroup
	wg.Add(2)
	go func() {
		defer wg.Done()
		for i := 0; i < 8; i++ {
			f.feed.set(f.b.config("B"), f.c.config("C"))
			if err := provider.Update(); err != nil {
				t.Error(err)
			}
			f.feed.set(f.a.config("A"), f.b.config("B"))
			if err := provider.Update(); err != nil {
				t.Error(err)
			}
		}
	}()
	go func() {
		defer wg.Done()
		for i := 0; i < 8; i++ {
			provider.HealthCheck()
		}
	}()
	for i := 0; i < 50; i++ {
		views := decodeProxyViews(t, handleGetProxies())
		if views["Auto"]["type"] != "URLTest" || views["Auto"]["name"] != "Auto" {
			t.Errorf("invalid group in snapshot: %v", views["Auto"])
		}
		time.Sleep(time.Millisecond)
	}
	wg.Wait()
}
