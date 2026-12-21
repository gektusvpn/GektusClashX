package main

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/metacubex/mihomo/tunnel"
)

func checkProxySnapshot(t *testing.T, previous string, changed bool) proxySnapshotReply {
	t.Helper()
	reply, err := readProxySnapshot(previous)
	if err != nil {
		t.Fatal(err)
	}
	if reply.Snapshot == "" || reply.Unmodified == changed ||
		(changed && len(reply.proxies) == 0) || (!changed && len(reply.proxies) != 0) {
		t.Fatalf("unexpected snapshot status: changed=%t, token=%q", changed, reply.Snapshot)
	}
	return reply
}

func TestProxySnapshotProfileRevisionAndOrder(t *testing.T) {
	geoHome(t)
	params := applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	first := checkProxySnapshot(t, "", true)
	checkProxySnapshot(t, first.Snapshot, false)
	retry := checkProxySnapshot(t, "", true)
	if first.Snapshot != retry.Snapshot || !bytes.Equal(first.proxies, retry.proxies) {
		t.Fatal("a lost full response changed the validator")
	}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	reapplied := checkProxySnapshot(t, first.Snapshot, true)
	if proxySnapshotToken("revision-1", first.proxies) == proxySnapshotToken("revision-2", first.proxies) {
		t.Fatal("revision did not invalidate identical proxy data")
	}
	params.ProfileID = "next"
	params.Config.ProxyGroup[0]["proxies"] = []string{"REJECT", "DIRECT"}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	changed := checkProxySnapshot(t, reapplied.Snapshot, true)
	if bytes.Equal(changed.proxies, reapplied.proxies) {
		t.Fatal("changed member order was lost")
	}
	checkProxySnapshot(t, "another-process:"+changed.Snapshot, true)
	handleShutdown()
	if reply := checkProxySnapshot(t, changed.Snapshot, true); string(reply.proxies) != "{}" {
		t.Fatal("the stopped core disclosed the previous profile's groups")
	}
}

func TestProxySnapshotLTEFallbackAndHeldPick(t *testing.T) {
	f := newProviderPickFixture(t)
	params := f.params("fallback")
	_, _, _ = f.previous(t, params)
	releaseA, releaseB := f.a.block(t), f.b.block(t)
	_, group := applyProviderPickFixture(t, params)
	held := checkProxySnapshot(t, "", true)
	fields := decodeProxyViews(t, json.RawMessage(held.proxies))["Auto"]
	if fields["now"] != "B" || fields["fixed"] != "" {
		t.Fatal("held pick was not reported as automatic")
	}
	checkProxySnapshot(t, held.Snapshot, false)
	// Switch through the same host lock used by the external controller.
	runLock.Lock()
	group.(interface{ ForceSet(string) }).ForceSet("B")
	noteProxySelection("Auto", "B")
	runLock.Unlock()
	pinned := checkProxySnapshot(t, held.Snapshot, true)
	if decodeProxyViews(t, json.RawMessage(pinned.proxies))["Auto"]["fixed"] != "B" {
		t.Fatal("manual pin of the same route was not updated")
	}
	runLock.Lock()
	group.(interface{ ForceSet(string) }).ForceSet("")
	noteProxySelection("Auto", "")
	runLock.Unlock()
	checkProxySnapshot(t, pinned.Snapshot, true)
	releaseA()
	releaseB()
	waitProviderPickProbe(t, group, "B", true)
	waitProviderPickProbe(t, group, "A", false)
	current := checkProxySnapshot(t, "", true)
	// Let an existing provider health result change Now without a profile apply.
	f.a.status.Store(http.StatusNoContent)
	member := memberNamed(group.Proxies(), "A")
	test, ok := group.AutomaticMemberTest(member)
	if !ok {
		t.Fatal("missing native LTE health policy")
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	if _, err := member.URLTest(ctx, test.URL, test.Expected); err != nil {
		t.Fatal(err)
	}
	waitProviderPickProbe(t, group, "A", true)
	switched := checkProxySnapshot(t, current.Snapshot, true)
	if got := decodeProxyViews(t, json.RawMessage(switched.proxies))["Auto"]["now"]; got != "A" {
		t.Fatalf("expected updated automatic route, got %v", got)
	}
	f.feed.set(f.c.config("C"), f.b.config("B"))
	if err := tunnel.Providers()["lte"].Update(); err != nil {
		t.Fatal(err)
	}
	checkProxySnapshot(t, switched.Snapshot, true)
}

func TestProxySnapshotConcurrentProfileAndSelection(t *testing.T) {
	f := newPickFixture(t)
	params := f.params("url-test")
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { handleShutdown() })
	var wg sync.WaitGroup
	wg.Add(2)
	go func() {
		defer wg.Done()
		for i := 0; i < 8; i++ {
			if err := setupConfig(params); err != nil {
				t.Error(err)
			}
		}
	}()
	go func() {
		defer wg.Done()
		for i := 0; i < 24; i++ {
			group := tunnel.Proxies()["Auto"]
			if group != nil {
				_ = group.Unwrap(nil, true)
			}
			data := make(chan string, 1)
			handleChangeProxy(`{"group-name":"Auto","proxy-name":"B"}`, func(err string) { data <- err })
			if err := <-data; err != "" {
				t.Error(err)
			}
		}
	}()
	token := ""
	for i := 0; i < 40; i++ {
		reply, err := readProxySnapshot(token)
		if err != nil || (!reply.Unmodified && !json.Valid(reply.proxies)) {
			t.Errorf("invalid concurrent snapshot: %v", err)
		}
		if reply.Snapshot != "" && !strings.Contains(reply.Snapshot, setupProcessID) {
			t.Error("validator omitted the process identity")
		}
		token = reply.Snapshot
		time.Sleep(time.Millisecond)
	}
	wg.Wait()
}

func TestProxySnapshotWireEscaping(t *testing.T) {
	geoHome(t)
	applySwitchFixture(t, "select", nil, []string{"DIRECT", "REJECT"})
	const id = "request🐍\r\"<>&"
	for _, request := range []string{"", checkProxySnapshot(t, "", true).Snapshot} {
		reply, err := readProxySnapshot(request)
		if err != nil {
			t.Fatal(err)
		}
		wire, err := (ActionResult{Id: id, Method: getProxiesMethod, Data: reply}).Json()
		if err != nil {
			t.Fatal(err)
		}
		var decoded struct {
			ID   string `json:"id"`
			Data struct {
				Token      string            `json:"snapshot"`
				Unmodified bool              `json:"notModified"`
				Proxies    json.RawMessage   `json:"proxies"`
				Probes     map[string]uint64 `json:"probes"`
			} `json:"data"`
		}
		if err := json.Unmarshal(wire, &decoded); err != nil {
			t.Fatal(err)
		}
		if len(decoded.Data.Probes) != 5 || decoded.Data.Probes["warmFailed"] != reply.Probes.WarmFailed {
			t.Fatal("aggregate diagnostics missing from snapshot")
		}
		if decoded.ID != id || decoded.Data.Token != reply.Snapshot ||
			decoded.Data.Unmodified != reply.Unmodified || !bytes.Equal(decoded.Data.Proxies, reply.proxies) {
			t.Fatal("encoded envelope changed the token, id or detached content")
		}
	}
}
