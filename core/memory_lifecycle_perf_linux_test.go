//go:build perf_diagnostics

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"runtime"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/updater"
	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	R "github.com/metacubex/mihomo/rules/provider"
	"github.com/metacubex/mihomo/tunnel"
)

func TestPerfMemoryResourceLifecycle(t *testing.T) {
	if os.Getenv("GEKTUS_MEMORY_LIFECYCLE") != "1" {
		t.Skip("set GEKTUS_MEMORY_LIFECYCLE=1")
	}
	start := time.Now()
	f := newBackgroundFixture(t, false, 120, "fallback")
	handleSetUiActive(false)
	handleSetScreenActive(false)
	home := C.Path.HomeDir()
	var revision atomic.Int64
	records := [2][]byte{siteDatabase(t, "TEST", "one.geo.test"), siteDatabase(t, "TEST", "two.geo.test")}
	geoWrite(t, C.Path.GeoSite(), records[0])
	var rules [2]bytes.Buffer
	for i := range rules {
		if err := R.ConvertToMrs([]byte(fmt.Sprintf("mrs%d.example.test\n", i)), P.Domain, P.TextRule, &rules[i]); err != nil {
			t.Fatal(err)
		}
	}
	server := geoServer(t, func(w http.ResponseWriter, req *http.Request) {
		i := revision.Load() % 2
		switch req.URL.Path {
		case "/mrs":
			_, _ = w.Write(rules[i].Bytes())
		case "/geo":
			_, _ = w.Write(records[i])
		default:
			http.NotFound(w, req)
		}
	})
	f.params.Config.GeoXUrl.GeoSite = server.URL + "/geo"
	f.params.Config.RuleProvider = map[string]map[string]any{"binary": {
		"type": "http", "format": "mrs", "behavior": "domain", "url": server.URL + "/mrs",
		"path": "binary.mrs", "proxy": "DIRECT",
	}}
	f.params.Config.Rule = []string{"GEOSITE,test,REJECT", "RULE-SET,binary,REJECT", "MATCH,Nested"}
	profilePrefix := os.Getenv("GEKTUS_MEMORY_PROFILE_PREFIX")
	for i := 0; i < 12; i++ {
		f.params.ProfileID = []string{"memory-A", "memory-B"}[i%2]
		f.params.OperationID = fmt.Sprintf("lifecycle-apply-%d", i)
		if err := setupConfig(f.params); err != nil {
			t.Fatal(err)
		}
		rev := revision.Add(1) % 2
		f.revision.Add(1)
		if err := tunnel.Providers()["lte"].Update(); err != nil {
			t.Fatal(err)
		}
		if err := tunnel.RuleProviders()["binary"].Update(); err != nil {
			t.Fatal(err)
		}
		if err := updater.UpdateGeoSite(); err != nil {
			t.Fatal(err)
		}
		requireMemoryMatch(t, C.GEOSITE, &C.Metadata{Host: []string{"one.geo.test", "two.geo.test"}[rev]})
		requireMemoryMatch(t, C.RuleSet, &C.Metadata{Host: fmt.Sprintf("mrs%d.example.test", rev)})
		route := handleProxySwitch(proxySwitchRequest{
			Operation: fmt.Sprintf("lifecycle-switch-%d", i), Profile: f.params.ProfileID,
			Group: "Nested", Target: "DIRECT", Expect: liveProxySwitchRevision(),
		})
		var selected proxySwitchResult
		if err := json.Unmarshal([]byte(route), &selected); err != nil || selected.Current != "DIRECT" {
			t.Fatalf("selector update: %v, %+v", err, selected)
		}
		full, err := readProxySnapshot("")
		if err != nil {
			t.Fatal(err)
		}
		same, err := readProxySnapshot(full.Snapshot)
		if err != nil || !same.Unmodified {
			t.Fatalf("repeated snapshot: %v, notModified=%t", err, same.Unmodified)
		}
		phase := fmt.Sprintf("resources-cycle-%02d", i+1)
		measureMemory(t, start, phase, -1, 70)
		if i == 0 && profilePrefix != "" {
			memoryHeapProfile(t, profilePrefix, phase)
		}
		if i == 5 {
			handleShutdown()
			measureMemory(t, start, "resources-stopped", -1, 70)
			runLock.Lock()
			initClash(InitParams{HomeDir: home, Version: 1})
			isInit.Store(true)
			runLock.Unlock()
			handleSetUiActive(false)
			handleSetScreenActive(false)
		}
	}
	time.Sleep(time.Second)
	measureMemory(t, start, "resources-before-http-idle-expiry", -1, 70)
	if profilePrefix != "" {
		memoryWriteProfile(t, profilePrefix+"-before-expiry.goroutine.pprof", "goroutine")
	}
	// Mihomo's provider HTTP transports have a 30s idle timeout on Linux.
	// Sample on both sides to distinguish teardown from leaks.
	time.Sleep(35 * time.Second)
	measureMemory(t, start, "resources-after-http-idle-expiry", -1, 70)
	if profilePrefix != "" {
		memoryWriteProfile(t, profilePrefix+"-after-expiry.goroutine.pprof", "goroutine")
		memoryHeapProfile(t, profilePrefix, "resources-settled")
		runtime.GC()
		measureMemory(t, start, "resources-after-explicit-gc", -1, 70)
		memoryHeapProfile(t, profilePrefix, "resources-after-explicit-gc")
	}
}
