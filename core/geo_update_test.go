package main

import (
	"bytes"
	"compress/gzip"
	"context"
	"encoding/json"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/geodata"
	"github.com/metacubex/mihomo/component/geodata/router"
	"github.com/metacubex/mihomo/component/mmdb"
	"github.com/metacubex/mihomo/component/updater"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	"google.golang.org/protobuf/proto"
)

func geoHome(t *testing.T) {
	t.Helper()
	handleShutdown()
	old := C.Path.HomeDir()
	C.SetHomeDir(t.TempDir())
	t.Cleanup(func() {
		handleShutdown()
		C.SetHomeDir(old)
		geodata.ClearGeoSiteCache()
		geodata.ClearGeoIPCache()
	})
}

func siteDatabase(t testing.TB, category, domain string) []byte {
	t.Helper()
	data, err := proto.Marshal(&router.GeoSiteList{Entry: []*router.GeoSite{{
		CountryCode: category, Domain: []*router.Domain{{Type: router.Domain_Full, Value: domain}},
	}}})
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func geoIPDatabase(t testing.TB) []byte {
	t.Helper()
	data, err := proto.Marshal(&router.GeoIPList{Entry: []*router.GeoIP{{
		CountryCode: "TEST", Cidr: []*router.CIDR{{Ip: []byte{192, 0, 2, 0}, Prefix: 24}},
	}}})
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func geoWrite(t testing.TB, path string, data []byte) {
	t.Helper()
	if err := os.WriteFile(path, data, 0600); err != nil {
		t.Fatal(err)
	}
}

func requireGeoFile(t testing.TB, path string, data []byte) {
	t.Helper()
	actual, err := os.ReadFile(path)
	if err != nil || !bytes.Equal(actual, data) {
		t.Fatalf("database contents changed unexpectedly: %v", err)
	}
	files, err := filepath.Glob(filepath.Join(filepath.Dir(path), "."+filepath.Base(path)+".geo-*"))
	if err != nil || len(files) != 0 {
		t.Fatalf("staging files left over: %v, %v", files, err)
	}
}

func geoServer(t testing.TB, handler http.HandlerFunc) *httptest.Server {
	t.Helper()
	server := httptest.NewServer(handler)
	t.Cleanup(server.Close)
	return server
}

func serveGeoBytes(t testing.TB, data []byte) *httptest.Server {
	t.Helper()
	return geoServer(t, func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write(data) })
}

func publishSiteURL(url string, categories ...string) {
	geodata.SetGeoSiteUrl(url)
	geodata.PublishSources(geodata.Requirements{Site: categories})
}

func TestGeoSiteUpdateRejectsBrokenDownloads(t *testing.T) {
	geoHome(t)
	path := C.Path.GeoSite()
	old := siteDatabase(t, "TEST", "old.example")
	next := siteDatabase(t, "TEST", "new.example")
	geoWrite(t, path, old)
	for _, tc := range []struct {
		name   string
		status int
		body   []byte
	}{
		{"empty", 200, nil}, {"html", 200, []byte("<html>not a database</html>")},
		{"json", 200, []byte("{}")}, {"truncated", 200, next[:len(next)-1]},
		{"wrong DAT format", 200, geoIPDatabase(t)}, {"missing category", 200, siteDatabase(t, "OTHER", "other.example")},
		{"malformed record", 200, siteDatabase(t, "TEST", "")}, {"HTTP error", 502, next},
		{"partial HTTP", 206, next},
	} {
		t.Run(tc.name, func(t *testing.T) {
			server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(tc.status); _, _ = w.Write(tc.body) })
			publishSiteURL(server.URL, "TEST")
			if err := updater.UpdateGeoSite(); err == nil {
				t.Fatal("invalid candidate accepted")
			}
			requireGeoFile(t, path, old)
		})
	}
	t.Run("connection interrupted", func(t *testing.T) {
		server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
			conn, rw, err := w.(http.Hijacker).Hijack()
			if err != nil {
				return
			}
			defer conn.Close()
			_, _ = io.WriteString(rw, "HTTP/1.1 200 OK\r\nContent-Length: 1000\r\n\r\n")
			_, _ = rw.Write(next)
			_ = rw.Flush()
		})
		publishSiteURL(server.URL, "TEST")
		if err := updater.UpdateGeoSite(); err == nil {
			t.Fatal("truncated HTTP response accepted")
		}
		requireGeoFile(t, path, old)
	})
	t.Run("Content-Length limit", func(t *testing.T) {
		server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
			w.Header().Set("Content-Length", "268435457")
			w.WriteHeader(http.StatusOK)
		})
		publishSiteURL(server.URL, "TEST")
		if err := updater.UpdateGeoSite(); err == nil {
			t.Fatal("oversized response accepted")
		}
		requireGeoFile(t, path, old)
	})
	if err := geodata.InitGeoSite(); err != nil {
		t.Fatal(err)
	}
	cached, err := geodata.LoadGeoSiteMatcher("TEST")
	if err != nil || !cached.ApplyDomain("old.example") {
		t.Fatalf("could not load old rule: %v", err)
	}
	server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Encoding", "gzip")
		gzipWriter := gzip.NewWriter(w)
		_, _ = gzipWriter.Write(next)
		_ = gzipWriter.Close()
	})
	publishSiteURL(server.URL, "TEST")
	if err := updater.UpdateGeoSite(); err != nil {
		t.Fatal(err)
	}
	requireGeoFile(t, path, next)
	current, err := geodata.LoadGeoSiteMatcher("TEST")
	if err != nil || !current.ApplyDomain("new.example") || !cached.ApplyDomain("old.example") {
		t.Fatalf("matcher publication affected an existing reader: %v", err)
	}
}

func TestGeoUpdateRejectsStaleURLAndConcurrentProfile(t *testing.T) {
	geoHome(t)
	path := C.Path.GeoSite()
	old, newer := siteDatabase(t, "TEST", "old.example"), siteDatabase(t, "TEST", "newer.example")
	geoWrite(t, path, old)
	started, release := make(chan struct{}), make(chan struct{})
	var done sync.Once
	unblock := func() { done.Do(func() { close(release) }) }
	defer unblock()
	slow := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		close(started)
		<-release
		_, _ = w.Write(siteDatabase(t, "TEST", "obsolete.example"))
	})
	// Always release the handler before the server's cleanup closes it.
	t.Cleanup(unblock)
	publishSiteURL(slow.URL, "TEST")
	result := make(chan error, 1)
	go func() { result <- updater.UpdateGeoSite() }()
	<-started
	server := serveGeoBytes(t, newer)
	publishSiteURL(server.URL, "TEST")
	unblock()
	if err := <-result; err == nil || !strings.Contains(err.Error(), "configuration changed") {
		t.Fatalf("old download result: %v", err)
	}
	requireGeoFile(t, path, old)
	unlock := geodata.LockProfileChange()
	err := updater.UpdateGeoSite()
	unlock()
	if err == nil || !strings.Contains(err.Error(), "profile changing") {
		t.Fatalf("concurrent profile result: %v", err)
	}
	requireGeoFile(t, path, old)
	if err := updater.UpdateGeoSite(); err != nil {
		t.Fatal(err)
	}
	requireGeoFile(t, path, newer)
}

func TestGeoConcurrentUpdatesAndReaders(t *testing.T) {
	geoHome(t)
	site, ip := siteDatabase(t, "TEST", "new.example"), geoIPDatabase(t)
	path := C.Path.GeoSite()
	geoWrite(t, path, siteDatabase(t, "TEST", "old.example"))
	geoWrite(t, C.Path.GeoIP(), ip)
	geodata.SetGeoSiteUrl(serveGeoBytes(t, site).URL)
	geodata.SetGeoIpUrl(serveGeoBytes(t, ip).URL)
	geodata.PublishSources(geodata.Requirements{Site: []string{"TEST"}, IP: []string{"TEST"}})
	var group sync.WaitGroup
	for _, task := range []func() error{
		updater.UpdateGeoSite, updater.UpdateGeoSite, updater.UpdateGeoIp,
		func() error {
			for i := 0; i < 80; i++ {
				matcher, err := geodata.LoadGeoSiteMatcher("TEST")
				if err != nil {
					return err
				}
				if !matcher.ApplyDomain("old.example") && !matcher.ApplyDomain("new.example") {
					t.Error("reader observed an incomplete database")
				}
			}
			return nil
		},
	} {
		group.Add(1)
		go func(run func() error) {
			defer group.Done()
			if err := run(); err != nil {
				t.Error(err)
			}
		}(task)
	}
	group.Wait()
	requireGeoFile(t, path, site)
	requireGeoFile(t, C.Path.GeoIP(), ip)
}

func TestGeoFailedInitialLoadAndQuickStart(t *testing.T) {
	geoHome(t)
	var response struct {
		sync.RWMutex
		data []byte
	}
	server := geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		response.RLock()
		defer response.RUnlock()
		_, _ = w.Write(response.data)
	})
	set := func(data []byte) { response.Lock(); response.data = data; response.Unlock() }
	raw := config.DefaultRawConfig()
	raw.GeoXUrl.GeoSite = server.URL
	raw.Rule = []string{"GEOSITE,custom,DIRECT"}
	params := SetupParams{Config: raw, ProfileID: "geo-fixture"}
	snapshot, err := json.Marshal(params)
	if err != nil {
		t.Fatal(err)
	}
	init, err := json.Marshal(InitParams{HomeDir: C.Path.HomeDir(), Version: 1})
	if err != nil {
		t.Fatal(err)
	}
	set([]byte("invalid"))
	if result := handleQuickStart(string(init), snapshot, "{}"); result == "" || currentConfig != nil {
		t.Fatalf("invalid first load: %q", result)
	}
	if _, err := os.Stat(C.Path.GeoSite()); !os.IsNotExist(err) {
		t.Fatalf("corrupt database installed: %v", err)
	}
	valid := siteDatabase(t, "CUSTOM", "active.example")
	set(valid)
	if result := handleQuickStart(string(init), snapshot, "{}"); result != "" {
		t.Fatal(result)
	}
	set(siteDatabase(t, "OTHER", "different.example"))
	if err := updater.UpdateGeoSite(); err == nil {
		t.Fatal("confirmed profile requirements were ignored")
	}
	requireGeoFile(t, C.Path.GeoSite(), valid)
	handleShutdown()
	if result := handleQuickStart(string(init), snapshot, "{}"); result != "" {
		t.Fatal(result)
	}
	matcher, err := geodata.LoadGeoSiteMatcher("custom")
	if err != nil || !matcher.ApplyDomain("active.example") {
		t.Fatalf("autonomous rule changed: %v", err)
	}
}

// Single-record MaxMind fixture. The left IPv4 branch points to the first
// data record. The right branch points at the "not found" sentinel.
func maxMindGeoFixture(databaseType, country string) []byte {
	var data bytes.Buffer
	data.Write([]byte{0, 0, 17, 0, 0, 1})
	data.Write(make([]byte, 16))
	writeString := func(s string) { data.WriteByte(0x40 | byte(len(s))); data.WriteString(s) }
	data.WriteByte(0xe1)
	if databaseType == "GeoLite2-ASN" {
		writeString("autonomous_system_number")
		data.Write([]byte{0xc1, 42})
	} else {
		writeString("country")
		data.WriteByte(0xe1)
		writeString("iso_code")
		writeString(country)
	}
	data.WriteString("\xab\xcd\xefMaxMind.com")
	data.WriteByte(0xe7)
	writeString("node_count")
	data.Write([]byte{0xc1, 1})
	writeString("record_size")
	data.Write([]byte{0xa1, 24})
	writeString("ip_version")
	data.Write([]byte{0xa1, 4})
	writeString("database_type")
	writeString(databaseType)
	writeString("description")
	data.WriteByte(0xe1)
	writeString("en")
	writeString("fixture")
	writeString("binary_format_major_version")
	data.Write([]byte{0xa1, 2})
	writeString("binary_format_minor_version")
	data.Write([]byte{0xa0})
	return data.Bytes()
}

func TestGeoMMDBRoleAndLiveLookup(t *testing.T) {
	geoHome(t)
	old := maxMindGeoFixture("GeoLite2-Country", "US")
	next := maxMindGeoFixture("GeoLite2-Country", "CA")
	asn := maxMindGeoFixture("GeoLite2-ASN", "")
	path := C.Path.MMDB()
	geoWrite(t, path, old)
	geodata.SetMmdbUrl(serveGeoBytes(t, asn).URL)
	geodata.PublishSources(geodata.Requirements{})
	if err := updater.UpdateMMDB(); err == nil {
		t.Fatal("ASN accepted as a country database")
	}
	requireGeoFile(t, path, old)
	geodata.SetASNUrl(serveGeoBytes(t, asn).URL)
	geodata.SetMmdbUrl(serveGeoBytes(t, next).URL)
	geodata.PublishSources(geodata.Requirements{})
	if err := updater.UpdateASN(); err != nil {
		t.Fatal(err)
	}
	if got, _ := mmdb.LookupASN(net.ParseIP("1.2.3.4")); got != "42" {
		t.Fatalf("ASN lookup %q", got)
	}
	ip := net.ParseIP("1.2.3.4")
	mmdb.ReloadIP()
	if got := mmdb.LookupCode(ip); len(got) != 1 || got[0] != "us" {
		t.Fatalf("country lookup %q", got)
	}
	var group sync.WaitGroup
	group.Add(1)
	go func() {
		defer group.Done()
		for i := 0; i < 1000; i++ {
			if got := mmdb.LookupCode(ip); len(got) != 1 || (got[0] != "us" && got[0] != "ca") {
				t.Errorf("incomplete live reader: %q", got)
			}
		}
	}()
	err := geodata.UpdateGeoFile(context.Background(), geodata.CountryFile)
	group.Wait()
	if err != nil {
		t.Fatal(err)
	}
	requireGeoFile(t, path, next)
	if got := mmdb.LookupCode(ip); len(got) != 1 || got[0] != "ca" {
		t.Fatalf("new country lookup %q", got)
	}
}

func TestGeoAutomaticUpdateUsesSafeInstall(t *testing.T) {
	geoHome(t)
	path := C.Path.GeoSite()
	old := siteDatabase(t, "TEST", "old.example")
	next := siteDatabase(t, "TEST", "scheduled.example")
	geoWrite(t, path, old)
	stale := time.Now().Add(-2 * time.Hour)
	if err := os.Chtimes(path, stale, stale); err != nil {
		t.Fatal(err)
	}
	server := serveGeoBytes(t, next)
	raw := config.DefaultRawConfig()
	raw.GeoAutoUpdate, raw.GeoUpdateInterval = true, 1
	raw.GeoXUrl = config.RawGeoXUrl{GeoSite: server.URL}
	raw.Rule = []string{"GEOSITE,test,DIRECT"}
	if err := setupConfig(&SetupParams{Config: raw, ProfileID: "auto-geo"}); err != nil {
		t.Fatal(err)
	}
	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		if data, err := os.ReadFile(path); err == nil && bytes.Equal(data, next) {
			requireGeoFile(t, path, next)
			return
		}
		time.Sleep(time.Millisecond)
	}
	t.Fatal("native scheduler did not install the verified candidate")
}

func TestGeoUpdatePreservesHeldPick(t *testing.T) {
	geoHome(t)
	f := newPickFixture(t)
	f.previous(t, "fallback", true)
	params := f.params("fallback")
	candidate := preparePickFixture(t, params)
	publishPickFixture(t, params, candidate)
	expectPick(t, candidate, "B")

	next := siteDatabase(t, "TEST", "new.example")
	server := serveGeoBytes(t, next)
	publishSiteURL(server.URL, "TEST")
	if err := updater.UpdateGeoSite(); err != nil {
		t.Fatal(err)
	}
	if currentConfig != candidate {
		t.Fatal("GEO update reapplied the profile")
	}
	expectPick(t, candidate, "B")
	group := automaticGroupOf(candidate.Proxies["Auto"])
	if pin, _ := group.AutomaticSelection(); pin != "" {
		t.Fatal("GEO update changed the manual selection")
	}
}

func TestGeoLiveDATRulesAndDNSMatcherAfterUpdate(t *testing.T) {
	geoHome(t)
	geoWrite(t, C.Path.GeoSite(), siteDatabase(t, "TEST", "old.example"))
	site := serveGeoBytes(t, siteDatabase(t, "TEST", "new.example"))
	oldIP := geoIPDatabase(t)
	var list router.GeoIPList
	if err := proto.Unmarshal(oldIP, &list); err != nil {
		t.Fatal(err)
	}
	list.Entry[0].Cidr[0].Ip = []byte{198, 51, 100, 0}
	newIP, err := proto.Marshal(&list)
	if err != nil {
		t.Fatal(err)
	}
	geoWrite(t, C.Path.GeoIP(), oldIP)
	raw := config.DefaultRawConfig()
	raw.GeodataMode = true
	raw.GeoXUrl.GeoSite = site.URL
	raw.GeoXUrl.GeoIp = serveGeoBytes(t, newIP).URL
	raw.Rule = []string{"GEOSITE,test,DIRECT", "GEOIP,test,REJECT,no-resolve"}
	raw.DNS.Fallback = []string{"1.1.1.1"}
	raw.DNS.FallbackFilter.GeoSite = []string{"test"}
	raw.DNS.FallbackFilter.GeoIPCode = "test"
	if err := setupConfig(&SetupParams{Config: raw}); err != nil {
		t.Fatal(err)
	}
	applied := currentConfig
	rule := applied.Rules[0]
	ipRule := applied.Rules[1]
	matcher := applied.DNS.FallbackDomainFilter[0]
	oldHost, newHost := &C.Metadata{Host: "old.example"}, &C.Metadata{Host: "new.example"}
	if yes, _ := rule.Match(oldHost, C.RuleMatchHelper{}); !yes || !matcher.MatchDomain("old.example") {
		t.Fatal("old domain did not match")
	}
	ipMatch := func(ip netip.Addr) bool {
		yes, _ := ipRule.Match(&C.Metadata{DstIP: ip}, C.RuleMatchHelper{})
		return yes
	}
	if !ipMatch(netip.MustParseAddr("192.0.2.1")) {
		t.Fatal("old IP did not match")
	}
	if err := updater.UpdateGeoSite(); err != nil {
		t.Fatal(err)
	}
	if err := updater.UpdateGeoIp(); err != nil {
		t.Fatal(err)
	}
	if yes, _ := rule.Match(newHost, C.RuleMatchHelper{}); !yes || !matcher.MatchDomain("new.example") {
		t.Fatal("live rule or DNS matcher did not switch")
	}
	if yes, _ := rule.Match(oldHost, C.RuleMatchHelper{}); yes || matcher.MatchDomain("old.example") {
		t.Fatal("stale domain matched")
	}
	if !ipMatch(netip.MustParseAddr("198.51.100.1")) || ipMatch(netip.MustParseAddr("192.0.2.1")) || currentConfig != applied {
		t.Fatal("live IP rule did not switch")
	}
}
