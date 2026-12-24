package main

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"time"

	"github.com/metacubex/mihomo/component/geodata"
	"github.com/metacubex/mihomo/component/proxydialer"
	"github.com/metacubex/mihomo/config"
	C "github.com/metacubex/mihomo/constant"
	P "github.com/metacubex/mihomo/constant/provider"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

type profileResource interface {
	Name() string
	Vehicle() P.Vehicle
	PrepareProfileResource(context.Context, func(string) (C.Dialer, bool)) error
	SavePreparedProfileResource() error
}

// Access to the setup generation is protected by runLock. Network preparation
// never holds runLock, and a stopped or superseded candidate cannot be applied.
var pendingSetupCancel context.CancelFunc
var setupGeneration uint64
var pendingSetupOperation string
var pendingSetupDigest [32]byte

type operationReceipt struct {
	digest  [32]byte
	applied bool
}

// Protected by runLock. Retain a bounded replay window across profile switches.
var recentSetupOperations = make(map[string]operationReceipt)
var setupOperationOrder [64]string
var nextSetupOperation int

func rememberSetupOperation(id string, receipt operationReceipt) {
	if id == "" {
		return
	}
	if _, exists := recentSetupOperations[id]; !exists {
		delete(recentSetupOperations, setupOperationOrder[nextSetupOperation])
		setupOperationOrder[nextSetupOperation] = id
		nextSetupOperation = (nextSetupOperation + 1) % len(setupOperationOrder)
	}
	recentSetupOperations[id] = receipt
}

func cancelPendingSetup() {
	setupGeneration++
	if pendingSetupOperation != "" {
		rememberSetupOperation(pendingSetupOperation, operationReceipt{})
		pendingSetupOperation = ""
	}
	if pendingSetupCancel != nil {
		pendingSetupCancel()
		pendingSetupCancel = nil
	}
}

func requiredProfileResources(params *SetupParams, candidate *config.Config) []profileResource {
	resourceByName := map[string]profileResource{}
	add := func(key string, value any) {
		if resource, ok := value.(profileResource); ok {
			resourceByName[key] = resource
		}
	}
	for _, rule := range candidate.Rules {
		for _, name := range rule.ProviderNames() {
			add("rule/"+name, candidate.RuleProviders[name])
		}
	}
	for _, rules := range candidate.SubRules {
		for _, rule := range rules {
			for _, name := range rule.ProviderNames() {
				add("rule/"+name, candidate.RuleProviders[name])
			}
		}
	}
	if candidate.DNS.Enable {
		addRule := func(value string) {
			if strings.HasPrefix(strings.ToLower(value), "rule-set:") {
				add("rule/"+value[9:], candidate.RuleProviders[value[9:]])
			}
		}
		for _, policy := range candidate.DNS.NameServerPolicy {
			addRule(policy.Domain)
		}
		for _, policy := range candidate.DNS.ProxyServerPolicy {
			addRule(policy.Domain)
		}
		for _, values := range [][]string{
			params.Config.DNS.FallbackFilter.IPCIDR, params.Config.DNS.FallbackFilter.Domain,
			params.Config.DNS.FakeIPFilter,
		} {
			for _, value := range values {
				addRule(value)
			}
		}
	}

	for _, proxy := range candidate.Proxies {
		if group, ok := proxy.Adapter().(interface{ Providers() []P.ProxyProvider }); ok {
			for _, provider := range group.Providers() {
				add("proxy/"+provider.Name(), provider)
			}
		}
	}
	keys := make([]string, 0, len(resourceByName))
	for key := range resourceByName {
		keys = append(keys, key)
	}
	// Prepare proxy/* before rule/* so provider-backed groups already have
	// candidate members when fetching their rule sets.
	slices.Sort(keys)
	result := make([]profileResource, 0, len(keys))
	for _, key := range keys {
		result = append(result, resourceByName[key])
	}
	return result
}

type providerCache struct {
	vehicle P.Vehicle
	format  string
}

func providerVehicles(cfg *config.Config) []providerCache {
	result := make([]providerCache, 0, len(cfg.RuleProviders)+len(cfg.Providers))
	add := func(value any) {
		if resource, ok := value.(interface{ Vehicle() P.Vehicle }); ok {
			cache := providerCache{vehicle: resource.Vehicle(), format: "proxy"}
			if provider, ok := value.(interface{ ProfileCacheFormat() string }); ok {
				cache.format = provider.ProfileCacheFormat()
			}
			result = append(result, cache)
		}
	}
	for _, provider := range cfg.RuleProviders {
		add(provider)
	}
	for _, provider := range cfg.Providers {
		add(provider)
	}
	return result
}

func checkProfileCacheSources(configs ...*config.Config) error {
	// Two providers can refer to the same local source. HTTP caches are scoped
	// by Flutter to a profile and URL. Refuse aliases from raw/legacy snapshots
	// where an HTTP cache would have two different sources.
	type source struct {
		request string
		kind    P.VehicleType
		format  string
	}
	paths := map[string]source{}
	for _, cfg := range configs {
		for _, cache := range providerVehicles(cfg) {
			vehicle := cache.vehicle
			path := filepath.Clean(vehicle.Path())
			request := vehicle.Url()
			if http, ok := vehicle.(interface{ ProfileCacheIdentity() string }); ok {
				request = http.ProfileCacheIdentity()
			}
			key := source{request, vehicle.Type(), cache.format}
			if previous, ok := paths[path]; ok && previous != key &&
				(previous.kind == P.HTTP || key.kind == P.HTTP) {
				return errors.New("providers share a cache path across different sources")
			}
			paths[path] = key
		}
	}
	return nil
}

func missingHTTPCaches(candidate *config.Config) []string {
	paths := make(map[string]struct{})
	for _, cache := range providerVehicles(candidate) {
		if cache.vehicle.Type() != P.HTTP {
			continue
		}
		path := filepath.Clean(cache.vehicle.Path())
		if _, err := os.Lstat(path); os.IsNotExist(err) {
			paths[path] = struct{}{}
		}
	}
	result := make([]string, 0, len(paths))
	for path := range paths {
		result = append(result, path)
	}
	return result
}

// A named download must never resolve against a same-named live proxy.
// Resolve the candidate group for each destination (including redirects),
// without touching health checks or installing it into the running tunnel.
type preparationProxy struct{ C.Proxy }

func (p preparationProxy) DialContext(ctx context.Context, metadata *C.Metadata) (C.Conn, error) {
	proxy := p.Proxy
	for depth := 0; depth < 64; depth++ {
		// COMPATIBLE is the implicit direct fallback of an empty group.
		// A dialer-proxy would look up its next hop in the live tunnel.
		if proxy.Type() == C.Compatible || proxy.ProxyInfo().DialerProxy != "" {
			return nil, errors.New("provider route is not ready")
		}
		next := proxy.Unwrap(metadata, false)
		if next == nil {
			return proxy.DialContext(ctx, metadata)
		}
		proxy = next
	}
	return nil, errors.New("provider route is too deep")
}

func prepareProfileResources(ctx context.Context, resources []profileResource, active, candidate *config.Config) error {
	if err := checkProfileCacheSources(active, candidate); err != nil {
		return err
	}
	route := func(name string) (C.Dialer, bool) {
		if name == "" || name == "DIRECT" {
			return nil, name == "" || tunnel.Proxies()["DIRECT"] != nil
		}
		proxy := candidate.Proxies[name]
		if proxy == nil {
			return nil, false
		}
		return proxydialer.New(preparationProxy{proxy}, false), true
	}
	for _, resource := range resources {
		if err := ctx.Err(); err != nil {
			return err
		}
		if err := resource.PrepareProfileResource(ctx, route); err != nil {
			return err
		}
	}
	return ctx.Err()
}

func setupConfig(params *SetupParams) (result error) {
	runLock.Lock()
	if params.OperationID != "" {
		if receipt, seen := recentSetupOperations[params.OperationID]; seen {
			activeOperation := appliedOperation
			runLock.Unlock()
			if receipt.applied && receipt.digest == params.operationDigest && params.OperationID == activeOperation {
				return nil
			}
			return errors.New("profile setup operation was already used")
		}
		if params.OperationID == pendingSetupOperation {
			matches := params.operationDigest == pendingSetupDigest
			runLock.Unlock()
			if matches {
				return errors.New("setupConfig operation in progress")
			}
			return errors.New("profile setup operation payload differs")
		}
	}
	cancelPendingSetup()
	generation := setupGeneration
	pendingSetupOperation = params.OperationID
	pendingSetupDigest = params.operationDigest
	releaseGeo := geodata.LockProfileChange()
	var closing []statistic.Tracker
	defer func() {
		if generation == setupGeneration {
			pendingSetupOperation = ""
			if result != nil && params.OperationID != "" {
				rejectedOperation = params.OperationID
			}
			rememberSetupOperation(params.OperationID, operationReceipt{params.operationDigest, result == nil})
		}
		releaseGeo()
		runLock.Unlock()
		if len(closing) > 0 {
			if _, failed := closeTrackedConnections(closing); failed > 0 {
				log.Warnln("[Setup] failed to close %d previous profile connections", failed)
			}
		}
	}()
	candidate, err := parseSetupConfig(params, currentSetupIPv6())
	if err != nil {
		return err
	}
	// A desktop or Flutter startup with no selected profile installs an
	// explicit empty config. Only that bootstrap, while it serves no traffic,
	// can use the same candidate inner tunnel as an autonomous cold start.
	initial := currentConfig == nil ||
		(currentConfigIsBootstrap && !isRunning && !tunUp.Load() &&
			currentConfig.Controller.ExternalController == "")
	if !initial {
		resources := requiredProfileResources(params, candidate)
		if len(resources) != 0 {
			active := currentConfig
			ctx, cancel := context.WithTimeout(context.Background(), 40*time.Second)
			pendingSetupCancel = cancel
			releaseGeo()
			runLock.Unlock()
			err := prepareProfileResources(ctx, resources, active, candidate)
			cancel()
			runLock.Lock()
			releaseGeo = geodata.LockProfileChange()
			if generation != setupGeneration {
				return errors.New("profile setup was superseded")
			}
			pendingSetupCancel = nil
			if err != nil {
				return fmt.Errorf("profile resource preparation: %w", err)
			}
			for _, resource := range resources {
				if err := resource.SavePreparedProfileResource(); err != nil {
					return err
				}
			}
		}
	}
	// Snapshot after provider preparation, before any traffic can use the
	// replacement. A reload of the same profile must keep existing sessions.
	var previous []statistic.Tracker
	if params.CloseConnections && (isRunning || tunUp.Load()) &&
		currentPickProfile.id != "" && params.ProfileID != "" && currentPickProfile.id != params.ProfileID {
		previous = trackedConnections()
	}
	if err := applySetupConfig(params, candidate, initial); err != nil {
		return err
	}
	closing = claimTrackedConnections(previous)
	notifySetupApplied()
	return nil
}

// Stop an obsolete updater before the replacement starts writing the same
// cache. Existing users of already parsed proxy/rule objects can still read.
func retireProfileProviders(candidate *config.Config) {
	retire := func(provider any) {
		if resource, ok := provider.(interface {
			Vehicle() P.Vehicle
			Close() error
		}); ok {
			_ = resource.Close()
		}
	}
	for name, provider := range tunnel.RuleProviders() {
		if candidate == nil || provider != candidate.RuleProviders[name] {
			retire(provider)
		}
	}
	for name, provider := range tunnel.Providers() {
		if candidate == nil || provider != candidate.Providers[name] {
			retire(provider)
		}
	}
}
