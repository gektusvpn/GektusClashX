//go:build perf_diagnostics

package main

import (
	"context"
	"fmt"
	"io"
	"net"
	"slices"
	"sync"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/listener/inner"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/miekg/dns"
)

type perfTrafficResult struct {
	tcp, udp []time.Duration
	dns      int
}

func runMemoryTraffic(t *testing.T) {
	t.Helper()
	tcp, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer tcp.Close()
	var handlers sync.WaitGroup
	acceptDone := make(chan struct{})
	go func() {
		defer close(acceptDone)
		for {
			conn, err := tcp.Accept()
			if err != nil {
				return
			}
			handlers.Go(func() {
				defer conn.Close()
				_, _ = io.Copy(conn, conn)
			})
		}
	}()
	defer func() {
		tcp.Close()
		<-acceptDone
		handlers.Wait()
	}()
	udp, err := net.ListenPacket("udp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer udp.Close()
	go func() {
		buffer := make([]byte, 1200)
		for {
			n, from, err := udp.ReadFrom(buffer)
			if err != nil {
				return
			}
			_, _ = udp.WriteTo(buffer[:n], from)
		}
	}()
	const workers = 4
	var complete sync.WaitGroup
	var results [workers]perfTrafficResult
	var failures [workers]error
	start := time.Now()
	for worker := 0; worker < workers; worker++ {
		complete.Add(1)
		go func(worker int) {
			defer complete.Done()
			results[worker], failures[worker] = memoryTrafficWorker(tcp.Addr().String(), udp.LocalAddr().String())
		}(worker)
	}
	complete.Wait()
	elapsed := time.Since(start)
	var all perfTrafficResult
	for i, result := range results {
		if failures[i] != nil {
			t.Fatalf("worker %d: %v", i, failures[i])
		}
		all.tcp = append(all.tcp, result.tcp...)
		all.udp = append(all.udp, result.udp...)
		all.dns += result.dns
	}
	slices.Sort(all.tcp)
	slices.Sort(all.udp)
	t.Logf("traffic_ns=%d tcp_bytes=%d udp_bytes=%d dns_queries=%d exchanges=%d tcp_median_ns=%d tcp_p95_ns=%d udp_median_ns=%d udp_p95_ns=%d",
		elapsed.Nanoseconds(), len(all.tcp)*8192, len(all.udp)*2400, all.dns, len(all.tcp),
		all.tcp[len(all.tcp)/2], all.tcp[len(all.tcp)*95/100], all.udp[len(all.udp)/2], all.udp[len(all.udp)*95/100])
}

func memoryTrafficWorker(tcpAddr, udpAddr string) (perfTrafficResult, error) {
	var stats perfTrafficResult
	udp, dest, err := inner.HandleUdp(tunnel.Tunnel, "udp4", udpAddr, "")
	if err != nil {
		return stats, err
	}
	defer udp.Close()
	query, err := new(dns.Msg).SetQuestion("synthetic.test.", dns.TypeA).Pack()
	if err != nil {
		return stats, err
	}
	tcpBuf, udpBuf := make([]byte, 4096), make([]byte, 1200)
	for session := 0; session < 8; session++ {
		tcp, err := inner.HandleTcp(tunnel.Tunnel, tcpAddr, "")
		if err != nil {
			return stats, err
		}
		err = func() error {
			defer tcp.Close()
			for i := 0; i < 256; i++ {
				deadline := time.Now().Add(2 * time.Second)
				_ = tcp.SetDeadline(deadline)
				_ = udp.SetDeadline(deadline)
				start := time.Now()
				if _, err := tcp.Write(tcpBuf); err != nil {
					return err
				}
				if _, err := io.ReadFull(tcp, tcpBuf); err != nil {
					return err
				}
				stats.tcp = append(stats.tcp, time.Since(start))
				start = time.Now()
				if _, err := udp.WriteTo(udpBuf, dest); err != nil {
					return err
				}
				if n, _, err := udp.ReadFrom(udpBuf); err != nil || n != len(udpBuf) {
					return fmt.Errorf("UDP echo size=%d: %v", n, err)
				}
				stats.udp = append(stats.udp, time.Since(start))
				if i%16 == 0 {
					ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
					packet, err := resolver.RelayDnsPacket(ctx, query, nil)
					cancel()
					var answer dns.Msg
					if err != nil || answer.Unpack(packet) != nil || answer.Rcode != dns.RcodeSuccess {
						return fmt.Errorf("DNS echo: %v, rcode=%d", err, answer.Rcode)
					}
					stats.dns++
				}
			}
			return nil
		}()
		if err != nil {
			return stats, fmt.Errorf("TCP session %d: %w", session, err)
		}
	}
	return stats, nil
}
