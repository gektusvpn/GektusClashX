package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	rp "github.com/metacubex/mihomo/rules/provider"
	"github.com/metacubex/mihomo/tunnel"
)

const noSelectedProfile = `{"config":{},"snapshot-key":"empty-ui"}`

func TestFirstProfileImportUsesCandidateProxy(t *testing.T) {
	geoHome(t)
	if result := handleSetupConfig([]byte(noSelectedProfile)); result != "" {
		t.Fatal(result)
	}
	placeholder := currentConfig

	var direct, named, lte atomic.Int32
	var broken atomic.Bool
	var mrs bytes.Buffer
	if err := rp.ConvertToMrs([]byte("+.blocked.test\n"), P.Domain, P.TextRule, &mrs); err != nil {
		t.Fatal(err)
	}
	origin := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/lte" {
			lte.Add(1)
			_, _ = fmt.Fprint(w, "proxies: [{name: LTE, type: direct}]\n")
			return
		}
		direct.Add(1)
		http.Error(w, "use the configured proxy", http.StatusForbidden)
	})
	proxy := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect || r.Host != strings.TrimPrefix(origin.URL, "http://") {
			http.Error(w, "unexpected proxy request", http.StatusBadRequest)
			return
		}
		conn, rw, err := w.(http.Hijacker).Hijack()
		if err != nil {
			return
		}
		defer conn.Close()
		_ = conn.SetDeadline(time.Now().Add(3 * time.Second))
		_, _ = rw.WriteString("HTTP/1.1 200 Connection Established\r\n\r\n")
		_ = rw.Flush()
		req, err := http.ReadRequest(bufio.NewReader(rw))
		if err != nil {
			return
		}
		defer req.Body.Close()
		named.Add(1)
		var body []byte
		status := "200 OK"
		headers := ""
		switch {
		case req.Header.Get("Authorization") != "Bearer local-fixture":
			status = "403 Forbidden"
		case req.URL.Path == "/redirect":
			status = "302 Found"
			headers = "Location: /rules.text\r\n"
		case req.URL.Path == "/rules.text":
			body = []byte("blocked.test\n")
		case req.URL.Path == "/rules.yaml":
			body = []byte("payload:\n  - '+.blocked.test'\n")
		case req.URL.Path == "/rules.mrs" && !broken.Load():
			body = mrs.Bytes()
		case req.URL.Path == "/http-proxies":
			body = []byte("proxies: [{name: Extra, type: direct}]\n")
		default:
			body = []byte("<html>invalid</html>")
		}
		_, _ = fmt.Fprintf(rw, "HTTP/1.1 %s\r\n%sContent-Length: %d\r\nConnection: close\r\n\r\n", status, headers, len(body))
		_, _ = rw.Write(body)
		_ = rw.Flush()
	})
	proxyURL, _ := url.Parse(proxy.URL)
	port, _ := strconv.Atoi(proxyURL.Port())
	provider := func(path, format, route, endpoint string) map[string]any {
		return map[string]any{
			"type": "http", "behavior": "domain", "format": format, "path": path,
			"proxy": route, "url": origin.URL + endpoint,
			"header": map[string][]string{"Authorization": {"Bearer local-fixture"}},
		}
	}
	config := map[string]any{
		"proxies": []map[string]any{
			{"name": "fetch", "type": "http", "server": proxyURL.Hostname(), "port": port},
		},
		"proxy-groups": []map[string]any{
			{"name": "nested", "type": "select", "proxies": []string{"group"}},
			{"name": "group", "type": "select", "proxies": []string{"fetch"}},
			{"name": "feed-group", "type": "select", "use": []string{"lte", "named"}},
		},
		"proxy-providers": map[string]any{
			"lte":   provider("./lte.yaml", "yaml", "DIRECT", "/lte"),
			"named": provider("./extra.yaml", "yaml", "nested", "/http-proxies"),
		},
		"rule-providers": map[string]any{
			"text": provider("./rules.text", "text", "fetch", "/redirect"),
			"yaml": provider("./rules.yaml", "yaml", "group", "/rules.yaml"),
			"mrs":  provider("./rules.mrs", "mrs", "nested", "/rules.mrs"),
		},
		"rule": []string{"RULE-SET,text,REJECT", "RULE-SET,yaml,REJECT", "RULE-SET,mrs,REJECT", "MATCH,feed-group"},
	}
	apply := func(id string) []byte {
		t.Helper()
		request, err := json.Marshal(map[string]any{"profile-id": "first", "operation-id": id, "config": config})
		if err != nil {
			t.Fatal(err)
		}
		return request
	}
	prefix := fmt.Sprintf("import-%d", time.Now().UnixNano())
	broken.Store(true)
	if result := handleSetupConfig(apply(prefix + "-bad")); !strings.Contains(result, "MRS provider mrs") {
		t.Fatalf("first import must reach the configured proxy and reject the invalid MRS: %q", result)
	}
	if currentConfig != placeholder || tunnel.Proxies()["fetch"] != nil || appliedOperation != "" {
		t.Fatal("failed first import published the candidate")
	}
	files := []string{"lte.yaml", "extra.yaml", "rules.text", "rules.yaml", "rules.mrs"}
	for _, path := range files {
		if _, err := os.Stat(filepath.Join(C.Path.HomeDir(), path)); !os.IsNotExist(err) {
			t.Fatalf("failed first import left %s: %v", path, err)
		}
	}
	broken.Store(false)
	request := apply(prefix + "-retry")
	if result := handleSetupConfig(request); result != "" {
		t.Fatal(result)
	}
	for _, path := range files {
		if info, err := os.Stat(filepath.Join(C.Path.HomeDir(), path)); err != nil || info.Size() == 0 {
			t.Fatalf("missing prepared cache %s: %v", path, err)
		}
	}
	if direct.Load() != 0 || named.Load() != 10 || lte.Load() != 2 {
		t.Fatalf("unexpected downloads through DIRECT, named proxy, LTE: %d, %d, %d", direct.Load(), named.Load(), lte.Load())
	}
	current := currentConfig
	if result := handleSetupConfig(request); result != "" || currentConfig != current || named.Load() != 10 {
		t.Fatalf("delivery replay repeated the import: %q", result)
	}
	// While a real profile is selected, even with the VPN off, a provider
	// without a cache must never get its route from a same-named live proxy.
	newRule := provider("./new.text", "text", "fetch", "/rules.text")
	config["rule-providers"].(map[string]any)["text"] = newRule
	config["proxies"].([]map[string]any)[0]["port"] = 1
	if result := handleSetupConfig(apply(prefix + "-hot")); result == "" {
		t.Fatal("hot setup did not reject the unreachable candidate proxy")
	}
	if currentConfig != current || appliedOperation != prefix+"-retry" || named.Load() != 10 {
		t.Fatal("rejected hot setup accessed the previous proxy or published the candidate")
	}

	if result := handleSetupConfig([]byte(noSelectedProfile)); result != "" {
		t.Fatal(result)
	}
	config["proxies"].([]map[string]any)[0]["port"] = port
	for _, path := range files {
		if err := os.Remove(filepath.Join(C.Path.HomeDir(), path)); err != nil {
			t.Fatal(err)
		}
	}
	if result := handleSetupConfig(apply(prefix + "-reimport")); result != "" {
		t.Fatalf("failed to import after clearing selection: %s", result)
	}
	if direct.Load() != 0 || named.Load() != 14 || lte.Load() != 3 {
		t.Fatalf("re-import used the wrong route: %d, %d, %d", direct.Load(), named.Load(), lte.Load())
	}

	// A second profile has its own empty caches. Neither a same-named proxy
	// from the first profile nor a direct HTTP request may supply its rules.
	first := currentConfig
	second := func() []byte {
		data, err := json.Marshal(map[string]any{"profile-id": "second", "config": config})
		if err != nil {
			t.Fatal(err)
		}
		return data
	}
	config["rule-providers"] = map[string]any{
		"ads-all": provider("./ads-all.mrs", "mrs", "nested", "/rules.mrs"),
	}
	config["rule"] = []string{"RULE-SET,ads-all,REJECT", "MATCH,feed-group"}
	config["proxies"].([]map[string]any)[0]["port"] = 1
	if result := handleSetupConfig(second()); result == "" || currentConfig != first || named.Load() != 14 || direct.Load() != 0 {
		t.Fatalf("second profile used a different route or replaced the first: %q", result)
	}
	config["proxies"].([]map[string]any)[0]["port"] = port
	if result := handleSetupConfig(second()); result != "" {
		t.Fatalf("second profile could not bootstrap ads-all: %s", result)
	}
	if currentPickProfile.id != "second" || named.Load() != 15 || direct.Load() != 0 {
		t.Fatal("second profile did not activate through its configured proxy")
	}
	if result := handleSetupConfig(second()); result != "" || named.Load() != 15 {
		t.Fatalf("reapplying the profile did not reuse the prepared cache: %q", result)
	}

	// The subscription can also select a fallback group populated by a
	// proxy provider. Its private members must be available before rule I/O.
	feed := fmt.Sprintf("proxies: [{name: node, type: http, server: %s, port: %d}]\n", proxyURL.Hostname(), port)
	if err := os.WriteFile(filepath.Join(C.Path.HomeDir(), "nodes.yaml"), []byte(feed), 0600); err != nil {
		t.Fatal(err)
	}
	config["proxy-providers"] = map[string]any{"nodes": map[string]any{"type": "file", "path": "./nodes.yaml"}}
	config["proxy-groups"] = []map[string]any{
		{"name": "select", "type": "select", "proxies": []string{"auto"}},
		{"name": "auto", "type": "fallback", "use": []string{"nodes"}, "url": origin.URL, "interval": 0},
	}
	config["rule-providers"] = map[string]any{
		"ads-all": provider("./feed.mrs", "mrs", "select", "/rules.mrs"),
	}
	config["rule"] = []string{"RULE-SET,ads-all,REJECT", "MATCH,select"}
	if result := handleSetupConfig(second()); result != "" || named.Load() != 16 || direct.Load() != 0 {
		t.Fatalf("rule download through a prepared provider failed: %q", result)
	}
}

func TestFirstImportKeepsDNSListenerClosedOnResourceFailure(t *testing.T) {
	geoHome(t)
	if result := handleSetupConfig([]byte(noSelectedProfile)); result != "" {
		t.Fatal(result)
	}
	placeholder := currentConfig
	reserved, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	address := reserved.Addr().String()
	if err := reserved.Close(); err != nil {
		t.Fatal(err)
	}

	started := make(chan struct{})
	release := make(chan struct{})
	server := geoServer(t, func(w http.ResponseWriter, r *http.Request) {
		close(started)
		select {
		case <-release:
			http.Error(w, "broken fixture", http.StatusServiceUnavailable)
		case <-r.Context().Done():
		}
	})
	operation := fmt.Sprintf("listener-%d", time.Now().UnixNano())
	request := []byte(fmt.Sprintf(`{"profile-id":"listener-test","operation-id":%q,"config":{
	  "dns":{"enable":true,"listen":%q,"nameserver":["rcode://success"],"fallback-filter":{"geoip":false}},
	  "rule-providers":{"required":{"type":"http","format":"text","behavior":"domain","proxy":"DIRECT","url":%q}},
	  "rule":["RULE-SET,required,REJECT","MATCH,DIRECT"]
	}}`, operation, address, server.URL))
	result := make(chan string, 1)
	go func() { result <- handleSetupConfig(request) }()
	select {
	case <-started:
	case <-time.After(3 * time.Second):
		close(release)
		t.Fatal("provider setup did not reach HTTP")
	}
	// Hold the failed HTTP request while probing the candidate DNS port.
	deadline := time.Now().Add(100 * time.Millisecond)
	listened := false
	for time.Now().Before(deadline) {
		conn, err := net.DialTimeout("tcp", address, 20*time.Millisecond)
		if err == nil {
			_ = conn.Close()
			listened = true
			break
		}
		time.Sleep(time.Millisecond)
	}
	close(release)
	select {
	case message := <-result:
		if !strings.Contains(message, "required provider required has no usable resource") ||
			currentConfig != placeholder || appliedOperation == operation {
			t.Fatalf("failed provider published the first profile: %q", message)
		}
	case <-time.After(5 * time.Second):
		t.Fatal("failed provider did not finish")
	}
	if listened {
		t.Fatal("the candidate DNS listener opened before provider confirmation")
	}
}
