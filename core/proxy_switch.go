package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"os"
	"sync/atomic"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/component/resolver"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

type proxySwitchRequest struct {
	RoutingMode string `json:"routing-mode,omitempty"`
	Operation   string `json:"operation-id"`
	Profile     string `json:"profile-id"`
	Group       string `json:"group-name"`
	Target      string `json:"proxy-name"`
	Expect      string `json:"revision"`
	Query       bool   `json:"query"`
	Close       bool   `json:"close-connections"`
}

type proxySwitchResult struct {
	RoutingMode      string            `json:"routing-mode,omitempty"`
	Status           string            `json:"status"`
	Revision         string            `json:"revision"`
	Snapshot         string            `json:"snapshot-key"`
	Current          string            `json:"current"`
	Selected         string            `json:"selected"`
	Automatic        bool              `json:"automatic"`
	RouteChanged     bool              `json:"route-changed"`
	SelectionChanged bool              `json:"selection-changed"`
	ModeChanged      bool              `json:"mode-changed"`
	Cleanup          string            `json:"cleanup,omitempty"`
	AlreadyClosed    int               `json:"already-closed,omitempty"`
	CloseFailed      int               `json:"close-failed,omitempty"`
	Selections       map[string]string `json:"selections,omitempty"`
	Error            string            `json:"error,omitempty"`
}

type proxySwitchReceipt struct {
	request   proxySwitchRequest
	result    proxySwitchResult
	selection uint64
}

// All receipt and selection state is protected by runLock.
var (
	switchRevision      uint64
	switchTunRevision   atomic.Uint64
	switchSnapshot      string
	switchSelections    = make(map[string]uint64)
	liveSelectorPicks   = make(map[string]string)
	switchReceipts      = make(map[string]*proxySwitchReceipt)
	switchReceiptOrder  [64]string
	nextSwitchReceipt   int
	closingTrackers     = make(map[string]bool)
	pendingSwitchProbes = make(map[string]proxySwitchRequest)
	legacySwitchID      atomic.Uint64
)

func noteProxySelection(group, selected string) {
	switchSelections[group]++
	if proxy := tunnel.Proxies()[group]; proxy != nil && proxy.Type() == C.Selector {
		liveSelectorPicks[group] = selected
	}
}

func rememberProxySwitch(receipt *proxySwitchReceipt) {
	id := receipt.request.Operation
	delete(switchReceipts, switchReceiptOrder[nextSwitchReceipt])
	switchReceiptOrder[nextSwitchReceipt] = id
	nextSwitchReceipt = (nextSwitchReceipt + 1) % len(switchReceiptOrder)
	switchReceipts[id] = receipt
}

func proxySwitchState(proxy C.Proxy, revision string) proxySwitchResult {
	result := proxySwitchResult{Revision: revision, Snapshot: switchSnapshot}
	if group := automaticGroupOf(proxy); group != nil {
		result.Current = group.Now()
		result.Selected, _ = group.AutomaticSelection()
		result.Automatic = result.Selected == ""
	} else if selector, ok := proxy.Adapter().(*outboundgroup.Selector); ok {
		result.Current = selector.Now()
		result.Selected = selector.Selected()
	}
	return result
}

func proxySwitchLocked(req proxySwitchRequest, prepared func() error) (result proxySwitchResult, receipt *proxySwitchReceipt, close []statistic.Tracker) {
	revision := liveProxySwitchRevision()
	if currentConfig == nil || req.Profile != currentPickProfile.id || (req.Expect != "" && req.Expect != revision) {
		return proxySwitchResult{Status: "stale", Error: "The active profile changed"}, nil, nil
	}
	if req.Query && req.Group == "" {
		selections := make(map[string]string)
		for name, proxy := range tunnel.Proxies() {
			if group := automaticGroupOf(proxy); group != nil {
				selections[name], _ = group.AutomaticSelection()
			} else if selector, ok := proxy.Adapter().(*outboundgroup.Selector); ok {
				selections[name] = selector.Selected()
			}
		}
		return proxySwitchResult{Status: "state", Revision: revision, Snapshot: switchSnapshot, Selections: selections}, nil, nil
	}

	group := tunnel.Proxies()[req.Group]
	if group == nil {
		return proxySwitchResult{Status: "rejected", Error: "Proxy group not found"}, nil, nil
	}
	selector, ok := group.Adapter().(outboundgroup.SelectAble)
	if !ok {
		return proxySwitchResult{Status: "rejected", Error: "Proxy group does not support manual selection"}, nil, nil
	}
	result = proxySwitchState(group, revision)
	if previous := switchReceipts[req.Operation]; previous != nil {
		if previous.request.Group != req.Group || previous.request.Profile != req.Profile ||
			previous.result.Revision != revision ||
			(!req.Query && previous.request != req) ||
			previous.selection != switchSelections[req.Group] ||
			previous.result.Selected != result.Selected ||
			previous.result.Automatic != result.Automatic {
			result.Status = "stale"
			return result, nil, nil
		}
		confirmed := previous.result
		confirmed.Current = result.Current
		return confirmed, nil, nil
	}
	if pending, ok := pendingSwitchProbes[req.Operation]; ok {
		result.Status = "stale"
		if pending.Group == req.Group && pending.Profile == req.Profile &&
			(req.Query || pending == req) {
			result.Status = "pending"
		}
		return result, nil, nil
	}
	if req.Query {
		result.Status = "state"
		if req.Operation != "" {
			result.Status = "unknown"
		}
		return result, nil, nil
	}
	if req.Operation == "" || req.Expect == "" {
		result.Status = "rejected"
		result.Error = "Missing selection operation or revision"
		return result, nil, nil
	}
	before := result
	var previous []statistic.Tracker
	if req.Close {
		previous = trackedConnections()
	}
	result.Status = "rejected"
	if req.Target == "" {
		if automaticGroupOf(group) == nil {
			result.Error = "This group has no automatic mode"
			return result, nil, nil
		}
		selector.ForceSet("")
	} else {
		var err error
		if prepared != nil {
			err = prepared()
		} else {
			err = selector.Set(req.Target)
		}
		if err != nil {
			result.Error = "Proxy is unavailable in this group or selection changed"
			rememberProxySwitch(&proxySwitchReceipt{request: req, result: result, selection: switchSelections[req.Group]})
			return result, nil, nil
		}
	}

	result = proxySwitchState(group, revision)
	result.Status = "accepted"
	result.RouteChanged = result.Current != before.Current
	result.SelectionChanged = result.Selected != before.Selected
	result.ModeChanged = result.Automatic != before.Automatic
	noteProxySelection(req.Group, result.Selected)
	if result.RouteChanged {
		if req.Close {
			close = claimTrackedConnections(previous)
			result.Cleanup = "closing"
		} else {
			resolver.ResetConnection()
			result.Cleanup = "dns-reset"
		}
	}
	receipt = &proxySwitchReceipt{request: req, result: result, selection: switchSelections[req.Group]}
	rememberProxySwitch(receipt)
	return result, receipt, close
}

func liveProxySwitchRevision() string {
	return fmt.Sprintf("%s:%d:%d", setupProcessID, switchRevision, switchTunRevision.Load())
}

func handleProxySwitch(req proxySwitchRequest) string {
	if req.RoutingMode != "" {
		data, _ := json.Marshal(switchRoutingMode(req))
		return string(data)
	}
	runLock.Lock()
	data, _ := json.Marshal(runProxySwitch(req))
	return string(data)
}

// runProxySwitch enters with runLock held and always releases it.
func runProxySwitch(req proxySwitchRequest) proxySwitchResult {
	var prepared func() error
	if !req.Query && req.Operation != "" && req.Target != "" &&
		req.Profile == currentPickProfile.id && req.Expect == liveProxySwitchRevision() &&
		switchReceipts[req.Operation] == nil && pendingSwitchProbes[req.Operation].Operation == "" {
		if proxy := tunnel.Proxies()[req.Group]; proxy != nil {
			if fallback, ok := proxy.Adapter().(*outboundgroup.Fallback); ok {
				probe, commit, err := fallback.PrepareManualSelection(req.Target)
				prepared = commit
				if err != nil {
					prepared = func() error { return err }
				}
				if probe != nil {
					pendingSwitchProbes[req.Operation] = req
					runLock.Unlock()
					probe()
					runLock.Lock()
					delete(pendingSwitchProbes, req.Operation)
				}
			}
		}
	}
	result, receipt, close := proxySwitchLocked(req, prepared)
	runLock.Unlock()
	if receipt != nil && result.Cleanup == "closing" {
		result.Cleanup = "closed"
		result.AlreadyClosed, result.CloseFailed = closeTrackedConnections(close)
		if result.CloseFailed > 0 {
			result.Cleanup = "close-failed"
		}
		runLock.Lock()
		receipt.result = result
		runLock.Unlock()
	}
	return result
}

// Snapshot the trackers under runLock and close only those trackers outside
// it. Overlapping switches cannot schedule the same session twice.
func trackedConnections() []statistic.Tracker {
	var trackers []statistic.Tracker
	statistic.DefaultManager.Range(func(tracker statistic.Tracker) bool {
		trackers = append(trackers, tracker)
		return true
	})
	return trackers
}

func takeTrackedConnections() []statistic.Tracker {
	return claimTrackedConnections(trackedConnections())
}

func claimTrackedConnections(trackers []statistic.Tracker) []statistic.Tracker {
	var claimed []statistic.Tracker
	for _, tracker := range trackers {
		if !closingTrackers[tracker.ID()] {
			closingTrackers[tracker.ID()] = true
			claimed = append(claimed, tracker)
		}
	}
	return claimed
}

// A layered connection can join several close errors. Every layer must
// have been closed already to suppress the warning.
func alreadyClosedError(err error) bool {
	switch e := err.(type) {
	case interface{ Unwrap() []error }:
		errs := e.Unwrap()
		for _, nested := range errs {
			if nested != nil && !alreadyClosedError(nested) {
				return false
			}
		}
		return len(errs) != 0
	case interface{ Unwrap() error }:
		return alreadyClosedError(e.Unwrap())
	default:
		return errors.Is(err, net.ErrClosed) || errors.Is(err, os.ErrClosed)
	}
}

// The peer or the forwarding loop may finish a session between the
// snapshot and Close. Only an actual failure needs a warning in the UI.
func closeTrackedConnections(trackers []statistic.Tracker) (alreadyClosed, failed int) {
	for _, tracker := range trackers {
		err := tracker.Close()
		if alreadyClosedError(err) {
			alreadyClosed++
		} else if err != nil {
			failed++
		}
	}
	runLock.Lock()
	defer runLock.Unlock()
	for _, tracker := range trackers {
		delete(closingTrackers, tracker.ID())
	}
	return alreadyClosed, failed
}
