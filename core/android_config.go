package main

import (
	"fmt"
	"net/netip"
	"strings"

	"github.com/metacubex/mihomo/component/age"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mipstack"
	"go.yaml.in/yaml/v3"
)

func defaultProfileConfig() *config.RawConfig {
	raw := config.DefaultRawConfig()
	// Keep the implicit stack used by saved profiles before Mihomo changed
	// its default to mips. A profile can still select mips explicitly.
	raw.Tun.Stack = constant.TunGvisor
	return raw
}

func decodeRawProfileConfig(data []byte, android bool) (*config.RawConfig, error) {
	// Match Mihomo's YAML and encrypted-profile decoding. Inspect the same
	// document before RawTun can discard unknown keys or coerce a float to uint32.
	data, err := age.DecryptBytes(data)
	if err != nil {
		return nil, fmt.Errorf("decrypt config error: %w", err)
	}
	var document yaml.Node
	if err := yaml.Unmarshal(data, &document); err != nil {
		return nil, err
	}
	var fields struct {
		Tun struct {
			MTU                  any `yaml:"mtu"`
			CongestionController any `yaml:"congestion-controller"`
		} `yaml:"tun"`
	}
	if err := document.Decode(&fields); err != nil {
		return nil, err
	}
	if _, ok := fields.Tun.CongestionController.(string); !ok && fields.Tun.CongestionController != nil {
		return nil, fmt.Errorf("tun.congestion-controller must be a string or null")
	}
	if android && fields.Tun.MTU != nil {
		switch fields.Tun.MTU.(type) {
		case int, int64, uint64:
		default:
			return nil, fmt.Errorf("tun.mtu must be an integer or null")
		}
	}
	raw := defaultProfileConfig()
	if err := document.Decode(raw); err != nil {
		return nil, err
	}
	return raw, nil
}

func tunCongestionController(stack constant.TUNStack, value string) (string, error) {
	if stack != constant.TunMips {
		if value != "" {
			return "", fmt.Errorf("tun.congestion-controller requires stack: mips")
		}
		return "", nil
	}
	if value == "" {
		return mipstack.CongestionControlCUBIC, nil
	}
	value = strings.ToLower(value)
	for _, algorithm := range mipstack.AvailableCongestionControls() {
		if value == algorithm {
			return algorithm, nil
		}
	}
	return "", fmt.Errorf("unknown tun.congestion-controller (expected one of %s)", strings.Join(mipstack.AvailableCongestionControls(), ", "))
}

func validateAndroidDNSHijack(entries []string) error {
	// sing_tun.New parses these before it takes ownership of the VPN FD.
	// Check the same syntax during setup, without echoing profile contents.
	for i, entry := range entries {
		if _, address, ok := strings.Cut(entry, "://"); ok {
			entry = address
		}
		if _, err := netip.ParseAddrPort(strings.Replace(entry, "any", "0.0.0.0", 1)); err != nil {
			return fmt.Errorf("tun.dns-hijack entry %d requires a numeric IP address and port (or any:53)", i+1)
		}
	}
	return nil
}

func applyPlatformConfigLimits(candidate *config.Config, platform string) {
	if platform == "android" {
		candidate.NTP.WriteToSystem = false
	}
}
