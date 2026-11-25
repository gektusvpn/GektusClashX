package main

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"math/big"
	"net"
	"testing"
	"time"

	MTLS "github.com/metacubex/mihomo/component/tls"
)

func TestBrowserFingerprintLocalHandshake(t *testing.T) {
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	cert := &x509.Certificate{
		SerialNumber: big.NewInt(1), DNSNames: []string{"localhost"},
		NotBefore: time.Now().Add(-time.Hour), NotAfter: time.Now().Add(time.Hour),
		KeyUsage: x509.KeyUsageDigitalSignature, ExtKeyUsage: []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
	}
	der, err := x509.CreateCertificate(rand.Reader, cert, cert, &key.PublicKey, key)
	if err != nil {
		t.Fatal(err)
	}
	parsed, err := x509.ParseCertificate(der)
	if err != nil {
		t.Fatal(err)
	}
	roots := x509.NewCertPool()
	roots.AddCert(parsed)
	serverConfig := &tls.Config{Certificates: []tls.Certificate{{Certificate: [][]byte{der}, PrivateKey: key}}}
	listener, err := net.ListenTCP("tcp4", &net.TCPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	for _, spec := range []struct{ name, version string }{
		{"chrome", "133"}, {"firefox", "148"}, {"safari", "26.3"}, {"randomized", ""},
	} {
		t.Run(spec.name, func(t *testing.T) {
			preset, ok := MTLS.GetFingerprint(spec.name)
			if !ok || (spec.version != "" && preset.Version != spec.version) {
				t.Fatalf("unexpected preset: %+v", preset)
			}
			deadline := time.Now().Add(3 * time.Second)
			if err := listener.SetDeadline(deadline); err != nil {
				t.Fatal(err)
			}
			client, err := net.DialTimeout("tcp4", listener.Addr().String(), time.Until(deadline))
			if err != nil {
				t.Fatal(err)
			}
			defer client.Close()
			_ = client.SetDeadline(deadline)
			serverResult := make(chan error, 1)
			go func() {
				server, err := listener.Accept()
				if err != nil {
					serverResult <- err
					return
				}
				defer server.Close()
				_ = server.SetDeadline(deadline)
				serverResult <- tls.Server(server, serverConfig).Handshake()
			}()
			conn := MTLS.UClient(client, &MTLS.Config{RootCAs: roots, ServerName: "localhost"}, preset)
			if err := conn.Handshake(); err != nil {
				t.Fatal(err)
			}
			if err := <-serverResult; err != nil {
				t.Fatal(err)
			}
			if !conn.ConnectionState().HandshakeComplete || conn.ConnectionState().Version < tls.VersionTLS12 {
				t.Fatal("local server did not negotiate TLS")
			}
		})
	}
}

func TestSubscriptionConfigCompatibility(t *testing.T) {
	// Reserved endpoints and dummy credentials. This verifies parsing and
	// assembly only. Provider and probe initialization would dial the network.
	const profile = `
dns:
  enable: true
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  nameserver: [rcode://success]
  nameserver-policy: {localhost: [rcode://success]}
proxies:
  - {name: vless, type: vless, server: 127.0.0.1, port: 443, uuid: 00000000-0000-4000-8000-000000000001}
  - name: reality
    type: vless
    server: 127.0.0.1
    port: 443
    uuid: 00000000-0000-4000-8000-000000000001
    tls: true
    client-fingerprint: chrome
    flow: xtls-rprx-vision
    servername: example.org
    reality-opts: {public-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA, short-id: "01234567"}
  - {name: xhttp, type: vless, server: 127.0.0.1, port: 443, uuid: 00000000-0000-4000-8000-000000000001, network: xhttp, tls: true, xhttp-opts: {path: /local}}
  - {name: ws, type: vless, server: 127.0.0.1, port: 443, uuid: 00000000-0000-4000-8000-000000000001, network: ws, tls: true, ws-opts: {path: /local}}
  - {name: grpc, type: vless, server: 127.0.0.1, port: 443, uuid: 00000000-0000-4000-8000-000000000001, network: grpc, tls: true, grpc-opts: {grpc-service-name: local}}
  - {name: shadowsocks, type: ss, server: 127.0.0.1, port: 443, cipher: aes-128-gcm, password: dummy}
  - {name: trojan, type: trojan, server: 127.0.0.1, port: 443, password: dummy}
  - {name: hysteria2, type: hysteria2, server: 127.0.0.1, port: 443, password: dummy}
  - {name: tuic, type: tuic, server: 127.0.0.1, port: 443, uuid: 00000000-0000-4000-8000-000000000001, password: dummy}
  - {name: wireguard, type: wireguard, server: 127.0.0.1, port: 443, ip: 10.0.0.2, private-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=, public-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=}
  - {name: socks, type: socks5, server: 127.0.0.1, port: 1080}
  - {name: http, type: http, server: 127.0.0.1, port: 8080}
proxy-providers:
  sample:
    type: inline
    payload:
      - {name: inline-socks, type: socks5, server: 127.0.0.1, port: 1080}
proxy-groups:
  - {name: fast, type: url-test, proxies: [vless, reality], url: http://127.0.0.1/generate_204, interval: 300}
  - {name: backup, type: fallback, proxies: [fast, DIRECT, REJECT], use: [sample], url: http://127.0.0.1/generate_204, interval: 300}
rule-providers:
  local:
    type: inline
    behavior: domain
    payload: [example.org]
rules: ["RULE-SET,local,backup", "MATCH,DIRECT"]
`
	runLock.Lock()
	defer runLock.Unlock()
	raw, err := decodeRawProfileConfig([]byte(profile), true)
	if err != nil {
		t.Fatal(err)
	}
	candidate, err := parseSetupConfig(&SetupParams{Config: raw}, false)
	if err != nil {
		t.Fatal(err)
	}
	for _, name := range []string{"DIRECT", "REJECT", "vless", "reality", "xhttp", "ws", "grpc", "shadowsocks", "trojan", "hysteria2", "tuic", "wireguard", "socks", "http", "fast", "backup"} {
		if candidate.Proxies[name] == nil {
			t.Errorf("profile lost proxy/group %q", name)
		}
	}
	if candidate.Providers["sample"] == nil || candidate.RuleProviders["local"] == nil || len(candidate.Rules) != 2 || !candidate.DNS.Enable {
		t.Fatal("profile lost providers, rules or DNS")
	}
}
