package main

import (
	"encoding/json"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/outboundgroup"
	C "github.com/metacubex/mihomo/constant"
)

// This view belongs to the app's list action. Mihomo's external controller
// still uses its own full proxy representation.
type proxyNodeView struct {
	Name              string `json:"name"`
	Type              string `json:"type"`
	ServerDescription string `json:"serverDescription,omitempty"`
	ProviderName      string `json:"provider-name,omitempty"`
}

// Called with runLock held. The result owns its data and can be encoded
// after unlocking; no encoder calls methods on live proxies or groups.
func proxyViews() map[string]any {
	proxies := proxiesWithProviders()
	proxyDescMu.RLock()
	descriptions := proxyDescriptions // Replaced as a whole, never edited in place.
	proxyDescMu.RUnlock()

	result := make(map[string]any, len(proxies))
	nodes := make([]proxyNodeView, 0, len(proxies))
	for name, proxy := range proxies {
		outbound := proxy.Adapter()
		_, wrapped := proxy.(*adapter.Proxy)
		_, group := outbound.(outboundgroup.ProxyGroup)
		if wrapped && !group && proxy.Type() != C.Relay {
			nodes = append(nodes, proxyNodeView{
				Name:              proxy.Name(),
				Type:              proxy.Type().String(),
				ServerDescription: descriptions[name],
				ProviderName:      proxy.ProxyInfo().ProviderName,
			})
			result[name] = &nodes[len(nodes)-1]
			continue
		}

		marshal := proxy.MarshalJSON
		if wrapped && group {
			// Keep native Now() and provider/member ordering, including Held
			// picks. Skip the wrapper that adds health and transport metadata.
			marshal = outbound.MarshalJSON
		}
		data, err := marshal()
		if err != nil {
			continue
		}
		var view map[string]any
		if json.Unmarshal(data, &view) != nil || view == nil {
			continue
		}
		view["name"] = proxy.Name()
		if name == "GLOBAL" && missingGlobalChoice() {
			view["requires-choice"] = true
		}
		if selector, ok := outbound.(*outboundgroup.Selector); ok {
			view["fixed"] = selector.Selected()
		}
		if desc := descriptions[name]; desc != "" {
			view["serverDescription"] = desc
		}
		result[name] = view
	}
	return result
}
