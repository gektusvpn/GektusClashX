//go:build android && cgo

package tun

import "C"
import (
	"core/state"
	"fmt"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/listener/sing_tun"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"net"
	"net/netip"
)

type Props struct {
	Fd       int    `json:"fd"`
	Gateway  string `json:"gateway"`
	Gateway6 string `json:"gateway6"`
	Portal   string `json:"portal"`
	Portal6  string `json:"portal6"`
	Dns      string `json:"dns"`
	Dns6     string `json:"dns6"`
}

func Start(fd int, cfg LC.Tun, ipv4, ipv6 bool) (listener *sing_tun.Listener, err error) {
	defer func() {
		if r := recover(); r != nil {
			log.Errorln("startTUN panic recovered: %v", r)
			listener = nil
			err = fmt.Errorf("tun init panic: %v", r)
		}
	}()
	var prefix4, prefix6 []netip.Prefix
	if ipv4 {
		prefix4 = []netip.Prefix{netip.MustParsePrefix(state.DefaultIpv4Address)}
	}
	if ipv6 {
		prefix6 = []netip.Prefix{netip.MustParsePrefix(state.DefaultIpv6Address)}
	}

	var dnsHijack []string
	if len(cfg.DNSHijack) > 0 {
		dnsHijack = cfg.DNSHijack
	} else {
		dnsHijack = append(dnsHijack, net.JoinHostPort(state.GetDnsServerAddress(), "53"))
	}

	options := LC.Tun{
		Enable:                 true,
		FileDescriptor:         fd,
		Stack:                  cfg.Stack,
		DNSHijack:              dnsHijack,
		Inet4Address:           prefix4,
		Inet6Address:           prefix6,
		EndpointIndependentNat: cfg.EndpointIndependentNat,
		UDPTimeout:             cfg.UDPTimeout,
		DisableICMPForwarding:  cfg.DisableICMPForwarding,
	}

	listener, err = sing_tun.New(options, tunnel.Tunnel)
	if err != nil {
		log.Errorln("startTUN error:", err)
		return nil, err
	}

	return listener, nil
}
