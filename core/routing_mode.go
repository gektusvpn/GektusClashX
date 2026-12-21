package main

import (
	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

// Configure GLOBAL before the executor publishes it. An implicit default must
// not become a user pin in the persisted snapshot.
func prepareGlobal(params *SetupParams, candidate *config.Config) bool {
	global := candidate.Proxies["GLOBAL"]
	if global == nil {
		return false
	}
	selector, ok := global.Adapter().(*outboundgroup.Selector)
	if !ok {
		return false
	}
	declared := false
	for _, g := range params.Config.ProxyGroup {
		if g["name"] == "GLOBAL" {
			declared = true
			break
		}
	}
	choice := selector.Selected()
	if !declared {
		// A generated GLOBAL starts with DIRECT. If the profile has no
		// identifiable main group, require a choice instead of bypassing it.
		choice = "REJECT"
		isGroup := func(name string) bool {
			p := candidate.Proxies[name]
			if p == nil || name == "GLOBAL" {
				return false
			}
			_, ok := p.Adapter().(outboundgroup.ProxyGroup)
			return ok
		}
		for _, name := range []string{"По умолчанию", "Proxy", "PROXY", "Default"} {
			if isGroup(name) {
				choice = name
				break
			}
		}
		for _, rule := range candidate.Rules {
			if rule.RuleType() == C.MATCH && isGroup(rule.Adapter()) {
				choice = rule.Adapter()
				break
			}
		}
	}
	selector.SetMissingDefault(choice)
	saved := params.SelectedMap["GLOBAL"]
	if currentPickProfile.id == params.ProfileID {
		if live, ok := liveSelectorPicks["GLOBAL"]; ok {
			saved = live
		}
	}
	if saved != "" {
		selector.ForceSet(saved)
	}
	return !declared && choice == "REJECT"
}

// Protected by runLock, replaced with every successful configuration.
var globalNeedsSelection bool

func missingGlobalChoice() bool {
	if !globalNeedsSelection || currentConfig == nil {
		return false
	}
	global := currentConfig.Proxies["GLOBAL"]
	if global == nil {
		return false
	}
	s, ok := global.Adapter().(*outboundgroup.Selector)
	return ok && s.Now() == "REJECT" && s.Selected() != "REJECT"
}

// The change is serialized with profile publication. Only sessions already
// present at the switch can be closed, and no network I/O holds runLock.
func switchRoutingMode(req proxySwitchRequest) proxySwitchResult {
	runLock.Lock()
	out := proxySwitchResult{Status: "stale", Snapshot: switchSnapshot, Revision: liveProxySwitchRevision(), RoutingMode: tunnel.Mode().String()}
	if currentConfig == nil || currentPickProfile.id != req.Profile || (req.Expect != "" && req.Expect != out.Revision) {
		runLock.Unlock()
		return out
	}
	mode, valid := tunnel.ModeMapping[req.RoutingMode]
	if !valid {
		out.Status = "rejected"
		runLock.Unlock()
		return out
	}
	if req.Query {
		out.Status = "state"
		runLock.Unlock()
		return out
	}
	if mode == tunnel.Global && missingGlobalChoice() {
		out.Status = "choose"
		runLock.Unlock()
		return out
	}
	out.Status = "accepted"
	var old []statistic.Tracker
	if tunnel.Mode() != mode {
		if req.Close {
			old = takeTrackedConnections()
		}
		currentConfig.General.Mode = mode
		tunnel.SetMode(mode)
		out.ModeChanged = true
		out.RoutingMode = mode.String()
	}
	runLock.Unlock()
	if out.ModeChanged {
		resolver.ResetConnection()
		if req.Close {
			out.Cleanup = "closed"
			out.AlreadyClosed, out.CloseFailed = closeTrackedConnections(old)
			if out.CloseFailed > 0 {
				out.Cleanup = "close-failed"
			}
		}
	}
	return out
}
