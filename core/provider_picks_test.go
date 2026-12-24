package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strconv"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/common/utils"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
)

// The local HTTP proxy answers CONNECT and then a single health-check HEAD.
// Each member's availability and completion can be controlled independently.
type providerPickNode struct {
	server *httptest.Server
	status atomic.Int32
	gate   atomic.Pointer[chan struct{}]
}

func newProviderPickNode(t *testing.T, status int) *providerPickNode {
	t.Helper()
	node := &providerPickNode{}
	node.status.Store(int32(status))
	node.server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect {
			w.WriteHeader(http.StatusBadRequest)
			return
		}
		conn, rw, err := w.(http.Hijacker).Hijack()
		if err != nil {
			return
		}
		defer conn.Close()
		_ = conn.SetDeadline(time.Now().Add(5 * time.Second))
		_, _ = rw.WriteString("HTTP/1.1 200 Connection Established\r\n\r\n")
		_ = rw.Flush()
		if _, err := http.ReadRequest(bufio.NewReader(rw)); err != nil {
			return
		}
		if gate := node.gate.Load(); gate != nil {
			<-*gate
		}
		time.Sleep(2 * time.Millisecond)
		status := int(node.status.Load())
		_, _ = fmt.Fprintf(rw, "HTTP/1.1 %d %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n", status, http.StatusText(status))
		_ = rw.Flush()
	}))
	t.Cleanup(node.server.Close)
	return node
}

func (n *providerPickNode) config(name string) map[string]any {
	u, _ := url.Parse(n.server.URL)
	port, _ := strconv.Atoi(u.Port())
	return map[string]any{"name": name, "type": "http", "server": u.Hostname(), "port": port}
}

func (n *providerPickNode) block(t *testing.T) func() {
	t.Helper()
	gate := make(chan struct{})
	n.gate.Store(&gate)
	var once sync.Once
	release := func() {
		once.Do(func() {
			close(gate)
			n.gate.CompareAndSwap(&gate, nil)
		})
	}
	t.Cleanup(release)
	return release
}

type providerPickFeed struct {
	server   *httptest.Server
	content  atomic.Value
	requests atomic.Int32
}

func newProviderPickFeed(t *testing.T) *providerPickFeed {
	t.Helper()
	feed := &providerPickFeed{}
	feed.content.Store([]byte(nil))
	feed.server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		feed.requests.Add(1)
		_, _ = w.Write(feed.content.Load().([]byte))
	}))
	t.Cleanup(feed.server.Close)
	return feed
}

func (f *providerPickFeed) set(proxies ...map[string]any) {
	content, err := json.Marshal(map[string]any{"proxies": proxies})
	if err != nil {
		panic(err)
	}
	f.content.Store(content)
}

const providerPickURL = "http://127.0.0.1:9/generate_204"

func (f *providerPickFeed) definition(name string) map[string]any {
	return map[string]any{
		"type": "http", "url": f.server.URL, "path": "providers/" + name + ".yaml", "proxy": "DIRECT",
		"interval": 3600, "health-check": map[string]any{
			"enable": true, "url": providerPickURL, "expected-status": "204", "interval": 120, "lazy": false, "timeout": 2000,
		},
	}
}

type providerPickFixture struct {
	feed    *providerPickFeed
	a, b, c *providerPickNode
	home    string
}

func newProviderPickFixture(t *testing.T) *providerPickFixture {
	t.Helper()
	f := &providerPickFixture{
		feed: newProviderPickFeed(t), home: t.TempDir(),
		a: newProviderPickNode(t, http.StatusServiceUnavailable),
		b: newProviderPickNode(t, http.StatusNoContent),
		c: newProviderPickNode(t, http.StatusNoContent),
	}
	f.feed.set(f.a.config("A"), f.b.config("B"))
	oldHome := C.Path.HomeDir()
	C.SetHomeDir(f.home)
	t.Cleanup(func() {
		handleShutdown()
		C.SetHomeDir(oldHome)
	})
	return f
}

func (f *providerPickFixture) params(groupType string) *SetupParams {
	raw := config.DefaultRawConfig()
	raw.ProxyProvider = map[string]map[string]any{"lte": f.feed.definition("lte")}
	// No explicit group URL or status: Mihomo inherits the first provider
	// URL; its native check retains the provider's expected status 204.
	raw.ProxyGroup = []map[string]any{{"name": "Auto", "type": groupType, "use": []string{"lte"}}}
	return &SetupParams{Config: raw, ProfileID: "provider-profile"}
}

func applyProviderPickFixture(t *testing.T, params *SetupParams) (*config.Config, automaticGroup) {
	t.Helper()
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	cfg := currentConfig
	for _, source := range cfg.Providers {
		if p, ok := source.(interface{ Close() error }); ok {
			t.Cleanup(func() { _ = p.Close() })
		}
	}
	return cfg, automaticGroupOf(cfg.Proxies["Auto"])
}

func waitProviderPickProbe(t *testing.T, group automaticGroup, name string, healthy bool) {
	t.Helper()
	member := memberNamed(group.Proxies(), name)
	if member == nil {
		t.Fatalf("missing fixture member %s", name)
	}
	waitProviderMemberProbe(t, group, member, healthy)
}

func waitProviderMemberProbe(t *testing.T, group automaticGroup, member C.Proxy, healthy bool) {
	t.Helper()
	check, ok := group.AutomaticMemberTest(member)
	if !ok {
		t.Fatal("no native member check")
	}
	result := member.(interface {
		HealthCheckResult(string, utils.IntRanges[uint16]) (bool, bool)
	})
	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		checked, alive := result.HealthCheckResult(check.URL, check.Expected)
		if checked && alive == healthy {
			return
		}
		time.Sleep(time.Millisecond)
	}
	t.Fatalf("native check for %s did not report healthy=%t", member.Name(), healthy)
}

func (f *providerPickFixture) previous(t *testing.T, params *SetupParams) (*config.Config, automaticGroup, C.Proxy) {
	t.Helper()
	cfg, group := applyProviderPickFixture(t, params)
	waitProviderPickProbe(t, group, "A", false)
	waitProviderPickProbe(t, group, "B", true)
	proxy := group.AutomaticProxy()
	if proxy.Name() != "B" {
		t.Fatalf("previous choice = %s", proxy.Name())
	}
	return cfg, group, proxy
}

func TestProviderHeldPicksFullApply(t *testing.T) {
	for _, kind := range []string{"url-test", "fallback"} {
		t.Run(kind, func(t *testing.T) {
			f := newProviderPickFixture(t)
			_, _, old := f.previous(t, f.params(kind))
			releaseA, releaseB := f.a.block(t), f.b.block(t)
			_, group := applyProviderPickFixture(t, f.params(kind))
			picked := group.AutomaticProxy()
			if picked == old || picked.Name() != "B" || picked.ProxyInfo().ProviderName != "lte" {
				t.Fatal("new provider instance did not retain the previously healthy member")
			}
			if fixed, _ := group.AutomaticSelection(); fixed != "" {
				t.Fatal("technical hold became a manual pin")
			}
			releaseA()
			releaseB()
		})
	}
}

func TestProviderHeldPicksIndependentUpdate(t *testing.T) {
	for _, kind := range []string{"url-test", "fallback"} {
		t.Run(kind, func(t *testing.T) {
			f := newProviderPickFixture(t)
			cfg, group, old := f.previous(t, f.params(kind))
			p := cfg.Providers["lte"]
			version := p.Version()
			if err := p.Update(); err != nil {
				t.Fatal(err)
			}
			if p.Version() != version || group.AutomaticProxy() != old {
				t.Fatal("byte-identical update lost the existing instances or choice")
			}
			release := f.b.block(t)
			f.feed.set(f.c.config("C"), f.b.config("B"), f.a.config("A"))
			if err := p.Update(); err != nil {
				t.Fatal(err)
			}
			member := group.AutomaticProxy()
			if member == old || member.Name() != "B" || p.Version() == version {
				t.Fatal("provider replacement or reorder lost the working choice")
			}
			f.b.status.Store(http.StatusServiceUnavailable)
			release()
			waitProviderPickProbe(t, group, "B", false)
			waitProviderPickProbe(t, group, "C", true)
			if picked := group.Now(); picked != "C" {
				t.Fatalf("failed held node remained selected: %s", picked)
			}
		})
	}
}

func TestProviderHeldPicksRejectChangedMembers(t *testing.T) {
	for _, tc := range []struct {
		name   string
		change func(*providerPickFixture, *SetupParams)
	}{
		{"endpoint", func(f *providerPickFixture, _ *SetupParams) { f.feed.set(f.a.config("A"), f.c.config("B")) }},
		{"credentials", func(f *providerPickFixture, _ *SetupParams) {
			b := f.b.config("B")
			b["username"] = "fixture"
			b["password"] = "fixture-new"
			f.feed.set(f.a.config("A"), b)
		}},
		{"protocol", func(f *providerPickFixture, _ *SetupParams) {
			b := f.b.config("B")
			b["type"] = "socks5"
			f.feed.set(f.a.config("A"), b)
		}},
		{"removed", func(f *providerPickFixture, _ *SetupParams) { f.feed.set(f.a.config("A")) }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			f := newProviderPickFixture(t)
			params := f.params("url-test")
			cfg, group, _ := f.previous(t, params)
			f.a.block(t)
			f.b.block(t)
			f.c.block(t)
			tc.change(f, params)
			if err := cfg.Providers["lte"].Update(); err != nil {
				t.Fatal(err)
			}
			if now := group.Now(); now != "A" {
				t.Fatalf("held a changed or removed member: %s", now)
			}
		})
	}
}

func TestProviderHeldPicksRejectChangedPolicy(t *testing.T) {
	for _, tc := range []struct {
		name   string
		change func(*SetupParams)
	}{
		{"profile", func(p *SetupParams) { p.ProfileID = "other-profile" }},
		{"tfo", func(p *SetupParams) {
			p.Config.ProxyProvider["lte"]["override"] = map[string]any{"tfo": true}
		}},
		{"override", func(p *SetupParams) {
			p.Config.ProxyProvider["lte"]["override"] = map[string]any{
				"override-expr": []string{`.username = "fixture-override"`, `.password = "fixture-override"`},
			}
		}},
		{"health URL", func(p *SetupParams) {
			p.Config.ProxyProvider["lte"]["health-check"].(map[string]any)["url"] = providerPickURL + "/updated"
		}},
		{"group URL", func(p *SetupParams) { p.Config.ProxyGroup[0]["url"] = providerPickURL + "/group" }},
		{"expected status", func(p *SetupParams) {
			p.Config.ProxyProvider["lte"]["health-check"].(map[string]any)["expected-status"] = "200"
		}},
		{"group expected status", func(p *SetupParams) { p.Config.ProxyGroup[0]["expected-status"] = "200" }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			f := newProviderPickFixture(t)
			f.previous(t, f.params("fallback"))
			f.a.block(t)
			f.b.block(t)
			params := f.params("fallback")
			tc.change(params)
			_, group := applyProviderPickFixture(t, params)
			if now := group.Now(); now != "A" {
				t.Fatalf("carried selection across changed policy: %s", now)
			}
		})
	}
}

func TestProviderHeldPicksMixedGroupAndManualOverride(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("fallback")
	f.feed.set(f.b.config("B"))
	params.Config.Proxy = []map[string]any{f.a.config("A")}
	params.Config.ProxyGroup[0]["proxies"] = []string{"A"}
	params.Config.ProxyGroup[0]["expected-status"] = "204"
	f.previous(t, params)
	f.a.block(t)
	f.b.block(t)
	_, group := applyProviderPickFixture(t, params)
	if group.Now() != "B" {
		t.Fatal("mixed group did not retain the provider member")
	}
	group.(interface{ ForceSet(string) }).ForceSet("A")
	if group.Now() != "A" {
		t.Fatal("manual pin did not take priority")
	}
	group.(interface{ ForceSet(string) }).ForceSet("")
	if group.Now() != "A" {
		t.Fatal("returning to automatic resurrected a hold")
	}
}

func TestProviderHeldPicksDuplicateNames(t *testing.T) {
	f := newProviderPickFixture(t)
	other := newProviderPickFeed(t)
	other.set(f.b.config("B"))
	f.feed.set(f.b.config("B"))
	params := f.params("fallback")
	params.Config.ProxyGroup[0]["use"] = []string{"other", "lte"}
	params.Config.ProxyProvider["other"] = other.definition("other")
	params.Config.ProxyProvider["other"]["health-check"].(map[string]any)["expected-status"] = "200"
	cfg, group := applyProviderPickFixture(t, params)
	lte := cfg.Providers["lte"].Proxies()[0]
	otherMember := cfg.Providers["other"].Proxies()[0]
	waitProviderMemberProbe(t, group, lte, true)
	waitProviderMemberProbe(t, group, otherMember, false)
	if group.AutomaticProxy() != lte {
		t.Fatal("wrong original same-name member")
	}
	f.a.block(t)
	f.b.block(t)
	f.c.block(t)
	_, newGroup := applyProviderPickFixture(t, params)
	held := newGroup.AutomaticProxy()
	if held.ProxyInfo().ProviderName != "lte" {
		t.Fatal("held wrong same-name provider")
	}
	f.feed.set(f.c.config("C"))
	// The old provider has removed B. The matching name in 'other' cannot carry it.
	if err := currentConfig.Providers["lte"].Update(); err != nil {
		t.Fatal(err)
	}
	if outboundgroup.MatchingProviderPick(newGroup.Proxies(), held) != nil {
		t.Fatal("equal configuration from another provider matched the removed member")
	}
	if p := newGroup.AutomaticProxy(); p.Name() != "B" || p.ProxyInfo().ProviderName != "other" {
		t.Fatal("removed member survived provider update or wrong fallback order")
	}
}

func TestProviderHeldPicksExpiryAndQuickStart(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("fallback")
	f.previous(t, params)
	f.a.block(t)
	f.b.block(t)
	_, next := applyProviderPickFixture(t, params)
	if next.Now() != "B" {
		t.Fatal("expected a live hold")
	}
	next.HoldAutomaticPick(memberNamed(next.Proxies(), "B"), time.Now().Add(-time.Second))
	if next.Now() != "A" {
		t.Fatal("expired hold remained active")
	}
	next.HoldAutomaticPick(memberNamed(next.Proxies(), "B"), time.Now().Add(time.Minute))
	handleShutdown()
	if next.Now() != "A" {
		t.Fatal("shutdown retained the provider hold")
	}
	init, _ := json.Marshal(InitParams{HomeDir: f.home, Version: 1})
	saved, _ := json.Marshal(params)
	if err := handleQuickStart(string(init), saved, "{}"); err != "" {
		t.Fatal(err)
	}
	for _, source := range currentConfig.Providers {
		if p, ok := source.(interface{ Close() error }); ok {
			t.Cleanup(func() { _ = p.Close() })
		}
	}
	if automaticGroupOf(currentConfig.Proxies["Auto"]).Now() != "A" {
		t.Fatal("cold quickStart restored transient provider state")
	}
}

func TestProviderHeldPicksConcurrentCheckAndUpdate(t *testing.T) {
	f := newProviderPickFixture(t)
	cfg, group, _ := f.previous(t, f.params("url-test"))
	p := cfg.Providers["lte"]
	var wg sync.WaitGroup
	for _, worker := range []func(){
		func() {
			for i := 0; i < 8; i++ {
				p.HealthCheck()
			}
		},
		func() {
			for i := 0; i < 8; i++ {
				f.feed.set(f.a.config("A"), f.b.config("B"), f.c.config(fmt.Sprintf("C%d", i)))
				if err := p.Update(); err != nil {
					t.Error(err)
				}
			}
		},
		func() {
			for i := 0; i < 120; i++ {
				_ = group.AutomaticProxy()
				time.Sleep(time.Millisecond)
			}
		},
	} {
		wg.Add(1)
		go func(worker func()) { defer wg.Done(); worker() }(worker)
	}
	wg.Wait()
}

func TestLTEProviderUsesOnePreparedDownloadAndOfflineCache(t *testing.T) {
	f := newProviderPickFixture(t)
	if result := handleSetupConfig([]byte(workingSetup)); result != "" {
		t.Fatal(result)
	}
	_, _, old := f.previous(t, f.params("fallback"))
	if got := f.feed.requests.Load(); got != 1 {
		t.Fatalf("initial preparation downloaded LTE %d times", got)
	}
	releaseA, releaseB := f.a.block(t), f.b.block(t)
	cfg, group := applyProviderPickFixture(t, f.params("fallback"))
	if group.AutomaticProxy() == old || group.Now() != "B" || f.feed.requests.Load() != 1 {
		t.Fatal("full reload did not use the cache and hold the working LTE member")
	}
	releaseA()
	releaseB()
	f.feed.set(f.a.config("A"), f.b.config("B"), f.c.config("C"))
	if err := cfg.Providers["lte"].Update(); err != nil || f.feed.requests.Load() != 2 {
		t.Fatalf("native independent refresh failed: %v", err)
	}
	f.feed.server.Close()
	applyProviderPickFixture(t, f.params("fallback"))
	handleShutdown()
	request, err := json.Marshal(f.params("fallback"))
	if err != nil {
		t.Fatal(err)
	}
	start, err := json.Marshal(InitParams{HomeDir: f.home, Version: 1})
	if err != nil {
		t.Fatal(err)
	}
	if result := handleQuickStart(string(start), request, "{}"); result != "" {
		t.Fatal(result)
	}
	restored := currentConfig.Providers["lte"]
	if len(restored.Proxies()) != 3 || f.feed.requests.Load() != 2 {
		t.Fatal("offline QuickStart lost the file committed by independent refresh")
	}
}
