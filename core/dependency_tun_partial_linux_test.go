//go:build linux && !android

package main

import (
	"errors"
	"net"
	"net/netip"
	"os"
	"strconv"
	"testing"
	"time"

	"github.com/metacubex/mihomo/constant"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/listener/sing_tun"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/sing-tun"
	"golang.org/x/sys/unix"
)

func countIPv4Listeners(t *testing.T) int {
	t.Helper()
	entries, err := os.ReadDir("/proc/self/fd")
	if err != nil {
		t.Fatal(err)
	}
	n := 0
	for _, entry := range entries {
		fd, _ := strconv.Atoi(entry.Name())
		if accepts, _ := unix.GetsockoptInt(fd, unix.SOL_SOCKET, unix.SO_ACCEPTCONN); accepts == 1 {
			if addr, _ := unix.Getsockname(fd); addr != nil {
				if v4, ok := addr.(*unix.SockaddrInet4); ok && v4.Addr == [4]byte{127, 0, 0, 1} {
					n++
				}
			}
		}
	}
	return n
}

func TestPartialTunTCPBind(t *testing.T) {
	// Use a Unix datagram FD to exercise the external-FD path without
	// requiring admin privileges or creating a real OS TUN.
	for _, stack := range []constant.TUNStack{constant.TunSystem, constant.TunMixed} {
		if stack == constant.TunMixed && !tun.WithGVisor {
			continue
		}
		t.Run(stack.String(), func(t *testing.T) {
			listener, err := net.Listen("tcp4", "127.0.0.1:0")
			if err != nil {
				t.Fatal(err)
			}
			defer listener.Close()
			before := countIPv4Listeners(t)
			for _, badPrefix := range []string{"2001:db8::1/126", "2001:db8::1/126", ""} {
				fds, err := unix.Socketpair(unix.AF_UNIX, unix.SOCK_DGRAM|unix.SOCK_NONBLOCK, 0)
				if err != nil {
					t.Fatal(err)
				}
				defer unix.Close(fds[1])
				var original unix.Stat_t
				if err := unix.Fstat(fds[0], &original); err != nil {
					unix.Close(fds[0])
					t.Fatal(err)
				}
				options := LC.Tun{FileDescriptor: fds[0], Stack: stack, MTU: 1500,
					Inet4Address: []netip.Prefix{netip.MustParsePrefix("127.0.0.1/8")}}
				if badPrefix != "" {
					options.Inet6Address = []netip.Prefix{netip.MustParsePrefix(badPrefix)}
				}
				listener, err := sing_tun.New(options, tunnel.Tunnel)
				if badPrefix != "" {
					var bind *net.OpError
					if !errors.As(err, &bind) || bind.Net != "tcp6" {
						if listener != nil {
							listener.Close()
						}
						t.Fatalf("expected second bind failure, got %v", err)
					}
				} else {
					if err != nil {
						t.Fatalf("IPv4-only restart failed: %v", err)
					}
					if err := listener.Close(); err != nil {
						t.Fatal(err)
					}
				}
				// The number may be reused by the Go runtime or gVisor.
				// Check the identity of the original socket, not just its number.
				deadline := time.Now().Add(time.Second)
				for {
					var current unix.Stat_t
					err := unix.Fstat(fds[0], &current)
					if errors.Is(err, unix.EBADF) || (err == nil &&
						(current.Dev != original.Dev || current.Ino != original.Ino)) {
						break
					}
					if err != nil || time.Now().After(deadline) {
						t.Errorf("transferred TUN socket still open (IPv6=%q): %v", badPrefix, err)
						break
					}
					time.Sleep(time.Millisecond)
				}
				if after := countIPv4Listeners(t); after != before {
					t.Errorf("IPv4 listeners after cleanup: %d, before: %d", after, before)
				}
			}
		})
	}
}
