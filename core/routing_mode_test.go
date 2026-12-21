package main

import (
	"bufio"
	"io"
	"net"
	"testing"
	"time"

	"github.com/metacubex/mihomo/listener/inner"
	"github.com/metacubex/mihomo/tunnel"
)

func TestSelectorReloadRestoresName(t *testing.T) {
	geoHome(t)
	params := applySwitchFixture(t, "select", []map[string]any{localSwitchProxy(t, "A"), localSwitchProxy(t, "B"), localSwitchProxy(t, "C")}, []string{"A", "B", "C"})
	if !handleStartListener() {
		t.Fatal("not running")
	}
	if res := switchResult(t, switchRequest(t, "pin", "route", "B", false)); res.Status != "accepted" {
		t.Fatal(res)
	}
	params.SelectedMap = map[string]string{"route": "A"}
	for _, v := range []struct {
		members []string
		want    string
	}{{[]string{"B", "C", "A"}, "B"}, {[]string{"C", "A", "B"}, "B"}, {[]string{"C", "A"}, "C"}, {[]string{"A", "C", "B"}, "B"}} {
		for _, g := range params.Config.ProxyGroup {
			if g["name"] == "route" {
				g["proxies"] = v.members
			}
		}
		if err := setupConfig(params); err != nil {
			t.Fatal(err)
		}
		s := switchResult(t, proxySwitchRequest{Profile: "switch-test", Group: "route", Query: true})
		if s.Selected != "B" {
			t.Fatalf("lost preference: %+v", s)
		}
		if s.Current != v.want || !isRunning {
			t.Fatal(s)
		}
	}
}

func TestRoutingModeLiveConnections(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", []map[string]any{localSwitchProxy(t, "A"), localSwitchProxy(t, "B")}, []string{"A", "B"})
	if !handleStartListener() {
		t.Fatal("not running")
	}
	s := switchResult(t, proxySwitchRequest{Profile: "switch-test", Group: "GLOBAL", Query: true})
	if s.Current != "route" || s.Selected != "" {
		t.Fatalf("implicit global choice: %+v", s)
	}
	if res := switchResult(t, switchRequest(t, "pin-global", "GLOBAL", "B", false)); res.Status != "accepted" {
		t.Fatal(res)
	}
	dial := func() net.Conn {
		conn, err := inner.HandleTcp(tunnel.Tunnel, "192.0.2.12:443", "")
		if err != nil {
			t.Fatal(err)
		}
		_ = conn.SetDeadline(time.Now().Add(2 * time.Second))
		t.Cleanup(func() { _ = conn.Close() })
		return conn
	}
	check := func(conn net.Conn, description, want string) {
		if _, err := io.WriteString(conn, "ping\n"); err != nil {
			t.Fatal(err)
		}
		got, err := bufio.NewReader(conn).ReadString('\n')
		t.Logf("%s => %q", description, got)
		if err != nil || got != want+"\n" {
			t.Fatalf("expected %s, error %v", want, err)
		}
	}
	old := dial()
	check(old, "rules", "A")
	result := switchResult(t, proxySwitchRequest{Profile: "switch-test", RoutingMode: "global", Close: false})
	if result.Status != "accepted" || result.RoutingMode != "global" || !result.ModeChanged {
		t.Fatal(result)
	}
	check(old, "old in global", "A")
	check(dial(), "fresh in global", "B")
	result = switchResult(t, proxySwitchRequest{Profile: "switch-test", RoutingMode: "rule", Close: true})
	if result.Status != "accepted" || result.RoutingMode != "rule" || !result.ModeChanged {
		t.Fatal(result)
	}
	if result.Cleanup != "closed" {
		t.Fatal(result)
	}
	if _, err := io.WriteString(old, "ping\n"); err == nil {
		if _, err := bufio.NewReader(old).ReadString('\n'); err == nil {
			t.Fatal("existing connection still active")
		}
	}
	check(dial(), "fresh back to rules", "A")
}

func TestMissingFallbackPinResumesHealthChecks(t *testing.T) {
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	for _, pin := range []string{"B", ""} {
		p := f.params("fallback")
		p.Config.ProxyGroup[0]["proxies"] = []string{"A", "C"}
		p.SelectedMap = map[string]string{"Auto": pin}
		next := preparePickFixture(t, p)
		f.probe(t, next, "A", 503, 0)
		f.probe(t, next, "C", 204, 0)
		group := automaticGroupOf(next.Proxies["Auto"])
		t.Logf("pin=%q, B missing, A failed, C healthy -> %s", pin, group.Now())
		expectPick(t, next, "C")
		if fixed, _ := group.AutomaticSelection(); fixed != "" {
			t.Fatalf("missing pin %q still active", fixed)
		}
	}
}

func TestGlobalModeWithoutMainGroup(t *testing.T) {
	geoHome(t)
	p := applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	p.Config.Rule = []string{"MATCH,DIRECT"}
	if err := setupConfig(p); err != nil {
		t.Fatal(err)
	}
	runLock.Lock()
	view := proxyViews()["GLOBAL"].(map[string]any)
	runLock.Unlock()
	if view["requires-choice"] != true || view["now"] == "DIRECT" {
		t.Fatal(view)
	}
	req := proxySwitchRequest{Profile: p.ProfileID, RoutingMode: "global"}
	if s := switchResult(t, req); s.Status != "choose" || tunnel.Mode() != tunnel.Rule {
		t.Fatal(s)
	}
	if s := switchResult(t, switchRequest(t, "direct", "GLOBAL", "DIRECT", false)); s.Status != "accepted" {
		t.Fatal(s)
	}
	if s := switchResult(t, req); s.Status != "accepted" || s.RoutingMode != "global" {
		t.Fatal(s)
	}
	req.Query = true
	req.RoutingMode = "rule"
	if s := switchResult(t, req); s.Status != "state" || s.RoutingMode != "global" {
		t.Fatal(s)
	}
	req.Query = false
	req.Profile = "stale-profile"
	if s := switchResult(t, req); s.Status != "stale" || tunnel.Mode() != tunnel.Global {
		t.Fatal(s)
	}
}

func TestExplicitGlobalDefaultAndSavedChoice(t *testing.T) {
	geoHome(t)
	p := applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	p.Config.ProxyGroup = append(p.Config.ProxyGroup, map[string]any{"name": "GLOBAL", "type": "select", "proxies": []string{"DIRECT", "other", "route"}, "default-selected": "other"})
	for _, v := range []struct{ saved, want string }{{"", "other"}, {"gone", "other"}, {"route", "route"}, {"DIRECT", "DIRECT"}} {
		p.SelectedMap = map[string]string{"GLOBAL": v.saved}
		if err := setupConfig(p); err != nil {
			t.Fatal(err)
		}
		s := switchResult(t, proxySwitchRequest{Profile: p.ProfileID, Group: "GLOBAL", Query: true})
		if s.Current != v.want {
			t.Fatalf("saved=%q, want %q: %+v", v.saved, v.want, s)
		}
	}
}
