package main

import (
	"bytes"
	"net"
	"net/http"
	"os"
	"testing"

	"github.com/metacubex/mihomo/component/geodata"
	"github.com/metacubex/mihomo/component/mmdb"
	"github.com/metacubex/mihomo/component/updater"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
)

func TestGeoBundledMetaDBOffline(t *testing.T) {
	geoHome(t)
	data, err := os.ReadFile("../assets/data/geoip.metadb")
	if err != nil {
		t.Fatal(err)
	}
	path := C.Path.MMDB()
	geoWrite(t, path, data)
	mode, url := geodata.GeodataMode(), geodata.MmdbUrl()
	defer geodata.SetGeodataMode(mode)
	defer geodata.SetMmdbUrl(url)
	raw := config.DefaultRawConfig()
	raw.GeodataMode = false
	raw.DNS.Fallback = []string{"rcode://success"}
	raw.GeoXUrl.Mmdb = geoServer(t, func(w http.ResponseWriter, _ *http.Request) {
		t.Error("unexpected repair download for bundled database")
		w.WriteHeader(http.StatusServiceUnavailable)
	}).URL
	if err := setupConfig(&SetupParams{Config: raw, ProfileID: "bundled-geoip"}); err != nil {
		t.Fatal(err)
	}
	if len(currentConfig.DNS.FallbackIPFilter) == 0 {
		t.Fatal("GeoIP DNS fallback filter missing")
	}
	if codes := mmdb.LookupCode(net.ParseIP("1.1.1.1")); len(codes) == 0 {
		t.Fatal("no GeoIP result from bundled database")
	}
	requireGeoFile(t, path, data)
}

func withoutDescription(data []byte) []byte {
	return bytes.Replace(data, []byte("\xe1\x42en\x47fixture"), []byte{0xe0}, 1)
}

// The first branch returns ["us", "us"]. The second branch and the
// second array element both refer to the first inline string at offset 2.
func metaGeoFixture() []byte {
	data := withoutDescription(maxMindGeoFixture("Meta-geoip0", ""))
	metadata := data[bytes.Index(data, []byte("\xab\xcd\xefMaxMind.com")):]
	data[5] = 19
	return bytes.Join([][]byte{data[:22], {2, 4, 0x42, 'u', 's', 0x20, 2}, metadata}, nil)
}

func TestGeoMetaDBUpdateAndCorruption(t *testing.T) {
	geoHome(t)
	path := C.Path.MMDB()
	old := maxMindGeoFixture("GeoLite2-Country", "CA")
	geoWrite(t, path, old)
	url := geodata.MmdbUrl()
	defer geodata.SetMmdbUrl(url)
	update := func(t *testing.T, data []byte) error {
		geodata.SetMmdbUrl(serveGeoBytes(t, data).URL)
		geodata.PublishSources(geodata.Requirements{})
		return updater.UpdateMMDB()
	}
	good := metaGeoFixture()
	if err := update(t, good); err != nil {
		t.Fatal(err)
	}
	requireGeoFile(t, path, good)
	for ip, count := range map[string]int{"1.2.3.4": 2, "192.0.2.1": 1} {
		codes := mmdb.LookupCode(net.ParseIP(ip))
		if len(codes) != count || codes[0] != "us" || codes[count-1] != "us" {
			t.Fatalf("unexpected lookup for %s: %q", ip, codes)
		}
	}

	mutate := func(index int, value byte) []byte {
		data := bytes.Clone(good)
		data[index] = value
		return data
	}
	for name, bad := range map[string][]byte{
		"tree points into string":               mutate(5, 20),
		"tree out of bounds":                    mutate(5, 255),
		"separator":                             mutate(6, 1),
		"unreachable root":                      mutate(2, 19),
		"truncated array":                       mutate(22, 3),
		"invalid UTF-8":                         mutate(25, 0xff),
		"pointer into string":                   mutate(28, 3),
		"pointer to array":                      mutate(28, 0),
		"pointer to itself":                     mutate(28, 5),
		"pointer out of bounds":                 mutate(28, 255),
		"version":                               bytes.Replace(good, []byte("major_version\xa1\x02"), []byte("major_version\xa1\x03"), 1),
		"map instead of Meta string":            maxMindGeoFixture("Meta-geoip0", "US"),
		"ordinary database without description": withoutDescription(old),
	} {
		t.Run(name, func(t *testing.T) {
			if err := update(t, bad); err == nil {
				t.Fatal("invalid database accepted")
			}
			requireGeoFile(t, path, good)
		})
	}
}
