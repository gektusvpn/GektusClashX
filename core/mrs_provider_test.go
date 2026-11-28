package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"

	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	rp "github.com/metacubex/mihomo/rules/provider"
	"github.com/metacubex/mihomo/tunnel"
)

func TestMRSProviderColdStartAndRecovery(t *testing.T) {
	geoHome(t)
	home := C.Path.HomeDir()
	var mrs bytes.Buffer
	if err := rp.ConvertToMrs([]byte("+.blocked.test\n"), P.Domain, P.TextRule, &mrs); err != nil {
		t.Fatal(err)
	}
	var corrupt atomic.Bool
	corrupt.Store(true)
	server := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		if corrupt.Load() {
			_, _ = w.Write([]byte("<html>broken</html>"))
			return
		}
		_, _ = w.Write(mrs.Bytes())
	})
	initJSON, err := json.Marshal(InitParams{HomeDir: home, Version: 1})
	if err != nil {
		t.Fatal(err)
	}
	setup := []byte(`{"profile-id":"mrs-test","config":{"rule-providers":{"binary":{"type":"http","format":"mrs","behavior":"domain","path":"./binary.mrs","url":"` + server.URL + `","proxy":"DIRECT"}},"rule":["RULE-SET,binary,REJECT","MATCH,DIRECT"]}}`)
	start := func() string { return handleQuickStart(string(initJSON), setup, `{}`) }
	path := filepath.Join(home, "binary.mrs")
	if result := start(); !strings.Contains(result, "MRS provider binary") {
		t.Fatalf("cold start confirmed an unavailable rule set: %q", result)
	}
	if currentConfig != nil || isRunning || tunUp.Load() || handleStartListener() {
		t.Fatal("invalid provider left a confirmed configuration or listener")
	}
	if _, err := os.Stat(path); !os.IsNotExist(err) {
		t.Fatalf("failed download persisted: %v", err)
	}
	corrupt.Store(false)
	if result := start(); result != "" {
		t.Fatal(result)
	}
	assertPolicy := func() {
		t.Helper()
		rules := tunnel.Rules()
		match, action := rules[0].Match(&C.Metadata{Host: "sub.blocked.test"}, C.RuleMatchHelper{})
		if !match || action != "REJECT" {
			t.Fatal("live MRS did not preserve the routing decision")
		}
	}
	assertPolicy()
	corrupt.Store(true)
	if err := tunnel.RuleProviders()["binary"].Update(); err == nil {
		t.Fatal("damaged refresh succeeded")
	}
	assertPolicy()
	actual, err := os.ReadFile(path)
	if err != nil || !bytes.Equal(actual, mrs.Bytes()) {
		t.Fatalf("damaged refresh changed cache: %v", err)
	}
	handleShutdown()
	if result := start(); result != "" {
		t.Fatalf("quickStart did not use the last working MRS: %s", result)
	}
	assertPolicy()
}

func TestMRSLocalProfileRejectedBeforeApply(t *testing.T) {
	geoHome(t)
	if result := handleSetupConfig([]byte(workingSetup)); result != "" {
		t.Fatal(result)
	}
	previous := currentConfig
	path := filepath.Join(C.Path.HomeDir(), "broken.mrs")
	if err := os.WriteFile(path, []byte("<html>wrong file</html>"), 0600); err != nil {
		t.Fatal(err)
	}
	result := handleSetupConfig([]byte(`{"config":{"rule-providers":{"local":{"type":"file","format":"mrs","behavior":"domain","path":"./broken.mrs"}},"rule":["RULE-SET,local,REJECT","MATCH,DIRECT"]}}`))
	if !strings.Contains(result, "local MRS") || currentConfig != previous {
		t.Fatalf("damaged local profile replaced active config: %q", result)
	}
	rules := tunnel.Rules()
	match, action := rules[0].Match(&C.Metadata{Host: "example.test"}, C.RuleMatchHelper{})
	if !match || action != "working" {
		t.Fatal("rejected profile changed live routing")
	}
}
