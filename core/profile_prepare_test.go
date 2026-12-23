package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io/fs"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/resource"
	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	rp "github.com/metacubex/mihomo/rules/provider"
	"github.com/metacubex/mihomo/tunnel"
)

func TestProfilePreparationPreservesLiveRules(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(workingSetup)); err != "" {
		t.Fatal(err)
	}
	old := currentConfig
	var calls atomic.Int32
	var valid atomic.Bool
	var body bytes.Buffer
	if err := rp.ConvertToMrs([]byte("+.blocked.test\n"), P.Domain, P.TextRule, &body); err != nil {
		t.Fatal(err)
	}
	server := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-Test-Policy") != "present" {
			http.Error(w, "missing test header", http.StatusForbidden)
			return
		}
		calls.Add(1)
		if valid.CompareAndSwap(true, false) {
			_, _ = w.Write(body.Bytes())
			return
		}
		_, _ = w.Write([]byte("<html>invalid</html>"))
	})
	badID := fmt.Sprintf("bad-%d", time.Now().UnixNano())
	goodID := badID + "-good"
	setup := `{"operation-id":"` + badID + `","config":{"rule-providers":{"bin":{"type":"http","format":"mrs","behavior":"domain","path":"./candidate.mrs","url":"` + server.URL + `","proxy":"DIRECT","header":{"X-Test-Policy":["present"]}}},"rule":["RULE-SET,bin,REJECT","MATCH,DIRECT"]}}`
	query := func() []string { return strings.Split(handleSetupConfig([]byte(`{"query-applied":true}`)), "/") }
	if result := handleSetupConfig([]byte(setup)); result == "" || currentConfig != old {
		t.Fatalf("invalid candidate changed the live configuration: %q", result)
	}
	if fields := query(); len(fields) != 3 || fields[2] != badID {
		t.Fatalf("core did not record rejection: %q", fields)
	}
	file := filepath.Join(C.Path.HomeDir(), "candidate.mrs")
	if _, err := os.Stat(file); !os.IsNotExist(err) {
		t.Fatalf("invalid candidate created a provider cache: %v", err)
	}
	if ok, policy := tunnel.Rules()[0].Match(&C.Metadata{Host: "blocked.test"}, C.RuleMatchHelper{}); !ok || policy != "working" {
		t.Fatal("candidate changed existing routing")
	}
	valid.Store(true)
	if result := handleSetupConfig([]byte(strings.Replace(setup, badID, goodID, 1))); result != "" {
		t.Fatal(result)
	}
	if calls.Load() != 2 {
		t.Fatalf("prepared rule set was fetched again: %d", calls.Load())
	}
	if fields := query(); len(fields) != 3 || fields[1] != goodID {
		t.Fatalf("core did not record the applied operation: %q", fields)
	}
	if ok, policy := tunnel.Rules()[0].Match(&C.Metadata{Host: "blocked.test"}, C.RuleMatchHelper{}); !ok || policy != "REJECT" {
		t.Fatal("working candidate did not install the prepared rules")
	}
	data, err := os.ReadFile(file)
	if err != nil || !bytes.Equal(data, body.Bytes()) {
		t.Fatalf("working cache differs from the checked download: %v", err)
	}
}

func TestSubscriptionDocumentValidation(t *testing.T) {
	for _, content := range []string{
		"", "# comment only\n", "{}", "<html>error</html>",
		"proxies: [", "rules: []\n---\nother: true\n",
	} {
		if _, err := decodeProfileDocument([]byte(content), true, true); err == nil {
			t.Fatal("accepted an empty, invalid or ambiguous subscription")
		}
	}
	if _, err := decodeProfileDocument([]byte("rules: [MATCH, DIRECT]"), true, true); err != nil {
		t.Fatalf("valid YAML document rejected: %v", err)
	}
}

func TestProfilePreparationCanBeCancelledDuringDownload(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(workingSetup)); err != "" {
		t.Fatal(err)
	}
	before := currentConfig
	loading := make(chan struct{})
	release := make(chan struct{})
	server := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		close(loading)
		select {
		case <-r.Context().Done():
		case <-release:
		}
	})
	defer close(release)
	operation := fmt.Sprintf("cancel-late-%d", time.Now().UnixNano())
	setup := `{"operation-id":"` + operation + `","config":{"rule-providers":{"slow":{"type":"http","format":"text","behavior":"domain","path":"./candidate.txt","url":"` + server.URL + `","proxy":"DIRECT"}},"rule":["RULE-SET,slow,REJECT","MATCH,DIRECT"]}}`
	done := make(chan string, 1)
	go func() { done <- handleSetupConfig([]byte(setup)) }()
	select {
	case <-loading:
	case <-time.After(4 * time.Second):
		t.Fatal("test provider did not start")
	}
	if response := handleSetupConfig([]byte(`{"cancel-operation":"` + operation + `"}`)); response != "" {
		t.Fatal(response)
	}
	select {
	case response := <-done:
		if response == "" || currentConfig != before {
			t.Fatal("cancelled preparation replaced the live configuration")
		}
	case <-time.After(4 * time.Second):
		t.Fatal("cancellation waited for the external provider")
	}
	if _, err := os.Stat(filepath.Join(C.Path.HomeDir(), "candidate.txt")); !os.IsNotExist(err) {
		t.Fatalf("cancelled candidate created a provider cache: %v", err)
	}
}

func TestProfilePreparationUsesExplicitRuleFallback(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(workingSetup)); err != "" {
		t.Fatal(err)
	}
	var requests atomic.Int32
	server := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		requests.Add(1)
		http.Error(w, "offline", http.StatusServiceUnavailable)
	})
	base := `{"config":{"rule-providers":{"feed":{"type":"http","format":"yaml","behavior":"domain","path":"./candidate.yaml","url":"` + server.URL + `","proxy":"DIRECT"MARKER}},"rule":["RULE-SET,feed,REJECT","MATCH,DIRECT"]}}`
	old := currentConfig
	if result := handleSetupConfig([]byte(strings.Replace(base, "MARKER", "", 1))); result == "" || currentConfig != old {
		t.Fatalf("unavailable required YAML provider was accepted: %q", result)
	}
	fallback := `,"payload":["+.blocked.test"]`
	if result := handleSetupConfig([]byte(strings.Replace(base, "MARKER", fallback, 1))); result != "" {
		t.Fatal(result)
	}
	if requests.Load() != 2 {
		t.Fatalf("unexpected HTTP requests: %d", requests.Load())
	}
	if match, action := tunnel.Rules()[0].Match(&C.Metadata{Host: "blocked.test"}, C.RuleMatchHelper{}); !match || action != "REJECT" {
		t.Fatal("explicit fallback did not install a working policy")
	}
	if _, err := os.Stat(filepath.Join(C.Path.HomeDir(), "candidate.yaml")); !os.IsNotExist(err) {
		t.Fatalf("fallback was unexpected written to the HTTP cache: %v", err)
	}
}

func TestSetupReceiptRejectsReplayAndConflictingPayload(t *testing.T) {
	geoHome(t)
	id := fmt.Sprintf("receipt-%d", time.Now().UnixNano())
	request := []byte(`{"operation-id":"` + id + `","profile-id":"A","config":{"rule":["MATCH,REJECT"]}}`)
	if result := handleSetupConfig(request); result != "" {
		t.Fatal(result)
	}
	first := currentConfig
	if result := handleSetupConfig(request); result != "" || currentConfig != first {
		t.Fatalf("duplicate request reapplied the config: %q", result)
	}
	if result := handleSetupConfig(bytes.Replace(request, []byte("REJECT"), []byte("DIRECT"), 1)); result == "" || currentConfig != first {
		t.Fatal("same ID with a different configuration was accepted")
	}
	receipt := func(profile string) string {
		return strings.Split(handleSetupConfig([]byte(`{"query-applied":true,"query-profile-id":"`+profile+`"}`)), "/")[1]
	}
	if receipt("A") != id || receipt("B") != "" {
		t.Fatal("receipt was not scoped to the applied profile")
	}
	if result := handleSetupConfig([]byte(`{"profile-id":"B","config":{"rule":["MATCH,DIRECT"]}}`)); result != "" {
		t.Fatal(result)
	}
	second := currentConfig
	if result := handleSetupConfig(request); result == "" || currentConfig != second {
		t.Fatal("an old operation changed a newer profile")
	}
}

func TestPreparedProviderCacheFailureLeavesRunningProfile(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(workingSetup)); err != "" {
		t.Fatal(err)
	}
	old := currentConfig
	server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte("blocked.test\n"))
	})
	path := filepath.Join(C.Path.HomeDir(), "protected")
	if err := os.WriteFile(path, []byte("sentinel"), 0600); err != nil {
		t.Fatal(err)
	}
	request := []byte(`{"profile-id":"new","config":{"rule-providers":{"feed":{"type":"http","format":"text","behavior":"domain","path":"./protected/feed.txt","url":"` + server.URL + `","proxy":"DIRECT"}},"rule":["RULE-SET,feed,REJECT","MATCH,DIRECT"]}}`)
	if result := handleSetupConfig(request); !strings.Contains(result, "could not save") || currentConfig != old {
		t.Fatalf("cache write failure was not rejected before apply: %q", result)
	}
	if data, err := os.ReadFile(path); err != nil || string(data) != "sentinel" {
		t.Fatalf("previous file changed: %v", err)
	}
}

func TestProviderCacheRejectsDifferentRequestOrFormat(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(workingSetup)); err != "" {
		t.Fatal(err)
	}
	server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte("blocked.test\n"))
	})
	setup := `{"config":{"rule-providers":{"feed":{"type":"http","format":"text","behavior":"domain","path":"./route.txt","url":"` + server.URL + `","proxy":"DIRECT","header":{"Authorization":["example-a"]}}},"rule":["RULE-SET,feed,REJECT"]}}`
	if result := handleSetupConfig([]byte(setup)); result != "" {
		t.Fatal(result)
	}
	old := currentConfig
	for _, changed := range []string{
		strings.Replace(setup, "example-a", "example-b", 1),
		strings.Replace(setup, `"text"`, `"yaml"`, 1),
	} {
		if result := handleSetupConfig([]byte(changed)); !strings.Contains(result, "share a cache path") || currentConfig != old {
			t.Fatalf("incompatible cache source was accepted: %q", result)
		}
	}
}

const isolatedReceiptSetup = `{"operation-id":"isolated-op","profile-id":"B","config":{"rule":["MATCH,REJECT"]}}`

func TestIsolatedSetupReceiptChild(t *testing.T) {
	mode := os.Getenv("GEKTUS_SETUP_RECEIPT_CHILD")
	if mode == "" {
		return
	}
	home := t.TempDir()
	C.SetHomeDir(home)
	switch mode {
	case "apply":
		if result := handleSetupConfig([]byte(isolatedReceiptSetup)); result != "" {
			t.Fatal(result)
		}
	case "snapshot":
		init, err := json.Marshal(InitParams{HomeDir: home, Version: 1})
		if err != nil {
			t.Fatal(err)
		}
		if result := handleQuickStart(string(init), []byte(isolatedReceiptSetup), "{}"); result != "" {
			t.Fatal(result)
		}
	case "empty":
	}
	fmt.Println("RECEIPT=" + handleSetupConfig([]byte(`{"query-applied":true,"query-profile-id":"B"}`)))
}

func TestSetupReceiptAcrossIsolatedProcessRestarts(t *testing.T) {
	run := func(mode string) []string {
		t.Helper()
		cmd := exec.Command(os.Args[0], "-test.run=^TestIsolatedSetupReceiptChild$", "-test.v")
		cmd.Env = append(os.Environ(), "GEKTUS_SETUP_RECEIPT_CHILD="+mode)
		output, err := cmd.CombinedOutput()
		if err != nil {
			t.Fatalf("isolated core %s failed: %v\n%s", mode, err, output)
		}
		for _, line := range strings.Split(string(output), "\n") {
			if receipt, found := strings.CutPrefix(line, "RECEIPT="); found {
				return strings.Split(receipt, "/")
			}
		}
		t.Fatal("isolated child did not emit a receipt")
		return nil
	}
	applied := run("apply")
	without := run("empty")
	with := run("snapshot")
	if applied[1] != "isolated-op" || without[1] != "" || with[1] != "isolated-op" ||
		applied[0] == without[0] || applied[0] == with[0] {
		t.Fatalf("unexpected receipts across process boundaries: %v %v %v", applied, without, with)
	}
}

func TestInactiveSubscriptionDraftDoesNotReplaceWorkingYaml(t *testing.T) {
	geoHome(t)
	if err := handleSetupConfig([]byte(`{"profile-id":"A","config":{"rule":["MATCH,REJECT"]}}`)); err != "" {
		t.Fatal(err)
	}
	confirmed := filepath.Join(C.Path.HomeDir(), "A.yaml")
	working := []byte("rules: ['MATCH,REJECT']\n")
	if err := os.WriteFile(confirmed, working, 0600); err != nil {
		t.Fatal(err)
	}
	if err := handleSetupConfig([]byte(`{"profile-id":"B","config":{"rule":["MATCH,DIRECT"]}}`)); err != "" {
		t.Fatal(err)
	}
	b := currentConfig
	draft := filepath.Join(C.Path.HomeDir(), "draft.yaml")
	if err := os.WriteFile(draft, []byte("dns: {enable: true, nameserver: []}\n"), 0600); err != nil {
		t.Fatal(err)
	}
	raw, err := handleGetProfileConfig(draft, true)
	if err != nil || currentConfig != b {
		t.Fatalf("inactive structural validation modified the running profile: %v", err)
	}
	if err := setupConfig(&SetupParams{ProfileID: "A", Config: raw}); err == nil || currentConfig != b {
		t.Fatal("activation applied an invalid draft")
	}
	if data, err := os.ReadFile(confirmed); err != nil || !bytes.Equal(data, working) {
		t.Fatalf("invalid draft replaced A.yaml: %v", err)
	}
}

func TestPreparedBundleStaysUsableAfterSourceIsRemoved(t *testing.T) {
	dir := t.TempDir()
	bundle := filepath.Join(dir, "bundle.txt")
	cache := filepath.Join(dir, "cache.txt")
	if err := os.WriteFile(bundle, []byte("blocked.test\n"), 0600); err != nil {
		t.Fatal(err)
	}
	p := rp.NewRuleSetProvider(
		"bundled", P.Domain, P.TextRule, 0,
		resource.NewHTTPVehicle("http://127.0.0.1:9/unused", cache, "unavailable", nil, time.Second, 0),
		nil, func() (fs.File, error) { return os.Open(bundle) }, nil,
	)
	candidate := p.(profileResource)
	t.Cleanup(func() { _ = p.(interface{ Close() error }).Close() })
	if err := candidate.PrepareProfileResource(context.Background(), func(string) (C.Dialer, bool) {
		t.Error("bundle unexpectedly required a network request")
		return nil, false
	}); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(cache); !os.IsNotExist(err) {
		t.Fatal("preparation published the cache early")
	}
	if err := os.Remove(bundle); err != nil {
		t.Fatal(err)
	}
	if err := candidate.SavePreparedProfileResource(); err != nil {
		t.Fatal(err)
	}
	if err := p.Initial(); err != nil {
		t.Fatal(err)
	}
	if !p.Match(&C.Metadata{Host: "blocked.test"}, C.RuleMatchHelper{}) {
		t.Fatal("initialization did not use the checked bundle")
	}
}
