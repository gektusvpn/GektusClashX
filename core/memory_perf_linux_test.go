//go:build perf_diagnostics

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/netip"
	"os"
	"path/filepath"
	"runtime"
	"runtime/debug"
	"runtime/pprof"
	"strconv"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/geodata/router"
	"github.com/metacubex/mihomo/component/mmdb"
	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	R "github.com/metacubex/mihomo/rules/provider"
	"google.golang.org/protobuf/proto"
)

const (
	perfMiB           = 1024 * 1024
	perfRSSCeilingKiB = 512 * 1024
)

func setMemoryPolicy(gc, limit int) {
	debug.SetGCPercent(gc)
	debug.SetMemoryLimit(int64(limit) * perfMiB)
}

func memoryInt(t *testing.T, key string, fallback, min, max int) int {
	t.Helper()
	value := os.Getenv(key)
	if value == "" {
		return fallback
	}
	i, err := strconv.Atoi(value)
	if err != nil || i < min || i > max {
		t.Fatalf("invalid %s", key)
	}
	return i
}

func perfDomain(prefix string, category, i int) string {
	// A deterministic bijection across uint32 gives a less compressible
	// synthetic set than sequentially numbered labels.
	return fmt.Sprintf("%s-%d-%08x.example.test", prefix, category, uint32(i)*2654435761)
}

func TestPerfMemoryFixtures(t *testing.T) {
	root := os.Getenv("GEKTUS_MEMORY_MAKE_FIXTURES")
	if root == "" {
		t.Skip("set GEKTUS_MEMORY_MAKE_FIXTURES")
	}
	if err := os.MkdirAll(root, 0700); err != nil {
		t.Fatal(err)
	}
	for _, size := range []struct {
		name                          string
		categories, entries, ips, mrs int
	}{
		{"medium", 1, 12_000, 8_192, 10_000},
		{"mrs", 0, 0, 0, 100_000},
		{"geo", 5, 70_000, 32_768, 100_000},
	} {
		dir := filepath.Join(root, size.name)
		if err := os.MkdirAll(dir, 0700); err != nil {
			t.Fatal(err)
		}
		for shard := 0; shard < 2; shard++ {
			var text, compressed bytes.Buffer
			for i := 0; i < size.mrs; i++ {
				fmt.Fprintln(&text, perfDomain("mrs", shard, i))
			}
			if err := R.ConvertToMrs(text.Bytes(), P.Domain, P.TextRule, &compressed); err != nil {
				t.Fatal(err)
			}
			geoWrite(t, filepath.Join(dir, fmt.Sprintf("rules-%d.mrs", shard)), compressed.Bytes())
		}
		if size.categories == 0 {
			continue
		}
		sites := &router.GeoSiteList{}
		for category := 0; category < size.categories; category++ {
			site := &router.GeoSite{CountryCode: fmt.Sprintf("PERF%d", category)}
			for i := 0; i < size.entries; i++ {
				site.Domain = append(site.Domain, &router.Domain{Type: router.Domain_Full, Value: perfDomain("geo", category, i)})
			}
			sites.Entry = append(sites.Entry, site)
		}
		ipList := &router.GeoIPList{Entry: []*router.GeoIP{{CountryCode: "PERF"}}}
		for i := 0; i < size.ips; i++ {
			ipList.Entry[0].Cidr = append(ipList.Entry[0].Cidr, &router.CIDR{
				Ip: []byte{198, 18, byte(i >> 8), byte(i)}, Prefix: 32,
			})
		}
		for name, data := range map[string]proto.Message{"geosite.dat": sites, "geoip.dat": ipList} {
			encoded, err := proto.Marshal(data)
			if err != nil {
				t.Fatal(err)
			}
			geoWrite(t, filepath.Join(dir, name), encoded)
		}
	}
}

func memoryProfile(t *testing.T, home, fixtures, size string) *SetupParams {
	t.Helper()
	nodes := map[string]int{"small": 20, "medium": 300, "large": 3000, "mrs": 3000, "geo": 3000}[size]
	if nodes == 0 {
		t.Fatalf("unknown profile %q", size)
	}
	params := perfProfile(t, home, nodes, size != "small")
	raw := params.Config
	raw.DNS.Enable = true
	raw.DNS.NameServer = []string{"rcode://success"}
	raw.DNS.Fallback = nil
	// The synthetic test ASN covers localhost as well. Exempt only the
	// harness's echo targets, leaving the test GEO/MRS decisions in place.
	defer func() {
		raw.Rule = append([]string{"IP-CIDR,127.0.0.1/32,DIRECT,no-resolve"}, raw.Rule...)
	}()
	if size == "small" || size == "large" {
		return params
	}
	for i := 0; i < 2; i++ {
		name := "mrs" + strconv.Itoa(i)
		file := fmt.Sprintf("rules-%d.mrs", i)
		dest := filepath.Join(home, file)
		copyMemoryFixture(t, filepath.Join(fixtures, size, file), dest)
		raw.RuleProvider[name] = map[string]any{
			"type": "file", "path": dest,
			"format": "mrs", "behavior": "domain",
		}
		raw.Rule = append([]string{"RULE-SET," + name + ",REJECT"}, raw.Rule...)
	}
	if size == "mrs" {
		return params
	}
	for name, dest := range map[string]string{"geoip.dat": C.Path.GeoIP(), "geosite.dat": C.Path.GeoSite()} {
		copyMemoryFixture(t, filepath.Join(fixtures, size, name), dest)
	}
	geoWrite(t, C.Path.ASN(), maxMindGeoFixture("GeoLite2-ASN", ""))
	raw.GeodataMode = true
	categories := 1
	if size == "geo" {
		categories = 5
	}
	for i := 0; i < categories; i++ {
		raw.Rule = append([]string{fmt.Sprintf("GEOSITE,PERF%d,REJECT", i)}, raw.Rule...)
	}
	raw.Rule = append([]string{"GEOIP,PERF,REJECT,no-resolve", "IP-ASN,42,REJECT,no-resolve"}, raw.Rule...)
	return params
}

func copyMemoryFixture(t *testing.T, source, dest string) {
	t.Helper()
	reader, err := os.Open(source)
	if err != nil {
		t.Fatal(err)
	}
	defer reader.Close()
	writer, err := os.OpenFile(dest, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
	if err != nil {
		t.Fatal(err)
	}
	_, copyErr := io.Copy(writer, reader)
	closeErr := writer.Close()
	if copyErr != nil || closeErr != nil {
		t.Fatalf("fixture copy: %v, close: %v", copyErr, closeErr)
	}
}

func requireMemoryMatch(t *testing.T, ruleType C.RuleType, meta *C.Metadata) {
	t.Helper()
	for _, rule := range currentConfig.Rules {
		if rule.RuleType() == ruleType {
			if matched, route := rule.Match(meta, C.RuleMatchHelper{}); matched && route == "REJECT" {
				return
			}
		}
	}
	t.Fatalf("fixture did not exercise %v", ruleType)
}

func measureMemory(t *testing.T, start time.Time, phase string, gc, limit int) map[string]any {
	t.Helper()
	m := perfRuntimeReading(start, phase)
	wantGC := uint64(gc)
	for key, value := range map[string]uint64{
		"/gc/gogc:percent": wantGC, "/gc/gomemlimit:bytes": uint64(limit) * perfMiB,
	} {
		if m[key] != value {
			t.Fatalf("%s: got %v, want %d", key, m[key], value)
		}
	}
	for _, key := range []string{"/gc/limiter/last-enabled:gc-cycle", "/cpu/classes/gc/mark/assist:cpu-seconds",
		"/memory/classes/total:bytes", "/memory/classes/heap/released:bytes"} {
		if m[key] == nil {
			t.Fatalf("runtime metric unavailable: %s", key)
		}
	}
	if m["peak_rss_KiB"].(int64) > perfRSSCeilingKiB {
		t.Fatalf("diagnostic RSS stop at %d KiB", m["peak_rss_KiB"])
	}
	line, err := json.Marshal(m)
	if err != nil {
		t.Fatal(err)
	}
	fmt.Printf("MEM %s\n", line)
	return m
}

func memoryHeapProfile(t *testing.T, prefix, phase string) {
	t.Helper()
	memoryWriteProfile(t, prefix+"-"+phase+".heap.pprof", "heap")
}

func memoryWriteProfile(t *testing.T, path, kind string) {
	t.Helper()
	file, err := os.Create(path)
	if err != nil {
		t.Fatal(err)
	}
	err = pprof.Lookup(kind).WriteTo(file, 0)
	closeErr := file.Close()
	if err != nil || closeErr != nil {
		t.Fatalf("heap profile write: %v, close: %v", err, closeErr)
	}
}

func TestPerfMemoryPolicy(t *testing.T) {
	size := os.Getenv("GEKTUS_MEMORY_PROFILE")
	if size == "" {
		t.Skip("set GEKTUS_MEMORY_PROFILE")
	}
	gc := memoryInt(t, "GEKTUS_MEMORY_GOGC", -1, -1, 100)
	limit := memoryInt(t, "GEKTUS_MEMORY_LIMIT_MIB", 70, 70, 128)
	queries := memoryInt(t, "GEKTUS_MEMORY_SNAPSHOTS", 100, 1, 2000)
	cycles := memoryInt(t, "GEKTUS_MEMORY_CYCLES", 6, 1, 40)
	idle := time.Duration(memoryInt(t, "GEKTUS_MEMORY_IDLE_SECONDS", 2, 1, 3900)) * time.Second
	profilePrefix := os.Getenv("GEKTUS_MEMORY_PROFILE_PREFIX")
	home := perfInit(t)
	start := time.Now()
	measureMemory(t, start, "init-default", -1, 70)
	setMemoryPolicy(gc, limit)
	handleSetUiActive(false)
	handleSetScreenActive(false)
	sample := func(phase string) map[string]any { return measureMemory(t, start, phase, gc, limit) }
	params := memoryProfile(t, home, os.Getenv("GEKTUS_MEMORY_FIXTURES"), size)
	params.OperationID = "memory-0"
	sample("pre-apply")
	applyStart := time.Now()
	if err := setupConfig(params); err != nil {
		t.Fatal(err)
	}
	t.Logf("profile=%s apply_ns=%d", size, time.Since(applyStart).Nanoseconds())
	if size == "medium" || size == "mrs" || size == "geo" {
		for i := 0; i < 2; i++ {
			requireMemoryMatch(t, C.RuleSet, &C.Metadata{Host: perfDomain("mrs", i, 0)})
		}
	}
	if size == "medium" || size == "geo" {
		categories := 1
		if size == "geo" {
			categories = 5
		}
		for i := 0; i < categories; i++ {
			requireMemoryMatch(t, C.GEOSITE, &C.Metadata{Host: perfDomain("geo", i, 0)})
		}
		requireMemoryMatch(t, C.GEOIP, &C.Metadata{DstIP: netip.MustParseAddr("198.18.0.1")})
		if asn, _ := mmdb.LookupASN(netip.MustParseAddr("1.2.3.4").AsSlice()); asn != "42" {
			t.Fatalf("MMDB fixture did not match, ASN %q", asn)
		}
	}
	sample("applied")
	time.Sleep(idle)
	sample("idle")
	if profilePrefix != "" {
		memoryHeapProfile(t, profilePrefix, "idle")
	}
	sample("load-start")
	repeats, sumNs := 0, int64(0)
	token := ""
	for i := 0; i < queries; i++ {
		queryStart := time.Now()
		reply, err := readProxySnapshot(token)
		if err != nil {
			t.Fatal(err)
		}
		token = reply.Snapshot
		if reply.Unmodified {
			repeats++
		}
		sumNs += time.Since(queryStart).Nanoseconds()
		if i > 0 && i%100 == 0 {
			sample(fmt.Sprintf("snapshot-%d", i))
		}
	}
	if repeats != queries-1 {
		t.Fatalf("profile changed during stable snapshot phase: %d/%d unchanged", repeats, queries)
	}
	sample("load-end")
	t.Logf("snapshots=%d not_modified=%d snapshot_mean_ns=%d", queries, repeats, sumNs/int64(queries))
	if os.Getenv("GEKTUS_MEMORY_TRAFFIC") == "1" {
		sample("traffic-start")
		runMemoryTraffic(t)
		sample("traffic-end")
	}
	for i := 0; i < cycles; i++ {
		next := *params
		next.ProfileID = []string{"memory-A", "memory-B"}[i%2]
		next.OperationID = "memory-cycle-" + strconv.Itoa(i)
		if err := setupConfig(&next); err != nil {
			t.Fatal(err)
		}
		sample(fmt.Sprintf("apply-cycle-%02d", i+1))
	}
	time.Sleep(time.Second)
	sample("settled")
	if profilePrefix != "" {
		memoryHeapProfile(t, profilePrefix, "settled")
		// This isolated diagnostic arm answers reachability questions only.
		// It runs after the ordinary samples and is excluded from comparisons.
		runtime.GC()
		sample("after-explicit-gc")
		memoryHeapProfile(t, profilePrefix, "after-explicit-gc")
	}
	if os.Getenv("GEKTUS_MEMORY_LEGACY_APPLY") == "1" {
		sample("legacy-before")
		params.OperationID = ""
		if err := setupConfig(params); err != nil {
			t.Fatal(err)
		}
		time.Sleep(time.Second)
		sample("legacy-after")
	}
}
