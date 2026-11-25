package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"net/netip"
	"strings"

	"github.com/metacubex/mihomo/component/age"
	"github.com/metacubex/mihomo/config"
	"gopkg.in/yaml.v3"
)

var errUnsupportedTunCongestionController = errors.New("tun.congestion-controller is not supported by the Android TUN in Mihomo 1.19.30")

func decodeAndroidProfileConfig(data []byte) (*config.RawConfig, error) {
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
	if fields.Tun.CongestionController != nil {
		return nil, errUnsupportedTunCongestionController
	}
	if fields.Tun.MTU != nil {
		switch fields.Tun.MTU.(type) {
		case int, int64, uint64:
		default:
			return nil, fmt.Errorf("tun.mtu must be an integer or null")
		}
	}
	raw := config.DefaultRawConfig()
	if err := document.Decode(raw); err != nil {
		return nil, err
	}
	return raw, nil
}

func validateAndroidTunJSON(data json.RawMessage) error {
	var fields struct {
		Tun struct {
			CongestionController *json.RawMessage `json:"congestion-controller"`
		} `json:"tun"`
	}
	if err := json.Unmarshal(data, &fields); err != nil {
		return err
	}
	if fields.Tun.CongestionController != nil {
		return errUnsupportedTunCongestionController
	}
	return nil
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
