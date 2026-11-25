package main

import (
	"encoding/json"
	"strings"
	"testing"

	"core/state"

	"github.com/metacubex/mihomo/constant"
)

func TestTunCongestionFromProfileAndSnapshot(t *testing.T) {
	for _, tc := range []struct {
		yaml, effective string
		stack           constant.TUNStack
		rejected        bool
	}{
		{"tun: {}", "", constant.TunGvisor, false},
		{"tun: {stack: mips}", "cubic", constant.TunMips, false},
		{"tun: {stack: mips, congestion-controller: CUBIC}", "cubic", constant.TunMips, false},
		{"tun: {stack: mips, congestion-controller: reno}", "reno", constant.TunMips, false},
		{"tun: {stack: mips, congestion-controller: bbr}", "bbr", constant.TunMips, false},
		{"tun: {stack: mips, congestion-controller: bbr3}", "bbr3", constant.TunMips, false},
		{"tun: {stack: mips, congestion-controller: unknown}", "", constant.TunMips, true},
		{"tun: {stack: gvisor, congestion-controller: bbr}", "", constant.TunGvisor, true},
		{"tun: {stack: mixed, congestion-controller: bbr}", "", constant.TunMixed, true},
		{"tun: {stack: system, congestion-controller: bbr}", "", constant.TunSystem, true},
	} {
		t.Run(tc.yaml, func(t *testing.T) {
			raw, err := decodeRawProfileConfig([]byte(tc.yaml), true)
			if err != nil {
				t.Fatal(err)
			}
			data, err := json.Marshal(SetupParams{Config: raw, AndroidRoutes: &state.AndroidRouteSettings{IPv6: true}})
			if err != nil {
				t.Fatal(err)
			}
			params, err := decodeSetupParams(data)
			if err != nil {
				t.Fatal(err)
			}
			runLock.Lock()
			candidate, err := parseSetupConfig(params, false)
			runLock.Unlock()
			if tc.rejected {
				if err == nil || !strings.Contains(err.Error(), "tun.congestion-controller") {
					t.Fatalf("expected congestion controller rejection, got %v", err)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			tun := candidate.General.Tun
			if tun.Stack != tc.stack || tun.CongestionController != tc.effective || params.androidRoutePlan.MTU != 1500 {
				t.Fatalf("unexpected TUN options: %+v (plan %+v)", tun, params.androidRoutePlan)
			}
		})
	}
	saved, err := decodeSetupParams([]byte(`{"config":{"tun":{}}}`))
	if err != nil || saved.Config.Tun.Stack != constant.TunGvisor {
		t.Fatalf("legacy snapshot no longer uses gVisor: %v", err)
	}
}
