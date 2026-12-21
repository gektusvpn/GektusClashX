package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/hub/route"
	"github.com/metacubex/mihomo/listener/inner"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func switchResult(t *testing.T, req proxySwitchRequest) proxySwitchResult {
	t.Helper()
	var result proxySwitchResult
	if err := json.Unmarshal([]byte(handleProxySwitch(req)), &result); err != nil {
		t.Fatal(err)
	}
	return result
}

func applySwitchFixture(t *testing.T, groupType string, proxies []map[string]any, members []string) *SetupParams {
	t.Helper()
	raw := config.DefaultRawConfig()
	raw.Proxy = proxies
	health := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))
	t.Cleanup(health.Close)
	raw.ProxyGroup = []map[string]any{
		{"name": "route", "type": groupType, "proxies": members, "url": health.URL},
		{"name": "other", "type": "select", "proxies": []string{"DIRECT", "REJECT"}},
	}
	raw.Rule = []string{"MATCH,route"}
	params := &SetupParams{Config: raw, ProfileID: "switch-test", SnapshotKey: "switch-snapshot"}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	return params
}

func switchRequest(t *testing.T, operation, group, target string, close bool) proxySwitchRequest {
	t.Helper()
	req := proxySwitchRequest{Profile: "switch-test", Group: group, Query: true}
	state := switchResult(t, req)
	if state.Status != "state" {
		t.Fatalf("failed to query group: %+v", state)
	}
	req.Query = false
	req.Expect = state.Revision
	req.Operation = fmt.Sprintf("%s-%d", operation, time.Now().UnixNano())
	req.Target = target
	req.Close = close
	return req
}

func localSwitchProxy(t *testing.T, name string) map[string]any {
	t.Helper()
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect {
			http.Error(w, "CONNECT required", http.StatusBadRequest)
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
		for {
			if _, err := rw.ReadString('\n'); err != nil {
				return
			}
			_, _ = rw.WriteString(name + "\n")
			if err := rw.Flush(); err != nil {
				return
			}
		}
	}))
	t.Cleanup(server.Close)
	u, err := url.Parse(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	port, err := strconv.Atoi(u.Port())
	if err != nil {
		t.Fatal(err)
	}
	return map[string]any{"name": name, "type": "http", "server": u.Hostname(), "port": port}
}

func TestProxySwitchTCPAndReceipt(t *testing.T) {
	for _, autoClose := range []bool{false, true} {
		name := "keep"
		if autoClose {
			name = "close"
		}
		t.Run(name, func(t *testing.T) {
			geoHome(t)
			applySwitchFixture(t, "select", []map[string]any{localSwitchProxy(t, "A"), localSwitchProxy(t, "B")}, []string{"A", "B"})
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
			exchange := func(conn net.Conn) (string, error) {
				if _, err := io.WriteString(conn, "ping\n"); err != nil {
					return "", err
				}
				return bufio.NewReader(conn).ReadString('\n')
			}
			old := dial()
			if got, err := exchange(old); err != nil || got != "A\n" {
				t.Fatalf("old connection route %q: %v", got, err)
			}
			request := switchRequest(t, "select-"+name, "route", "B", autoClose)
			result := switchResult(t, request)
			wantCleanup := "dns-reset"
			if autoClose {
				wantCleanup = "closed"
			}
			if result.Status != "accepted" || !result.RouteChanged || result.Cleanup != wantCleanup {
				t.Fatalf("switch outcome: %+v", result)
			}
			if got, err := exchange(old); (!autoClose && (err != nil || got != "A\n")) || (autoClose && err == nil) {
				t.Fatalf("old connection outcome %q: %v", got, err)
			}
			fresh := dial()
			if got, err := exchange(fresh); err != nil || got != "B\n" {
				t.Fatalf("new connection route %q: %v", got, err)
			}
			lookup := request
			lookup.Query = true
			if replay := switchResult(t, lookup); replay.Cleanup != wantCleanup || replay.Selected != "B" {
				t.Fatalf("lost answer not recovered: %+v", replay)
			}
			switchResult(t, request) // Same IPC delivery does not close the new connection.
			same := switchRequest(t, "same-"+name, "route", "B", true)
			if reply := switchResult(t, same); reply.RouteChanged || reply.ModeChanged || reply.Cleanup != "" {
				t.Fatalf("same route triggered cleanup: %+v", reply)
			}
			if got, err := exchange(fresh); err != nil || got != "B\n" {
				t.Fatalf("repeat closed a new connection: %q %v", got, err)
			}
		})
	}
}

func TestProxySwitchModeRejectionAndExternalSelection(t *testing.T) {
	geoHome(t)
	params := applySwitchFixture(t, "fallback", nil, []string{"DIRECT", "REJECT"})
	req := switchRequest(t, "pin", "route", "DIRECT", true)
	if result := switchResult(t, req); !result.ModeChanged || result.RouteChanged ||
		result.Automatic || result.Cleanup != "" || result.Selected != "DIRECT" {
		t.Fatalf("pinning the automatically chosen route: %+v", result)
	}
	req.Operation, req.Target = req.Operation+"-auto", ""
	if result := switchResult(t, req); !result.ModeChanged || !result.Automatic || result.RouteChanged {
		t.Fatalf("return to auto: %+v", result)
	}
	req.Operation, req.Target = req.Operation+"-reject", "missing"
	if result := switchResult(t, req); result.Status != "rejected" || !result.Automatic {
		t.Fatalf("invalid choice: %+v", result)
	}
	req.Query = true
	if result := switchResult(t, req); result.Status != "rejected" {
		t.Fatal("lost rejection did not have a receipt")
	}
	other := switchRequest(t, "other", "other", "REJECT", false)
	if result := switchResult(t, other); result.Status != "accepted" {
		t.Fatalf("independent group: %+v", result)
	}
	// Exercise the same selection lock and callback used by controller PUT.
	route.ProxySelectionLock.Lock()
	selector := tunnel.Proxies()["other"].Adapter().(interface{ Set(string) error })
	err := selector.Set("DIRECT")
	route.ProxySelectionChanged("other", "DIRECT")
	route.ProxySelectionLock.Unlock()
	if err != nil {
		t.Fatal(err)
	}
	other.Query = true
	if result := switchResult(t, other); result.Status != "stale" {
		t.Fatalf("external choice did not invalidate older receipt: %+v", result)
	}
	params.SelectedMap = map[string]string{"other": "REJECT"}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	if query := switchRequest(t, "after", "other", "DIRECT", false); query.Expect == req.Expect {
		t.Fatal("reapplying did not advance configuration revision")
	}
	if state := switchResult(t, proxySwitchRequest{Profile: "switch-test", Group: "other", Query: true}); state.Current != "DIRECT" {
		t.Fatal("a stale profile snapshot overwrote the external selection")
	}
}

type failingSwitchTracker struct{ statistic.Tracker }

func (f *failingSwitchTracker) ID() string { return "switch-test-close-error" }
func (f *failingSwitchTracker) Close() error {
	statistic.DefaultManager.Leave(f)
	return errors.New("injected close failure")
}

func TestProxySwitchCloseFailurePreservesChoice(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	f := &failingSwitchTracker{}
	statistic.DefaultManager.Join(f)
	t.Cleanup(func() { statistic.DefaultManager.Leave(f) })
	req := switchRequest(t, "close-failure", "route", "REJECT", true)
	if result := switchResult(t, req); result.Status != "accepted" ||
		result.Selected != "REJECT" || result.Cleanup != "close-failed" || result.CloseFailed != 1 {
		t.Fatalf("close error obscured the successful selection: %+v", result)
	}
}

func TestProxySwitchUnsentOperationDoesNotMutate(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	req := switchRequest(t, "not-sent", "route", "REJECT", true)
	req.Query = true
	if result := switchResult(t, req); result.Status != "unknown" ||
		!strings.EqualFold(result.Current, "DIRECT") || result.Cleanup != "" {
		t.Fatalf("a query without a mutation changed state: %+v", result)
	}
}

type switchUDPSocket struct {
	C.PacketConn
	socket *net.UDPConn
}

func (c switchUDPSocket) Close() error              { return c.socket.Close() }
func (c switchUDPSocket) RemoteDestination() string { return "" }
func (c switchUDPSocket) Chains() C.Chain           { return nil }
func (c switchUDPSocket) ProviderChains() C.Chain   { return nil }

func TestProxySwitchCloseErrors(t *testing.T) {
	closed := fmt.Errorf("transport: %w", net.ErrClosed)
	if !alreadyClosedError(closed) || !alreadyClosedError(errors.Join(closed, net.ErrClosed)) {
		t.Fatal("wrapped closed sockets were treated as errors")
	}
	if alreadyClosedError(errors.Join(closed, errors.New("shutdown failed"))) {
		t.Fatal("a real failure was hidden by another layer")
	}
}

func TestProxySwitchAlreadyClosedSocket(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	socket, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	track := statistic.NewUDPTracker(switchUDPSocket{socket: socket}, statistic.DefaultManager,
		&C.Metadata{}, nil, 0, 0, false)
	t.Cleanup(func() { _ = track.Close() })
	// Simulate the transport closing before the tracker is removed.
	if err := socket.Close(); err != nil {
		t.Fatal(err)
	}
	req := switchRequest(t, "already-closed", "route", "REJECT", true)
	result := switchResult(t, req)
	if result.Status != "accepted" || result.Cleanup != "closed" ||
		result.AlreadyClosed != 1 || result.CloseFailed != 0 {
		t.Fatalf("already closed socket reported as failure: %+v", result)
	}
}

func TestProxySwitchClosesTrackedUDPSocketOnlyWhenRequested(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	socket, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	destination := socket.LocalAddr().(*net.UDPAddr)
	track := statistic.NewUDPTracker(switchUDPSocket{socket: socket}, statistic.DefaultManager,
		&C.Metadata{}, nil, 0, 0, false)
	t.Cleanup(func() { _ = track.Close() })
	keep := switchRequest(t, "udp-keep", "route", "REJECT", false)
	switchResult(t, keep)
	if _, err := socket.WriteToUDP([]byte("still open"), destination); err != nil {
		t.Fatalf("switch without autoclose closed tracked UDP: %v", err)
	}
	close := switchRequest(t, "udp-close", "route", "DIRECT", true)
	if result := switchResult(t, close); result.Cleanup != "closed" {
		t.Fatalf("cleanup was not confirmed: %+v", result)
	}
	if _, err := socket.WriteToUDP([]byte("closed"), destination); !errors.Is(err, net.ErrClosed) {
		t.Fatalf("tracked UDP was not closed: %v", err)
	}
}

func TestProxySwitchQuickStartKeepsConfirmedPickAndSnapshotKey(t *testing.T) {
	geoHome(t)
	params := applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	req := switchRequest(t, "quick", "route", "REJECT", false)
	result := switchResult(t, req)
	if !result.SelectionChanged || result.Selected != "REJECT" {
		t.Fatalf("selection not confirmed: %+v", result)
	}
	// Mirror Android's guarded update of only selected-map in the saved setup.
	params.SelectedMap = map[string]string{"route": result.Selected}
	setup, err := json.Marshal(params)
	if err != nil {
		t.Fatal(err)
	}
	init, err := json.Marshal(InitParams{HomeDir: C.Path.HomeDir(), Version: 1})
	if err != nil {
		t.Fatal(err)
	}
	handleShutdown()
	if message := handleQuickStart(string(init), setup, "{}"); message != "" {
		t.Fatal(message)
	}
	req.Query = true
	if result := switchResult(t, req); result.Status != "stale" {
		t.Fatalf("an old request matched a new group instance: %+v", result)
	}
	req.Expect, req.Operation = "", ""
	if result := switchResult(t, req); result.Current != "REJECT" ||
		result.Snapshot != "switch-snapshot" || result.Status != "state" {
		t.Fatalf("cold start lost the choice or its snapshot: %+v", result)
	}
}

type blockingSwitchTracker struct {
	statistic.Tracker
	closing chan struct{}
	release chan struct{}
}

func (f *blockingSwitchTracker) ID() string { return "switch-test-blocked-close" }
func (f *blockingSwitchTracker) Close() error {
	close(f.closing)
	<-f.release
	statistic.DefaultManager.Leave(f)
	return nil
}

func TestProxySwitchPendingCleanupAllowsAnotherGroup(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	tracker := &blockingSwitchTracker{closing: make(chan struct{}), release: make(chan struct{})}
	released := false
	t.Cleanup(func() {
		if !released {
			close(tracker.release)
		}
		statistic.DefaultManager.Leave(tracker)
	})
	statistic.DefaultManager.Join(tracker)
	req := switchRequest(t, "blocking", "route", "REJECT", true)
	done := make(chan string, 1)
	go func() { done <- handleProxySwitch(req) }()
	select {
	case <-tracker.closing:
	case <-time.After(time.Second):
		t.Fatal("switch cleanup did not begin")
	}
	if result := switchResult(t, req); result.Cleanup != "closing" {
		t.Fatalf("duplicate did not see pending cleanup: %+v", result)
	}
	other := switchRequest(t, "while-closing", "other", "REJECT", true)
	if result := switchResult(t, other); result.Status != "accepted" {
		t.Fatalf("selection lock was unavailable while a tracker closed: %+v", result)
	}
	close(tracker.release)
	released = true
	select {
	case response := <-done:
		if !strings.Contains(response, `"cleanup":"closed"`) {
			t.Fatal(response)
		}
	case <-time.After(time.Second):
		t.Fatal("completion was not reported")
	}
}

func TestProxySwitchRejectsUnselectableGroupAndOldStopRevision(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "load-balance", nil, []string{"DIRECT", "REJECT"})
	if reply := switchResult(t, proxySwitchRequest{
		Profile: "switch-test", Group: "route", Target: "REJECT", Operation: "unsupported",
	}); reply.Status != "rejected" {
		t.Fatalf("manual choice changed load-balance: %+v", reply)
	}
	req := switchRequest(t, "stop", "other", "REJECT", true)
	handleStopListener()
	if reply := switchResult(t, req); reply.Status != "stale" {
		t.Fatalf("old selection ran after stop: %+v", reply)
	}
}

func TestProxySwitchFallbackProbeDoesNotBlockOrOverwriteNewChoice(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("fallback")
	params.ProfileID = "switch-test"
	params.Config.ProxyGroup = append(params.Config.ProxyGroup,
		map[string]any{"name": "other", "type": "select", "proxies": []string{"DIRECT", "REJECT"}})
	_, _, _ = f.previous(t, params)
	release := f.a.block(t)
	req := switchRequest(t, "slow-probe", "Auto", "A", false)
	done := make(chan string, 1)
	go func() { done <- handleProxySwitch(req) }()
	lookup := req
	lookup.Query = true
	deadline := time.Now().Add(time.Second)
	for {
		if reply := switchResult(t, lookup); reply.Status == "pending" {
			break
		}
		if time.Now().After(deadline) {
			t.Fatal("fallback did not start its on-demand probe")
		}
		time.Sleep(5 * time.Millisecond)
	}
	if result := switchResult(t, switchRequest(t, "parallel", "other", "REJECT", false)); !result.RouteChanged {
		t.Fatal("unrelated group could not change during the health probe")
	}
	if result := switchResult(t, switchRequest(t, "newer", "Auto", "B", false)); result.Selected != "B" {
		t.Fatal("newer fallback choice was not accepted")
	}
	release()
	select {
	case reply := <-done:
		if !strings.Contains(reply, `"status":"rejected"`) {
			t.Fatal(reply)
		}
	case <-time.After(time.Second):
		t.Fatal("probe did not finish")
	}
	state := switchResult(t, proxySwitchRequest{Profile: "switch-test", Group: "Auto", Query: true})
	if state.Selected != "B" || state.Automatic {
		t.Fatalf("older probe overwrote the manual selection: %+v", state)
	}
}

func TestProxySwitchFallbackRejectsUnhealthyMember(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("fallback")
	params.ProfileID = "switch-test"
	params.Config.ProxyGroup[0]["expected-status"] = "204"
	f.previous(t, params)
	pin := switchRequest(t, "pin-healthy", "Auto", "B", false)
	if result := switchResult(t, pin); result.Status != "accepted" || result.Selected != "B" {
		t.Fatalf("healthy choice was not pinned: %+v", result)
	}
	reject := switchRequest(t, "pin-unhealthy", "Auto", "A", true)
	if result := switchResult(t, reject); result.Status != "rejected" ||
		result.Selected != "B" || result.Current != "B" || result.Cleanup != "" {
		t.Fatalf("unsuccessful pin displaced the previous choice: %+v", result)
	}
}
