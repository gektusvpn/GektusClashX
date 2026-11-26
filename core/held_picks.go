package main

import (
	"crypto/sha256"
	"encoding/json"
	"maps"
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
	AutomaticProxy() C.Proxy
	AutomaticMemberTest(C.Proxy) (outboundgroup.AutoTest, bool)
	AutomaticSelection() (string, bool)
	RestoreAutomaticSelection(string, bool)
	HoldAutomaticPick(C.Proxy, time.Time)
}

type pickProfile struct {
	id        string
	proxies   map[string][sha256.Size]byte
	providers map[string][sha256.Size]byte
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
	profile.providers = make(map[string][sha256.Size]byte, len(params.Config.ProxyProvider))
	for name, definition := range params.Config.ProxyProvider {
		// Content has its own per-member digest. The provider identity covers
		// the source, overrides, health-check policy and other provider options.
		definition := maps.Clone(definition)
		delete(definition, "payload")
		if data, err := json.Marshal(definition); err == nil {
			profile.providers[name] = sha256.Sum256(data)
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

// prepareAutomaticPicks captures the live choices while runLock is held.
// The provider pass needs loaded candidate members, before OnRunning.
func prepareAutomaticPicks(params *SetupParams, candidate *config.Config) (pickProfile, func()) {
	nextProfile := profileForPicks(params)
	var providerPicks []func()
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
		oldPick := previous.AutomaticProxy()
		oldProbe, ok := previous.AutomaticMemberTest(oldPick)
		if !ok || !oldProbe.Healthy(oldPick) || oldProbe.Timeout <= 0 {
			continue
		}
		if provider := oldPick.ProxyInfo().ProviderName; provider != "" {
			oldIdentity, known := currentPickProfile.providers[provider]
			newIdentity, found := nextProfile.providers[provider]
			if known && found && oldIdentity == newIdentity {
				providerPicks = append(providerPicks, func() {
					member := outboundgroup.MatchingProviderPick(next.Proxies(), oldPick)
					if member == nil || !oldProbe.Healthy(oldPick) {
						return
					}
					probe, ok := next.AutomaticMemberTest(member)
					if ok && probe.URL == oldProbe.URL && slices.Equal(probe.Expected, oldProbe.Expected) && probe.Timeout > 0 {
						next.HoldAutomaticPick(member, time.Now().Add(probe.HoldDuration()))
					}
				})
			}
			continue
		}

		picked := oldPick.Name()
		newPick := memberNamed(next.Proxies(), picked)
		if nextProfile.sameProxy(currentPickProfile, picked) && oldPick == liveProxies[picked] &&
			newPick != nil && newPick == candidate.Proxies[picked] {
			next.HoldAutomaticPick(newPick, time.Now().Add(check.HoldDuration()))
		}
	}
	if len(providerPicks) == 0 {
		return nextProfile, nil
	}
	return nextProfile, func() {
		for _, restore := range providerPicks {
			restore()
		}
	}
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
