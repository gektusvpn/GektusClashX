//go:build perf_diagnostics

package main

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"strconv"
	"testing"
	"time"

	"github.com/metacubex/mihomo/tunnel"
)

func TestPerfRepeatedProxyResponses(t *testing.T) {
	raw := os.Getenv("GEKTUS_PROXY_REQUESTS")
	if raw == "" {
		t.Skip("set GEKTUS_PROXY_REQUESTS")
	}
	count, err := strconv.Atoi(raw)
	if err != nil || count < 1 {
		t.Fatal("GEKTUS_PROXY_REQUESTS must be a positive integer")
	}
	change := func(int) {}
	if os.Getenv("GEKTUS_PROXY_PROFILE") == "lte" {
		fixture := newProviderPickFixture(t)
		perfInit(t)
		params := fixture.params("url-test")
		fixture.previous(t, params)
		source := tunnel.Providers()["lte"]
		change = func(i int) {
			if i%10 != 0 {
				return
			}
			status, selected := http.StatusNoContent, "B"
			if i%20 == 0 {
				status, selected = http.StatusServiceUnavailable, ""
			}
			fixture.a.status.Store(int32(status))
			fixture.feed.set(fixture.a.config("A"), fixture.b.config("B"), fixture.c.config(fmt.Sprintf("C%d", i)))
			if err := source.Update(); err != nil {
				t.Fatal(err)
			}
			source.HealthCheck()
			data, _ := json.Marshal(map[string]string{"group-name": "Auto", "proxy-name": selected})
			done := make(chan string, 1)
			handleChangeProxy(string(data), func(err string) { done <- err })
			if err := <-done; err != "" {
				t.Fatal(err)
			}
		}
	} else {
		params := perfProfile(t, perfInit(t), 3000, true)
		if err := setupConfig(params); err != nil {
			t.Fatal(err)
		}
	}
	handleSetUiActive(false)
	encode := func() {
		reply, err := (ActionResult{Id: "synthetic", Method: getProxiesMethod, Data: handleGetProxies()}).Json()
		if err != nil || len(reply) == 0 {
			t.Fatalf("invalid proxy response: %v", err)
		}
	}
	encode()
	time.Sleep(3 * time.Second)
	start := time.Now()
	perfReading(start, "before", 0)
	for i := 0; i < count; i++ {
		change(i)
		encode()
	}
	perfReading(start, "after", 0)
	time.Sleep(5 * time.Second)
	perfReading(start, "settled", 0)
	fmt.Printf("PERF proxy_requests=%d\n", count)
}
