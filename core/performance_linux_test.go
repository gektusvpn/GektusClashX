//go:build perf_diagnostics

package main

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"runtime"
	"runtime/metrics"
	"strconv"
	"strings"
	"sync/atomic"
	"syscall"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/listener/inner"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/miekg/dns"
)

func perfInit(t testing.TB) string {
	t.Helper()
	home := t.TempDir()
	if !isInit.Load() {
		initClash(InitParams{HomeDir: home, Version: 1})
		isInit.Store(true)
	}
	t.Cleanup(func() { handleShutdown() })
	return home
}

func perfProfile(t testing.TB, home string, count int, mixed bool) *SetupParams {
	t.Helper()
	raw := config.DefaultRawConfig()
	raw.LogLevel = log.ERROR
	var inline, provider []map[string]any
	var names []string
	for i := 0; i < count; i++ {
		name := fmt.Sprintf("Synthetic-%05d", i)
		node := map[string]any{"name": name, "type": "direct"}
		if mixed && i%2 == 0 {
			provider = append(provider, node)
		} else {
			node["serverDescription"] = "Synthetic offline baseline"
			inline = append(inline, node)
			names = append(names, name)
		}
	}
	raw.Proxy = inline
	raw.ProxyGroup = []map[string]any{{"name": "Select", "type": "select", "proxies": names}}
	raw.Rule = []string{"MATCH,Select"}
	if mixed {
		data, err := json.Marshal(map[string]any{"proxies": provider})
		if err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(home, "synthetic-providers.json")
		if err := os.WriteFile(path, data, 0600); err != nil {
			t.Fatal(err)
		}
		raw.ProxyProvider = map[string]map[string]any{"local": {"type": "file", "path": path}}
		// Nonempty before provider registration; native HealthCheck.execute trims
		// whitespace and skips the test instead of substituting the public URL.
		const noProbeURL = " "
		raw.ProxyGroup = []map[string]any{
			{"name": "Select", "type": "select", "proxies": append([]string{"Auto", "Fallback"}, names...), "use": []string{"local"}},
			{"name": "Auto", "type": "url-test", "url": noProbeURL, "proxies": names, "use": []string{"local"}},
			{"name": "Fallback", "type": "fallback", "url": noProbeURL, "use": []string{"local"}},
		}
		var rules strings.Builder
		for i := 0; i < 10_000; i++ {
			fmt.Fprintf(&rules, "synthetic-%05d.test\n", i)
		}
		rulePath := filepath.Join(home, "synthetic-rules.txt")
		if err := os.WriteFile(rulePath, []byte(rules.String()), 0600); err != nil {
			t.Fatal(err)
		}
		raw.RuleProvider = map[string]map[string]any{"local-rules": {"type": "file", "path": rulePath, "format": "text", "behavior": "domain"}}
		raw.Rule = []string{"RULE-SET,local-rules,REJECT", "MATCH,Select"}
	}
	return &SetupParams{Config: raw, ProfileID: "perf"}
}

func BenchmarkPerfProfile(b *testing.B) {
	for _, mixed := range []bool{false, true} {
		for _, count := range []int{10, 100, 500, 1000, 3000} {
			b.Run(fmt.Sprintf("mixed=%t/proxies=%d", mixed, count), func(b *testing.B) {
				home := perfInit(b)
				params := perfProfile(b, home, count, mixed)
				if err := setupConfig(params); err != nil {
					b.Fatal(err)
				}
				payload := ActionResult{Id: "synthetic", Method: getProxiesMethod, Data: handleGetProxies()}
				encoded, err := payload.Json()
				if err != nil {
					b.Fatal(err)
				}
				if output := os.Getenv("GEKTUS_PERF_OUTPUT"); output != "" {
					name := fmt.Sprintf("proxies-mixed-%t-%d.json", mixed, count)
					if err := os.WriteFile(filepath.Join(output, name), encoded, 0600); err != nil {
						b.Fatal(err)
					}
				}
				b.Run("flatten", func(b *testing.B) {
					for b.Loop() {
						_ = proxiesWithProviders()
					}
				})
				b.Run("assemble", func(b *testing.B) {
					for b.Loop() {
						_ = handleGetProxies()
					}
				})
				b.Run("encode-envelope", func(b *testing.B) {
					for b.Loop() {
						_, _ = payload.Json()
					}
					b.ReportMetric(float64(len(encoded)), "wire-B")
				})
				b.Run("end-to-end-go", func(b *testing.B) {
					for b.Loop() {
						payload.Data = handleGetProxies()
						_, _ = payload.Json()
					}
				})
				b.Run("apply", func(b *testing.B) {
					for b.Loop() {
						if err := setupConfig(params); err != nil {
							b.Fatal(err)
						}
					}
				})
			})
		}
	}
}

func BenchmarkPerfIdleIPC(b *testing.B) {
	for name, measure := range map[string]func() string{
		"connections":  handleGetConnections,
		"traffic":      handleGetTraffic,
		"totalTraffic": handleGetTotalTraffic,
	} {
		b.Run(name, func(b *testing.B) {
			wire := len(measure())
			for b.Loop() {
				_ = measure()
			}
			b.ReportMetric(float64(wire), "payload-B")
		})
	}
}

func perfReading(start time.Time, status string, counts uint64) {
	result := perfRuntimeReading(start, status)
	result["health_requests"] = counts
	data, _ := json.Marshal(result)
	fmt.Printf("PERF %s\n", data)
}

func perfRuntimeReading(start time.Time, status string) map[string]any {
	samples := []metrics.Sample{
		{Name: "/gc/gogc:percent"}, {Name: "/gc/gomemlimit:bytes"},
		{Name: "/gc/heap/live:bytes"}, {Name: "/gc/heap/goal:bytes"},
		{Name: "/gc/cycles/automatic:gc-cycles"}, {Name: "/gc/cycles/forced:gc-cycles"},
		{Name: "/cpu/classes/gc/total:cpu-seconds"},
		{Name: "/cpu/classes/gc/mark/assist:cpu-seconds"},
		{Name: "/gc/limiter/last-enabled:gc-cycle"},
		{Name: "/memory/classes/total:bytes"},
		{Name: "/memory/classes/heap/released:bytes"},
	}
	metrics.Read(samples)
	stats := runtime.MemStats{}
	runtime.ReadMemStats(&stats)
	proc := syscall.Rusage{}
	_ = syscall.Getrusage(syscall.RUSAGE_SELF, &proc)
	fds, _ := os.ReadDir("/proc/self/fd")
	threads, _ := os.ReadDir("/proc/self/task")
	result := map[string]any{
		"elapsed_s": time.Since(start).Seconds(), "state": status,
		"heap_alloc_B": stats.HeapAlloc, "heap_inuse_B": stats.HeapInuse, "heap_sys_B": stats.HeapSys,
		"heap_idle_B": stats.HeapIdle, "heap_released_B": stats.HeapReleased, "heap_objects": stats.HeapObjects,
		"alloc_B_total": stats.TotalAlloc, "gc_pause_ns_total": stats.PauseTotalNs,
		"stack_inuse_B": stats.StackInuse, "sys_B": stats.Sys,
		"go_limited_B": stats.Sys - stats.HeapReleased,
		"goroutines":   runtime.NumGoroutine(), "fds_observed": len(fds), "threads": len(threads),
		"peak_rss_KiB": proc.Maxrss, "process_cpu_s": float64(proc.Utime.Nano()+proc.Stime.Nano()) / 1e9,
	}
	for _, sample := range samples {
		switch sample.Value.Kind() {
		case metrics.KindUint64:
			result[sample.Name] = sample.Value.Uint64()
		case metrics.KindFloat64:
			result[sample.Name] = sample.Value.Float64()
		}
	}
	for _, line := range procLines("/proc/self/smaps_rollup") {
		if fields := strings.Fields(line); len(fields) == 3 {
			switch fields[0] {
			case "Rss:", "Pss:", "Private_Dirty:", "Private_Clean:", "SwapPss:":
				value, _ := strconv.Atoi(fields[1])
				result[strings.TrimSuffix(fields[0], ":")+"_KiB"] = value
			}
		}
	}
	return result
}

func procLines(path string) []string {
	raw, _ := os.ReadFile(path)
	return strings.Split(string(raw), "\n")
}

func TestPerfLTE(t *testing.T) {
	durationText := os.Getenv("GEKTUS_PERF_DURATION")
	if durationText == "" {
		t.Skip("set GEKTUS_PERF_DURATION (suggested 15m or 60m)")
	}
	duration, err := time.ParseDuration(durationText)
	if err != nil || duration < time.Second {
		t.Fatal("invalid GEKTUS_PERF_DURATION")
	}
	home := perfInit(t)
	if os.Getenv("GEKTUS_MEMORY_GOGC") != "" || os.Getenv("GEKTUS_MEMORY_LIMIT_MIB") != "" {
		gc := memoryInt(t, "GEKTUS_MEMORY_GOGC", -1, -1, 100)
		limit := memoryInt(t, "GEKTUS_MEMORY_LIMIT_MIB", 70, 70, 128)
		setMemoryPolicy(gc, limit)
		measureMemory(t, time.Now(), "lte-policy", gc, limit)
	}
	var checks, fetches atomic.Uint64
	var generation atomic.Uint64
	source := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/generate_204":
			checks.Add(1)
			w.WriteHeader(http.StatusNoContent)
		case "/lte":
			fetches.Add(1)
			fmt.Fprintf(w, `{"proxies":[{"name":"LTE-A","type":"direct"},{"name":"LTE-B-%d","type":"direct"}]}`, generation.Load())
		default:
			http.NotFound(w, r)
		}
	}))
	defer source.Close()
	raw := config.DefaultRawConfig()
	raw.LogLevel = log.ERROR
	raw.ProxyProvider = map[string]map[string]any{"lte": {
		"type": "http", "url": source.URL + "/lte", "path": filepath.Join(home, "lte.yaml"),
		"interval": 3600, "proxy": "DIRECT", "health-check": map[string]any{
			"enable": true, "url": source.URL + "/generate_204", "interval": 120, "timeout": 2000, "lazy": false, "expected-status": "204",
		},
	}}
	raw.ProxyGroup = []map[string]any{{"name": "LTE", "type": "fallback", "use": []string{"lte"}}}
	raw.Rule = []string{"MATCH,LTE"}
	params := &SetupParams{Config: raw, ProfileID: "perf-lte"}
	start := time.Now()
	perfReading(start, "initialized", checks.Load())
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	perfReading(start, "applied", checks.Load())
	handleSetUiActive(false)
	handleSetScreenActive(false)
	perfReading(start, "idle-start", checks.Load())
	ticker := time.NewTicker(time.Minute)
	defer ticker.Stop()
	timer := time.NewTimer(duration)
	defer timer.Stop()
	for {
		select {
		case <-ticker.C:
			perfReading(start, "idle", checks.Load())
		case <-timer.C:
			perfReading(start, "idle-end", checks.Load())
			fmt.Printf("PERF provider-fetches-before-refresh=%d\n", fetches.Load())
			handleSetScreenActive(true)
			handleSetUiActive(true)
			time.Sleep(500 * time.Millisecond)
			perfReading(start, "ui-resumed", checks.Load())
			generation.Add(1)
			if err := tunnel.Providers()["lte"].Update(); err != nil {
				t.Fatal(err)
			}
			time.Sleep(500 * time.Millisecond)
			perfReading(start, "provider-refreshed", checks.Load())
			fmt.Printf("PERF provider-fetches-after-refresh=%d\n", fetches.Load())
			return
		}
	}
}

func TestPerfLoopback(t *testing.T) {
	if os.Getenv("GEKTUS_PERF_TRAFFIC") != "1" {
		t.Skip("set GEKTUS_PERF_TRAFFIC=1")
	}
	home := perfInit(t)
	params := perfProfile(t, home, 100, false)
	params.Config.Rule = []string{"MATCH,DIRECT"}
	params.Config.DNS.Enable = true
	params.Config.DNS.NameServer = []string{"rcode://success"}
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	handleSetUiActive(false)
	server, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer server.Close()
	go func() {
		conn, err := server.Accept()
		if err == nil {
			defer conn.Close()
			_, _ = io.Copy(conn, conn)
		}
	}()
	udpServer, err := net.ListenPacket("udp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer udpServer.Close()
	go func() {
		buffer := make([]byte, 1200)
		for {
			size, from, err := udpServer.ReadFrom(buffer)
			if err != nil {
				return
			}
			_, _ = udpServer.WriteTo(buffer[:size], from)
		}
	}()
	tcp, err := inner.HandleTcp(tunnel.Tunnel, server.Addr().String(), "")
	if err != nil {
		t.Fatal(err)
	}
	defer tcp.Close()
	udp, dest, err := inner.HandleUdp(tunnel.Tunnel, "udp4", udpServer.LocalAddr().String(), "")
	if err != nil {
		t.Fatal(err)
	}
	defer udp.Close()
	query := new(dns.Msg).SetQuestion("synthetic.test.", dns.TypeA)
	packed, err := query.Pack()
	if err != nil {
		t.Fatal(err)
	}
	start := time.Now()
	perfReading(start, "idle-start", 0)
	time.Sleep(30 * time.Second)
	perfReading(start, "idle-end", 0)
	tick := time.NewTicker(10 * time.Millisecond)
	defer tick.Stop()
	tcpBuf, udpBuf := make([]byte, 4096), make([]byte, 1200)
	var tcpBytes, udpBytes, dnsCount int
	active := time.Now()
	for time.Since(active) < 60*time.Second {
		<-tick.C
		deadline := time.Now().Add(2 * time.Second)
		_ = tcp.SetDeadline(deadline)
		_ = udp.SetDeadline(deadline)
		if _, err := tcp.Write(tcpBuf); err != nil {
			t.Fatal(err)
		}
		n, err := io.ReadFull(tcp, tcpBuf)
		if err != nil {
			t.Fatal(err)
		}
		tcpBytes += n * 2
		sent, err := udp.WriteTo(udpBuf, dest)
		if err != nil {
			t.Fatal(err)
		}
		received, _, err := udp.ReadFrom(udpBuf)
		if err != nil || received != sent {
			t.Fatalf("UDP echo %d bytes, %v", received, err)
		}
		udpBytes += sent + received
		if dnsCount*10 <= tcpBytes/(len(tcpBuf)*2) {
			raw, err := resolver.RelayDnsPacket(context.Background(), packed, nil)
			answer := new(dns.Msg)
			if err != nil || answer.Unpack(raw) != nil || answer.Rcode != dns.RcodeSuccess {
				t.Fatalf("DNS echo failed: %v", err)
			}
			dnsCount++
		}
	}
	perfReading(start, "traffic-end", 0)
	t.Logf("active_seconds=%.3f TCP_bytes_bidirectional=%d UDP_bytes_bidirectional=%d DNS_queries=%d", time.Since(active).Seconds(), tcpBytes, udpBytes, dnsCount)
}
