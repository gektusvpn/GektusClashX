package main

import (
	"context"
	"errors"
	"fmt"
	"path/filepath"
	"slices"
	"strings"
	"time"

	"github.com/metacubex/mihomo/component/geodata"
	"github.com/metacubex/mihomo/config"
	P "github.com/metacubex/mihomo/constant/provider"
	"github.com/metacubex/mihomo/tunnel"
)

type profileResource interface {
	Name() string
	Vehicle() P.Vehicle
	PrepareProfileResource(context.Context, func(string) bool) error
}

// Access to the setup generation is protected by runLock. Network preparation
// never holds runLock, and a stopped or superseded candidate cannot be applied.
var pendingSetupCancel context.CancelFunc
var setupGeneration uint64
var pendingSetupOperation string
var cancelledSetupOperation string

func cancelPendingSetup() {
	setupGeneration++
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
	slices.Sort(keys)
	result := make([]profileResource, 0, len(keys))
	for _, key := range keys {
		result = append(result, resourceByName[key])
	}
	return result
}

func providerVehicles(cfg *config.Config) []P.Vehicle {
	result := make([]P.Vehicle, 0, len(cfg.RuleProviders)+len(cfg.Providers))
	add := func(value any) {
		if resource, ok := value.(interface{ Vehicle() P.Vehicle }); ok {
			result = append(result, resource.Vehicle())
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

func prepareProfileResources(ctx context.Context, resources []profileResource, active, candidate *config.Config) error {
	// Two providers can refer to the same local source. HTTP caches are scoped
	// by Flutter to a profile and URL. Refuse aliases from raw/legacy snapshots
	// where an HTTP cache would have two different sources.
	type source struct {
		url  string
		kind P.VehicleType
	}
	paths := map[string]source{}
	for _, cfg := range []*config.Config{active, candidate} {
		for _, vehicle := range providerVehicles(cfg) {
			path := filepath.Clean(vehicle.Path())
			key := source{vehicle.Url(), vehicle.Type()}
			if previous, ok := paths[path]; ok && previous != key {
				return errors.New("providers share a cache path across different sources")
			}
			paths[path] = key
		}
	}
	for _, resource := range resources {
		if err := ctx.Err(); err != nil {
			return err
		}
		if err := resource.PrepareProfileResource(ctx, func(proxy string) bool {
			// The candidate's proxy graph is not installed yet. Only the live
			// default routing and the explicit built-in DIRECT are unambiguous.
			return proxy == "" || (proxy == "DIRECT" && tunnel.Proxies()["DIRECT"] != nil)
		}); err != nil {
			return err
		}
	}
	return ctx.Err()
}

func setupConfig(params *SetupParams) (result error) {
	runLock.Lock()
	if params.OperationID != "" && params.OperationID == cancelledSetupOperation {
		runLock.Unlock()
		return errors.New("profile setup was cancelled")
	}
	cancelPendingSetup()
	generation := setupGeneration
	pendingSetupOperation = params.OperationID
	releaseGeo := geodata.LockProfileChange()
	defer func() {
		if generation == setupGeneration {
			pendingSetupOperation = ""
			if result != nil && params.OperationID != "" {
				rejectedOperation = params.OperationID
			}
		}
		releaseGeo()
		runLock.Unlock()
	}()
	candidate, err := parseSetupConfig(params, currentSetupIPv6())
	if err != nil {
		return err
	}
	if currentConfig != nil {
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
		}
	}
	if err := applySetupConfig(params, candidate); err != nil {
		return err
	}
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
