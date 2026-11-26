package main

import (
	"crypto/sha256"
	"encoding/json"
	"slices"
	"time"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

type automaticGroup interface {
	Now() string
	Proxies() []C.Proxy
	AutomaticTest() outboundgroup.AutoTest
	AutomaticSelection() (string, bool)
	RestoreAutomaticSelection(string, bool)
	HoldAutomaticPick(C.Proxy, time.Time)
}

type pickProfile struct {
	id      string
	proxies map[string][sha256.Size]byte
}

// Accessed under runLock, with the matching currentConfig.
var currentPickProfile pickProfile

func automaticGroupOf(proxy C.Proxy) automaticGroup {
	if proxy == nil {
		return nil
	}
	group, _ := proxy.Adapter().(automaticGroup)
	return group
}

func profileForPicks(params *SetupParams) pickProfile {
	profile := pickProfile{id: params.ProfileID}
	if profile.id == "" {
		return profile
	}
	profile.proxies = make(map[string][sha256.Size]byte, len(params.Config.Proxy))
	for _, proxy := range params.Config.Proxy {
		name, _ := proxy["name"].(string)
		if name == "" || proxy["dialer-proxy"] != nil {
			continue
		}
		// The fingerprint includes credentials, protocol options and endpoint.
		// Keep only the digest in memory, and never log it.
		if data, err := json.Marshal(proxy); err == nil {
			profile.proxies[name] = sha256.Sum256(data)
		}
	}
	return profile
}

func (p pickProfile) sameProxy(previous pickProfile, name string) bool {
	current, ok := p.proxies[name]
	old, found := previous.proxies[name]
	return ok && found && current == old
}

func memberNamed(members []C.Proxy, name string) C.Proxy {
	for _, member := range members {
		if member.Name() == name {
			return member
		}
	}
	return nil
}

// prepareAutomaticPicks runs on a parsed candidate before ApplyConfig exposes
// the new groups to traffic. Both the Flutter and cold-start paths use it.
func prepareAutomaticPicks(params *SetupParams, candidate *config.Config) pickProfile {
	nextProfile := profileForPicks(params)
	sameProfile := currentConfig != nil && nextProfile.id != "" && nextProfile.id == currentPickProfile.id
	var liveProxies map[string]C.Proxy
	if sameProfile {
		liveProxies = tunnel.Proxies()
	}
	for name, proxy := range candidate.Proxies {
		next := automaticGroupOf(proxy)
		if next == nil {
			continue
		}
		saved, hasSaved := params.SelectedMap[name]
		previousProxy := liveProxies[name]
		previous := automaticGroupOf(previousProxy)
		if previous == nil || previousProxy != currentConfig.Proxies[name] || previousProxy.Type() != proxy.Type() {
			if hasSaved {
				next.RestoreAutomaticSelection(saved, false)
			}
			continue
		}
		selected, changedLive := previous.AutomaticSelection()
		if changedLive {
			// runLock serializes both selection APIs with this transfer. A live
			// selection can be newer than the Flutter snapshot sent with setup.
			// Provider-backed members may only become visible during ApplyConfig.
			next.RestoreAutomaticSelection(selected, true)
		} else if hasSaved {
			next.RestoreAutomaticSelection(saved, false)
		}
		if selected != "" || (hasSaved && saved != "" && !changedLive) {
			continue
		}

		check, oldCheck := next.AutomaticTest(), previous.AutomaticTest()
		if check.URL != oldCheck.URL || !slices.Equal(check.Expected, oldCheck.Expected) || check.Timeout <= 0 {
			continue
		}
		oldMembers := previous.Proxies()
		picked := previous.Now()
		if !nextProfile.sameProxy(currentPickProfile, picked) {
			continue
		}
		oldPick := memberNamed(oldMembers, picked)
		newPick := memberNamed(next.Proxies(), picked)
		// Use only unchanged concrete inline proxies. Provider entries or a
		// nested group's current endpoint cannot be identified by name alone.
		if oldPick == nil || oldPick != liveProxies[picked] || newPick == nil || newPick != candidate.Proxies[picked] ||
			!oldCheck.Healthy(oldPick) {
			continue
		}

		// Allow two native probe timeout windows (10s by default), with a
		// ceiling of 30s, the minimum app health-check interval.
		timeout := check.Timeout
		if timeout > 15*time.Second {
			timeout = 15 * time.Second
		}
		next.HoldAutomaticPick(newPick, time.Now().Add(2*timeout))
	}
	return nextProfile
}

func clearAutomaticPicks(cfg *config.Config) {
	if cfg == nil {
		return
	}
	for _, proxy := range cfg.Proxies {
		if group := automaticGroupOf(proxy); group != nil {
			group.HoldAutomaticPick(nil, time.Time{})
		}
	}
}
