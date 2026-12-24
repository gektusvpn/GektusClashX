package main

import (
	"bufio"
	"encoding/json"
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

func routeProbes(t *testing.T) (func() net.Conn, func(net.Conn, string, string)) {
	t.Helper()
	dial := func() net.Conn {
		t.Helper()
		conn, err := inner.HandleTcp(tunnel.Tunnel, "192.0.2.12:443", "")
		if err != nil {
			t.Fatal(err)
		}
		_ = conn.SetDeadline(time.Now().Add(2 * time.Second))
		t.Cleanup(func() { _ = conn.Close() })
		return conn
	}
	check := func(conn net.Conn, description, want string) {
		t.Helper()
		if _, err := io.WriteString(conn, "ping\n"); err != nil {
			t.Fatal(err)
		}
		got, err := bufio.NewReader(conn).ReadString('\n')
		t.Logf("%s => %q", description, got)
		if err != nil || got != want+"\n" {
			t.Fatalf("expected %s, error %v", want, err)
		}
	}
	return dial, check
}

func checkRouteClosed(t *testing.T, conn net.Conn) {
	t.Helper()
	_, err := io.WriteString(conn, "ping\n")
	if err == nil {
		_, err = bufio.NewReader(conn).ReadString('\n')
	}
	if err == nil {
		t.Fatal("existing connection still active")
	}
	if netErr, ok := err.(net.Error); ok && netErr.Timeout() {
		t.Fatal("timed out waiting for connection to close")
	}
}

func TestProfileSwitchLiveConnections(t *testing.T) {
	t.Run("listener", func(t *testing.T) { testProfileSwitch(t, false) })
	t.Run("Android TUN only", func(t *testing.T) { testProfileSwitch(t, true) })
}

func testProfileSwitch(t *testing.T, tunOnly bool) {
	geoHome(t)
	params := applySwitchFixture(t, "select", []map[string]any{localSwitchProxy(t, "A"), localSwitchProxy(t, "B")}, []string{"A", "B"})
	if tunOnly {
		// Simulate an Android quick start without a desktop listener.
		tunUp.Store(true)
		t.Cleanup(func() { tunUp.Store(false) })
	} else if !handleStartListener() {
		t.Fatal("not running")
	}
	if result := switchResult(t, switchRequest(t, "first-pick", "route", "B", false)); result.Status != "accepted" {
		t.Fatal(result)
	}
	dial, check := routeProbes(t)
	old := dial()
	check(old, "first profile", "B")
	apply := func(id, pick string, closeOld bool) {
		t.Helper()
		params.ProfileID = id
		params.SelectedMap = map[string]string{"route": pick}
		params.CloseConnections = closeOld
		payload, err := json.Marshal(params)
		if err != nil {
			t.Fatal(err)
		}
		if result := handleSetupConfig(payload); result != "" {
			t.Fatal(result)
		}
		if isRunning == tunOnly || tunUp.Load() != tunOnly || currentPickProfile.id != id {
			t.Fatalf("switch to %s changed the running state or selected the wrong profile", id)
		}
	}
	apply("second", "A", false)
	check(old, "keep original route", "B")
	second := dial()
	check(second, "new connection on second profile", "A")
	apply("second", "A", true)
	check(second, "same-profile refresh", "A")
	bad := `{"profile-id":"invalid","close-connections":true,` + rejectedSetup[1:]
	if handleSetupConfig([]byte(bad)) == "" {
		t.Fatal("invalid profile was accepted")
	}
	check(second, "failed switch", "A")
	apply("switch-test", "B", true)
	checkRouteClosed(t, old)
	checkRouteClosed(t, second)
	check(dial(), "new connection after switching back", "B")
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
	dial, check := routeProbes(t)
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
	checkRouteClosed(t, old)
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
