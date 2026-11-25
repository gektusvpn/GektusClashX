package main

import (
	"context"
	"net/netip"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/log"
	"github.com/miekg/dns"
)

func TestDNSDuringConfigReload(t *testing.T) {
	const on = `{"config":{"log-level":"debug","experimental":{"dialer-ip4p-convert":true},"dns":{"enable":true,"use-hosts":true,"nameserver":["rcode://success"]},"hosts":{"snapshot.example":"192.0.2.10"}}}`
	const off = `{"config":{"log-level":"error","experimental":{"dialer-ip4p-convert":false},"dns":{"enable":true,"use-hosts":true,"nameserver":["rcode://success"]},"hosts":{"snapshot.example":"192.0.2.11"}}}`
	if err := handleSetupConfig([]byte(on)); err != "" {
		t.Fatal(err)
	}
	msg := new(dns.Msg)
	msg.SetQuestion("reload.example.", dns.TypeA)
	payload, err := msg.Pack()
	if err != nil {
		t.Fatal(err)
	}
	msg.SetQuestion("snapshot.example.", dns.TypeA)
	hostPayload, err := msg.Pack()
	if err != nil {
		t.Fatal(err)
	}
	addr := netip.MustParseAddr("192.0.2.1")
	var requests, invalid atomic.Int64
	stop := make(chan struct{})
	var workers sync.WaitGroup
	for i := 0; i < 4; i++ {
		workers.Add(1)
		go func() {
			defer workers.Done()
			ticker := time.NewTicker(time.Millisecond)
			defer ticker.Stop()
			for {
				select {
				case <-stop:
					return
				case <-ticker.C:
					reply, err := resolver.RelayDnsPacket(context.Background(), payload, nil)
					var answer dns.Msg
					if err != nil || answer.Unpack(reply) != nil || answer.Rcode != dns.RcodeSuccess {
						invalid.Add(1)
					}
					reply, err = resolver.RelayDnsPacket(context.Background(), hostPayload, nil)
					answer = dns.Msg{}
					if err != nil || answer.Unpack(reply) != nil || answer.Rcode != dns.RcodeSuccess || len(answer.Answer) != 1 {
						invalid.Add(1)
					} else if record, ok := answer.Answer[0].(*dns.A); !ok ||
						(record.A.String() != "192.0.2.10" && record.A.String() != "192.0.2.11") {
						invalid.Add(1)
					}
					// Exercise the outbound address check that accompanies DNS lookups.
					resolver.LookupIP4P(addr, "443")
					log.Level()
					requests.Add(1)
				}
			}
		}()
	}
	defer handleShutdown()
	defer func() {
		close(stop)
		workers.Wait()
		if failed := invalid.Load(); failed != 0 {
			t.Errorf("%d invalid DNS replies during configuration reload", failed)
		}
	}()
	deadline := time.Now().Add(3 * time.Second)
	for requests.Load() == 0 {
		if time.Now().After(deadline) {
			t.Fatal("DNS workers did not complete a request")
		}
		time.Sleep(time.Millisecond)
	}
	configs := []string{off, on}
	for i := 0; i < 30; i++ {
		cfg := configs[i%len(configs)]
		if err := handleSetupConfig([]byte(cfg)); err != "" {
			t.Fatal(err)
		}
		if resolver.GetIP4PEnable() != strings.Contains(cfg, `"dialer-ip4p-convert":true`) {
			t.Fatal("incorrect IP4P state after reload")
		}
		time.Sleep(time.Millisecond)
	}
	t.Logf("DNS requests during 30 reloads: %d", requests.Load())
}
