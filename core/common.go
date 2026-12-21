package main

import (
	b "bytes"
	"core/state"
	"encoding/json"
	"errors"
	"maps"
	"os"
	"runtime"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/inbound"
	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/adapter/provider"
	"github.com/metacubex/mihomo/component/dialer"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	cp "github.com/metacubex/mihomo/constant/provider"
	"github.com/metacubex/mihomo/hub/executor"
	"github.com/metacubex/mihomo/hub/route"
	"github.com/metacubex/mihomo/listener"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/log"
	rp "github.com/metacubex/mihomo/rules/provider"
	"github.com/metacubex/mihomo/tunnel"
	"golang.org/x/sync/semaphore"
)

var (
	currentConfig            *config.Config
	currentConfigIsBootstrap bool
	appliedOperation         string
	rejectedOperation        string
	currentAndroidRoutes     state.AndroidRoutePlan
	androidRouteRevision     uint64
	version                  atomic.Int32
	isRunning                = false
	runLock                  sync.Mutex
	testDelaySem             = semaphore.NewWeighted(50)
	proxyDescMu              sync.RWMutex
	proxyDescriptions        = map[string]string{}
	pendingTunEnable         = false
	currentTestURL           = "https://www.gstatic.com/generate_204"
	minHealthCheckInterval   = 5 * time.Second
)

func init() {
	route.ProxySelectionLock = &runLock
	route.ProxySelectionChanged = noteProxySelection
}

type ExternalProviders []ExternalProvider

func (a ExternalProviders) Len() int           { return len(a) }
func (a ExternalProviders) Less(i, j int) bool { return a[i].Name < a[j].Name }
func (a ExternalProviders) Swap(i, j int)      { a[i], a[j] = a[j], a[i] }

// proxiesWithProviders merges proxies from tunnel and all proxy providers
func proxiesWithProviders() map[string]constant.Proxy {
	allProxies := make(map[string]constant.Proxy)
	for name, proxy := range tunnel.Proxies() {
		allProxies[name] = proxy
	}
	for _, p := range tunnel.Providers() {
		for _, proxy := range p.Proxies() {
			name := proxy.Name()
			allProxies[name] = proxy
		}
	}
	return allProxies
}

func computeMinHealthCheckInterval(rawConfig *config.RawConfig) {
	min := 300
	for _, g := range rawConfig.ProxyGroup {
		var iv int
		switch v := g["interval"].(type) {
		case int:
			iv = v
		case float64:
			iv = int(v)
		case json.Number:
			iv64, _ := v.Int64()
			iv = int(iv64)
		}
		if iv > 0 && iv < min {
			min = iv
		}
	}
	d := time.Duration(min) * time.Second
	// Floor at 30s (was 5s): a tiny/misconfigured group interval would otherwise url-test
	// every proxy as often as every 5s while foreground — bursts of TLS handshakes
	// (CPU + radio + data) for marginally fresher latency numbers.
	if d < 30*time.Second {
		d = 30 * time.Second
	}
	log.Infoln("[HealthCheck] computed min interval from %d groups: %s", len(rawConfig.ProxyGroup), d)
	minHealthCheckInterval = d
}

// extractProxyDescriptionsFromRaw caches custom server descriptions by proxy name.
func extractProxyDescriptionsFromRaw(rawConfig *config.RawConfig) {
	descriptions := make(map[string]string)
	if rawConfig != nil {
		for _, proxy := range rawConfig.Proxy {
			name, ok := proxy["name"].(string)
			if !ok || name == "" {
				continue
			}
			// Keep existing aliases first for backwards compatibility.
			for _, key := range []string{"serverDescription", "server-description"} {
				if text, ok := proxy[key].(string); ok && strings.TrimSpace(text) != "" {
					descriptions[name] = strings.TrimSpace(text)
					break
				}
			}
		}
	}
	proxyDescMu.Lock()
	proxyDescriptions = descriptions
	proxyDescMu.Unlock()
}

func getExternalProvidersRaw() map[string]cp.Provider {
	eps := make(map[string]cp.Provider)
	for n, p := range tunnel.Providers() {
		if p.VehicleType() != cp.Compatible {
			eps[n] = p
		}
	}
	for n, p := range tunnel.RuleProviders() {
		if p.VehicleType() != cp.Compatible {
			eps[n] = p
		}
	}
	return eps
}

func toExternalProvider(p cp.Provider) (*ExternalProvider, error) {
	switch pp := p.(type) {
	case *provider.ProxySetProvider:
		// Get SubscriptionInfo via JSON marshal (field is unexported in original mihomo)
		var subInfo *provider.SubscriptionInfo
		data, err := json.Marshal(pp)
		if err == nil {
			var apiData struct {
				SubscriptionInfo *provider.SubscriptionInfo `json:"subscriptionInfo"`
			}
			_ = json.Unmarshal(data, &apiData)
			subInfo = apiData.SubscriptionInfo
		}
		return &ExternalProvider{
			Name:             pp.Name(),
			Type:             pp.Type().String(),
			VehicleType:      pp.VehicleType().String(),
			Count:            pp.Count(),
			UpdateAt:         pp.UpdatedAt(),
			Path:             pp.Vehicle().Path(),
			SubscriptionInfo: subInfo,
		}, nil
	case *rp.RuleSetProvider:
		return &ExternalProvider{
			Name:        pp.Name(),
			Type:        pp.Type().String(),
			VehicleType: pp.VehicleType().String(),
			Count:       pp.Count(),
			UpdateAt:    pp.UpdatedAt(),
			Path:        pp.Vehicle().Path(),
		}, nil
	default:
		return nil, errors.New("not external provider")
	}
}

func sideUpdateExternalProvider(p cp.Provider, bytes []byte) error {
	switch pp := p.(type) {
	case *provider.ProxySetProvider:
		_, _, err := pp.SideUpdate(bytes)
		if err != nil {
			return err
		}
		return nil
	case *rp.RuleSetProvider:
		_, _, err := pp.SideUpdate(bytes)
		if err != nil {
			return err
		}
		return nil
	default:
		return errors.New("not external provider")
	}
}

// updateListeners recreates all listeners from current config
func updateListeners() {
	if isRunning && currentConfig != nil {
		bindListeners()
	}
}

// Caller holds runLock. Startup publishes isRunning only after checking the binds.
func bindListeners() {
	listeners := currentConfig.Listeners
	general := currentConfig.General
	listener.PatchInboundListeners(listeners, tunnel.Tunnel, true)
	listener.SetAllowLan(general.AllowLan)
	inbound.SetSkipAuthPrefixes(general.SkipAuthPrefixes)
	inbound.SetAllowedIPs(general.LanAllowedIPs)
	inbound.SetDisAllowedIPs(general.LanDisAllowedIPs)
	listener.SetBindAddress(general.BindAddress)
	listener.ReCreateHTTP(general.Port, tunnel.Tunnel)
	listener.ReCreateSocks(general.SocksPort, tunnel.Tunnel)
	listener.ReCreateRedir(general.RedirPort, tunnel.Tunnel)
	listener.ReCreateTProxy(general.TProxyPort, tunnel.Tunnel)
	listener.ReCreateMixed(general.MixedPort, tunnel.Tunnel)
	listener.ReCreateShadowSocks(general.ShadowSocksConfig, tunnel.Tunnel)
	listener.ReCreateVmess(general.VmessConfig, tunnel.Tunnel)
	listener.ReCreateTuic(general.TuicServer, tunnel.Tunnel)
	// Desktop builds may include the `cmfa` tag, so gate TUN only on Android.
	if runtime.GOOS != "android" {
		listener.ReCreateTun(general.Tun, tunnel.Tunnel)
	}
}

// stopListeners stops all active listeners
func stopListeners() {
	listener.ReCreateHTTP(0, tunnel.Tunnel)
	listener.ReCreateSocks(0, tunnel.Tunnel)
	listener.ReCreateRedir(0, tunnel.Tunnel)
	listener.ReCreateTProxy(0, tunnel.Tunnel)
	listener.ReCreateMixed(0, tunnel.Tunnel)
	listener.ReCreateShadowSocks("", tunnel.Tunnel)
	listener.ReCreateVmess("", tunnel.Tunnel)
	listener.ReCreateTuic(LC.TuicServer{}, tunnel.Tunnel)
	if runtime.GOOS != "android" {
		listener.ReCreateTun(LC.Tun{}, tunnel.Tunnel)
	}
	listener.Cleanup()
}

func patchSelectGroup(mapping map[string]string) {
	for name, proxy := range proxiesWithProviders() {
		outbound, ok := proxy.(*adapter.Proxy)
		if !ok {
			continue
		}

		selector, ok := outbound.ProxyAdapter.(outboundgroup.SelectAble)
		if !ok {
			continue
		}
		if _, ok := selector.(automaticGroup); ok {
			// Automatic groups are initialized before executor publishes them.
			continue
		}

		selected, exist := mapping[name]
		if !exist {
			continue
		}

		selector.ForceSet(selected)
	}
}

func readFile(path string) ([]byte, error) {
	if _, err := os.Stat(path); os.IsNotExist(err) {
		return nil, err
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}

	return data, err
}

func updateConfig(params *UpdateParams) {
	runLock.Lock()
	defer runLock.Unlock()
	if currentConfig == nil {
		return
	}
	general := currentConfig.General
	if params.MixedPort != nil {
		general.MixedPort = *params.MixedPort
	}
	if params.Sniffing != nil {
		general.Sniffing = *params.Sniffing
		tunnel.SetSniffing(general.Sniffing)
	}
	if params.FindProcessMode != nil {
		general.FindProcessMode = *params.FindProcessMode
		tunnel.SetFindProcessMode(general.FindProcessMode)
	}
	if params.TCPConcurrent != nil {
		general.TCPConcurrent = *params.TCPConcurrent
		dialer.SetTcpConcurrent(general.TCPConcurrent)
	}
	if params.Interface != nil {
		general.Interface = *params.Interface
		dialer.DefaultInterface.Store(general.Interface)
	}
	if params.UnifiedDelay != nil {
		general.UnifiedDelay = *params.UnifiedDelay
		adapter.UnifiedDelay.Store(general.UnifiedDelay)
	}
	if params.Mode != nil {
		general.Mode = *params.Mode
		tunnel.SetMode(general.Mode)
	}
	if params.LogLevel != nil {
		general.LogLevel = *params.LogLevel
		log.SetLevel(general.LogLevel)
	}
	if params.IPv6 != nil {
		general.IPv6 = *params.IPv6
		resolver.DisableIPv6.Store(!general.IPv6)
	}
	if params.ExternalController != nil {
		currentConfig.Controller.ExternalController = *params.ExternalController
		if currentConfig.Controller.ExternalUI != "" {
			route.SetUIPath(currentConfig.Controller.ExternalUI)
		}
		route.ReCreateServer(&route.Config{
			Addr: currentConfig.Controller.ExternalController,
		})
	}

	if params.Tun != nil {
		general.Tun.Enable = params.Tun.Enable
		pendingTunEnable = params.Tun.Enable
		if params.Tun.AutoRoute != nil {
			general.Tun.AutoRoute = *params.Tun.AutoRoute
		}
		if params.Tun.Device != nil {
			general.Tun.Device = *params.Tun.Device
		}
		if runtime.GOOS != "android" && params.Tun.RouteAddress != nil {
			general.Tun.RouteAddress = *params.Tun.RouteAddress
		}
		if params.Tun.DNSHijack != nil {
			general.Tun.DNSHijack = *params.Tun.DNSHijack
		}
		if runtime.GOOS != "android" && params.Tun.Stack != nil {
			general.Tun.Stack = *params.Tun.Stack
		}
	}

	updateListeners()
}

func currentSetupIPv6() bool { return state.CurrentState.VpnProps.Ipv6 }

// Caller holds runLock. Mihomo temporarily changes general settings while parsing.
func parseSetupConfig(params *SetupParams, ipv6 bool) (*config.Config, error) {
	if err := checkCoreCompatibility(constant.Version, params.MinCoreVersion); err != nil {
		return nil, err
	}
	if params.Config == nil {
		return nil, errors.New("setup config is missing")
	}
	tun := params.Config.Tun
	congestion, err := tunCongestionController(tun.Stack, tun.CongestionController)
	if err != nil {
		return nil, err
	}
	if runtime.GOOS == "android" || params.AndroidRoutes != nil {
		settings := state.AndroidRouteSettings{IPv6: ipv6}
		if params.AndroidRoutes != nil {
			settings = *params.AndroidRoutes
		}
		tcpPeers := tun.Stack == constant.TunSystem || tun.Stack == constant.TunMixed
		plan, err := state.ResolveAndroidRoutes(tun.RouteAddress, tun.RouteExcludeAddress, settings, tcpPeers)
		if err != nil {
			return nil, err
		}
		plan.MTU, err = state.ResolveAndroidMTU(tun.MTU, plan.IPv6)
		if err != nil {
			return nil, err
		}
		if err := validateAndroidDNSHijack(tun.DNSHijack); err != nil {
			return nil, err
		}
		params.androidRoutePlan = plan
	}
	parseStart := time.Now()
	candidate, err := config.ParseRawConfig(params.Config)
	if err != nil {
		return nil, err
	}
	applyPlatformConfigLimits(candidate, runtime.GOOS)
	candidate.General.Tun.CongestionController = congestion
	log.Infoln("[Setup] ParseRawConfig took %s", time.Since(parseStart))
	return candidate, nil
}

// Caller holds runLock and has successfully parsed the candidate.
func applySetupConfig(params *SetupParams, candidate *config.Config, initial bool) error {
	tunEnable := candidate.General.Tun.Enable
	if runtime.GOOS == "android" || !isRunning {
		candidate.General.Tun.Enable = false
	}
	applyStart := time.Now()
	nextPickProfile, restoreProviderPicks := prepareAutomaticPicks(params, candidate)
	needsChoice := prepareGlobal(params, candidate)
	var required func(cp.Provider) bool
	var newCaches []string
	if initial {
		resources := requiredProfileResources(params, candidate)
		if len(resources) != 0 {
			if err := checkProfileCacheSources(candidate); err != nil {
				return err
			}
			newCaches = missingHTTPCaches(candidate)
			set := map[any]struct{}{}
			for _, resource := range resources {
				set[resource] = struct{}{}
			}
			required = func(provider cp.Provider) bool {
				_, required := set[provider]
				return required
			}
		}
	}
	retireProfileProviders(candidate)
	if required != nil {
		if err := executor.ApplyInitialConfig(candidate, true, restoreProviderPicks, required); err != nil {
			retireProfileProviders(nil)
			for _, path := range newCaches {
				if removeErr := os.Remove(path); removeErr != nil && !os.IsNotExist(removeErr) {
					log.Warnln("[Setup] could not discard a cache from the rejected initial profile")
				}
			}
			// The executor used the candidate's inner tunnel for bootstrap. Put
			// back the empty configuration before returning control to the app.
			if currentConfigIsBootstrap && currentConfig != nil {
				executor.ApplyConfig(currentConfig, true)
			}
			return err
		}
	} else {
		executor.ApplyConfigWithProviderPicks(candidate, true, restoreProviderPicks)
	}
	log.Infoln("[Setup] executor.ApplyConfig took %s", time.Since(applyStart))
	if params.OperationID == "" {
		go runtime.GC()
	}

	candidate.General.Tun.Enable = tunEnable
	pendingTunEnable = tunEnable
	if currentPickProfile.id != params.ProfileID {
		liveSelectorPicks = make(map[string]string)
	}
	currentConfig = candidate
	globalNeedsSelection = needsChoice
	currentConfigIsBootstrap = params.emptyBootstrap
	switchRevision++
	switchSnapshot = params.SnapshotKey
	if switchSnapshot == "" {
		switchSnapshot = params.OperationID // Backward-compatible snapshots.
	}
	switchSelections = make(map[string]uint64)
	appliedOperation = params.OperationID
	rememberSetupOperation(params.OperationID, operationReceipt{params.operationDigest, true})
	currentPickProfile = nextPickProfile
	currentAndroidRoutes = params.androidRoutePlan
	androidRouteRevision++
	extractProxyDescriptionsFromRaw(params.Config)
	computeMinHealthCheckInterval(params.Config)
	if params.TestURL != "" {
		currentTestURL = params.TestURL
	}

	// External-controller lifecycle is independent from TUN start/stop.
	// Recreate API server during setup so it survives app restarts without
	// requiring a manual UI toggle.
	if candidate.Controller.ExternalUI != "" {
		route.SetUIPath(candidate.Controller.ExternalUI)
	}
	route.ReCreateServer(&route.Config{
		Addr: candidate.Controller.ExternalController,
	})
	selections := maps.Clone(params.SelectedMap)
	if selections == nil {
		selections = make(map[string]string)
	}
	for name, selected := range liveSelectorPicks {
		// Apply only live changes from this same profile.
		proxy := candidate.Proxies[name]
		if proxy == nil || proxy.Type() != constant.Selector {
			delete(liveSelectorPicks, name)
			continue
		}
		selections[name] = selected
	}
	patchSelectGroup(selections)
	updateListeners()

	// Kick off pings immediately so the UI shows latencies as soon as the
	// profile loads, without waiting for each provider's health-check interval.
	runInitialProviderHealthChecks()
	startHealthCheckForwarder()
	return nil
}

func notifySetupApplied() {
	sendMessage(Message{
		Type: LoadedMessage,
		Data: "all",
	})
}

func UnmarshalJson(data []byte, v any) error {
	decoder := json.NewDecoder(b.NewReader(data))
	decoder.UseNumber()
	err := decoder.Decode(v)
	return err
}
