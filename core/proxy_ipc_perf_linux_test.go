//go:build perf_diagnostics

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strconv"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter/outbound"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func TestPerfProxySnapshotStability(t *testing.T) {
	for _, spec := range []struct {
		size  int
		mixed bool
	}{{10, false}, {1000, true}, {3000, true}} {
		t.Run(fmt.Sprint(spec.size), func(t *testing.T) {
			params := perfProfile(t, perfInit(t), spec.size, spec.mixed)
			if err := setupConfig(params); err != nil {
				t.Fatal(err)
			}
			time.Sleep(100 * time.Millisecond)
			reportProxyStability(t, 30, func(int) {})
		})
	}
	t.Run("LTE-refresh", func(t *testing.T) {
		f := newProviderPickFixture(t)
		cfg, _, _ := f.previous(t, f.params("fallback"))
		reportProxyStability(t, 30, func(i int) {
			switch i {
			case 10:
				f.feed.set(f.c.config("C"), f.b.config("B"))
			case 20:
				f.feed.set(f.a.config("A"), f.b.config("B"))
			default:
				return
			}
			if err := cfg.Providers["lte"].Update(); err != nil {
				t.Fatal(err)
			}
			cfg.Providers["lte"].HealthCheck()
		})
	})
}

func reportProxyStability(t *testing.T, count int, mutate func(int)) {
	t.Helper()
	var prev []byte
	var same, total int
	for i := 0; i < count; i++ {
		mutate(i)
		full, err := (ActionResult{Id: "fixed-for-comparison", Method: getProxiesMethod, Data: handleGetProxies()}).Json()
		if err != nil {
			t.Fatal(err)
		}
		if i != 0 && bytes.Equal(full, prev) {
			same++
		}
		total += len(full)
		prev = full
	}
	t.Logf("equal=%d compared=%d wire_bytes=%d", same, count-1, total)
}

func BenchmarkPerfConditionalProxyIPC(b *testing.B) {
	for _, mixed := range []bool{false, true} {
		for _, size := range []int{10, 100, 500, 1000, 3000} {
			b.Run(fmt.Sprintf("mixed=%t/proxies=%d", mixed, size), func(b *testing.B) {
				if err := setupConfig(perfProfile(b, perfInit(b), size, mixed)); err != nil {
					b.Fatal(err)
				}
				first, err := readProxySnapshot("")
				if err != nil {
					b.Fatal(err)
				}
				for _, mode := range []string{"baseline", "full", "unchanged", "sha256"} {
					b.Run(mode, func(b *testing.B) {
						var raw []byte
						for b.Loop() {
							switch mode {
							case "baseline":
								raw, err = (ActionResult{Id: "synthetic", Method: getProxiesMethod, Data: handleGetProxies()}).Json()
							case "full", "unchanged":
								token := ""
								if mode == "unchanged" {
									token = first.Snapshot
								}
								var snapshot proxySnapshotReply
								snapshot, err = readProxySnapshot(token)
								if err == nil {
									raw, err = (ActionResult{Id: "synthetic", Method: getProxiesMethod, Data: snapshot}).Json()
								}
							case "sha256":
								_ = proxySnapshotToken("fixed-process-and-revision", first.proxies)
							}
							if err != nil {
								b.Fatal(err)
							}
						}
						if len(raw) > 0 {
							b.ReportMetric(float64(len(raw)), "wire-B")
							if output := os.Getenv("GEKTUS_PERF_OUTPUT"); output != "" {
								name := fmt.Sprintf("ipc-mixed-%t-%d-%s.json", mixed, size, mode)
								if err := os.WriteFile(filepath.Join(output, name), raw, 0600); err != nil {
									b.Fatal(err)
								}
							}
						}
					})
				}
			})
		}
	}
}

func BenchmarkPerfConnectionsIPC(b *testing.B) {
	for _, size := range []int{0, 10, 100, 1000} {
		b.Run(fmt.Sprint(size), func(b *testing.B) {
			for i := 0; i < size; i++ {
				left, right := net.Pipe()
				direct := outbound.NewDirect()
				tracker := statistic.NewTCPTracker(outbound.NewConn(left, direct), statistic.DefaultManager,
					&C.Metadata{Host: "synthetic.test", DstPort: 443, NetWork: C.TCP}, nil, 123456, 654321, false)
				b.Cleanup(func() { _ = tracker.Close(); _ = right.Close() })
			}
			var raw []byte
			for b.Loop() {
				raw, _ = (ActionResult{Id: "synthetic", Method: getConnectionsMethod, Data: handleGetConnections()}).Json()
			}
			b.ReportMetric(float64(len(raw)), "wire-B")
		})
	}
}

func TestPerfConditionalProxySeries(t *testing.T) {
	count, err := strconv.Atoi(os.Getenv("GEKTUS_PROXY_IPC_COUNT"))
	if err != nil || count < 1 {
		t.Skip("set GEKTUS_PROXY_IPC_COUNT")
	}
	legacy := os.Getenv("GEKTUS_PROXY_IPC_LEGACY") == "1"
	home := perfInit(t)
	if err := setupConfig(perfProfile(t, home, 3000, true)); err != nil {
		t.Fatal(err)
	}
	handleSetUiActive(false)
	time.Sleep(3 * time.Second)
	start := time.Now()
	perfReading(start, "before", 0)
	var token string
	var full, unchanged, bytesOnWire, parts int
	for i := 0; i < count; i++ {
		result := ActionResult{Id: "fixed-for-comparison", Method: getProxiesMethod}
		if legacy {
			result.Data = handleGetProxies()
			full++
		} else {
			reply, err := readProxySnapshot(token)
			if err != nil {
				t.Fatal(err)
			}
			token = reply.Snapshot
			result.Data = reply
			if reply.Unmodified {
				unchanged++
			} else {
				full++
			}
		}
		payload, err := result.Json()
		if err != nil {
			t.Fatal(err)
		}
		n := len(payload)
		bytesOnWire += n
		parts += perfAidlParts(n)
	}
	perfReading(start, "after", 0)
	t.Logf("full=%d unchanged=%d bytes=%d estimated_parts=%d", full, unchanged, bytesOnWire, parts)
	time.Sleep(5 * time.Second)
	perfReading(start, "settled", 0)
}

// Mirrors the current binder chunk thresholds for an estimate. This does not
// measure Android transaction timing or parcel overhead.
func perfAidlParts(n int) int {
	switch {
	case n <= 100*1024:
		return 1
	case n <= 1024*1024:
		return (n + 65535) / 65536
	case n <= 10*1024*1024:
		return (n + 131071) / 131072
	default:
		return (n + 262143) / 262144
	}
}

func TestPerfConditionalLTESeries(t *testing.T) {
	f := newProviderPickFixture(t)
	cfg, _, _ := f.previous(t, f.params("fallback"))
	source := cfg.Providers["lte"]
	var token string
	var full, unchanged, wireBaseline, wireConditional, partsBaseline, partsConditional int
	for i := 0; i < 40; i++ {
		switch i {
		case 10, 20:
			target := "B"
			if i == 20 {
				target = ""
			}
			command, _ := json.Marshal(map[string]string{"group-name": "Auto", "proxy-name": target})
			confirmed := make(chan string, 1)
			handleChangeProxy(string(command), func(err string) { confirmed <- err })
			if err := <-confirmed; err != "" {
				t.Fatal(err)
			}
		case 30:
			f.feed.set(f.c.config("C"), f.b.config("B"))
			if err := source.Update(); err != nil {
				t.Fatal(err)
			}
			source.HealthCheck()
		}
		result := ActionResult{Id: "fixed-for-comparison", Method: getProxiesMethod, Data: handleGetProxies()}
		old, err := result.Json()
		if err != nil {
			t.Fatal(err)
		}
		reply, err := readProxySnapshot(token)
		if err != nil {
			t.Fatal(err)
		}
		token = reply.Snapshot
		result.Data = reply
		next, err := result.Json()
		if err != nil {
			t.Fatal(err)
		}
		wireBaseline += len(old)
		wireConditional += len(next)
		partsBaseline += perfAidlParts(len(old))
		partsConditional += perfAidlParts(len(next))
		if reply.Unmodified {
			unchanged++
		} else {
			full++
		}
	}
	t.Logf("full=%d unchanged=%d legacy_wire=%d conditional_wire=%d legacy_parts=%d conditional_parts=%d",
		full, unchanged, wireBaseline, wireConditional, partsBaseline, partsConditional)
}
