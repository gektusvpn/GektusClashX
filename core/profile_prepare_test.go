package main

import (
	"bytes"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"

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
	setup := `{"operation-id":"bad","config":{"rule-providers":{"bin":{"type":"http","format":"mrs","behavior":"domain","path":"./candidate.mrs","url":"` + server.URL + `","proxy":"DIRECT","header":{"X-Test-Policy":["present"]}}},"rule":["RULE-SET,bin,REJECT","MATCH,DIRECT"]}}`
	query := func() []string { return strings.Split(handleSetupConfig([]byte(`{"query-applied":true}`)), "/") }
	if result := handleSetupConfig([]byte(setup)); result == "" || currentConfig != old {
		t.Fatalf("invalid candidate changed the live configuration: %q", result)
	}
	if fields := query(); len(fields) != 3 || fields[2] != "bad" {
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
	if result := handleSetupConfig([]byte(strings.Replace(setup, `"bad"`, `"good"`, 1))); result != "" {
		t.Fatal(result)
	}
	if calls.Load() != 2 {
		t.Fatalf("prepared rule set was fetched again: %d", calls.Load())
	}
	if fields := query(); len(fields) != 3 || fields[1] != "good" {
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
	setup := `{"operation-id":"cancel-late","config":{"rule-providers":{"slow":{"type":"http","format":"text","behavior":"domain","path":"./candidate.txt","url":"` + server.URL + `","proxy":"DIRECT"}},"rule":["RULE-SET,slow,REJECT","MATCH,DIRECT"]}}`
	done := make(chan string, 1)
	go func() { done <- handleSetupConfig([]byte(setup)) }()
	select {
	case <-loading:
	case <-time.After(4 * time.Second):
		t.Fatal("test provider did not start")
	}
	if response := handleSetupConfig([]byte(`{"cancel-operation":"cancel-late"}`)); response != "" {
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
