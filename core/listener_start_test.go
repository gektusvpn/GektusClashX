package main

import (
	"context"
	"fmt"
	"net"
	"testing"

	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/listener"
)

func TestListenerStartRollback(t *testing.T) {
	oldHome := constant.Path.HomeDir()
	constant.SetHomeDir(t.TempDir())
	t.Cleanup(func() { handleShutdown(); constant.SetHomeDir(oldHome) })
	for _, proto := range []string{"tcp", "udp"} {
		t.Run(proto, func(t *testing.T) {
			var port int
			var closeBlocker func() error
			if proto == "tcp" {
				blocker, err := net.Listen("tcp4", "127.0.0.1:0")
				if err != nil {
					t.Fatal(err)
				}
				closeBlocker = blocker.Close
				port = blocker.Addr().(*net.TCPAddr).Port
			} else {
				blocker, err := net.ListenPacket("udp4", "127.0.0.1:0")
				if err != nil {
					t.Fatal(err)
				}
				closeBlocker = blocker.Close
				port = blocker.LocalAddr().(*net.UDPAddr).Port
			}
			defer closeBlocker()
			cfg := fmt.Sprintf(`{"config":{"mixed-port":%d,"allow-lan":false,"dns":{"enable":true,"nameserver":["rcode://success"]},"tun":{"enable":false},"ntp":{"enable":false}}}`, port)
			if msg := handleSetupConfig([]byte(cfg)); msg != "" {
				t.Fatal(msg)
			}
			if got := startListenerChecked(); got.Status != "port" || got.Port != port || isRunning || listener.GetPorts().MixedPort != 0 {
				t.Fatalf("false start or incomplete cleanup: %+v", got)
			}
			closeBlocker()
			if !handleStartListener() || listener.GetPorts().MixedPort != port || !isRunning {
				t.Fatal("retry did not recover after port was freed")
			}
			if !handleStartListener() {
				t.Fatal("duplicate start broke active listeners")
			}
			handleStopListener()
		})
	}
}

func TestMissingTunNotReady(t *testing.T) {
	runLock.Lock()
	defer runLock.Unlock()
	oldConfig, oldTun := currentConfig, pendingTunEnable
	defer func() { currentConfig = oldConfig; pendingTunEnable = oldTun }()
	currentConfig = &config.Config{General: &config.General{}}
	pendingTunEnable = true
	if got := listenerReadiness(); got.Status != "tun" {
		t.Fatalf("unexpected result: %+v", got)
	}
}

func TestDelayDiagnostics(t *testing.T) {
	if probeFailure(fmt.Errorf("wrapped: %w", &net.DNSError{IsTimeout: true})) != "dns" || probeFailure(context.DeadlineExceeded) != "timeout" || probeFailure(nil) != "request" {
		t.Fatal("incorrect probe failure category")
	}
}
