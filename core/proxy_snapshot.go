package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"

	"github.com/metacubex/mihomo/adapter"
)

type proxySnapshotReply struct {
	Snapshot   string              `json:"snapshot"`
	Unmodified bool                `json:"notModified,omitempty"`
	Probes     adapter.ProbeTotals `json:"probes"`
	proxies    []byte
}

// Fingerprint the same detached bytes that go on the wire. Reading the live
// objects a second time could pair a token with a different selection.
func readProxySnapshot(previous string) (proxySnapshotReply, error) {
	runLock.Lock()
	revision := liveProxySwitchRevision()
	views := map[string]any{}
	if currentConfig != nil {
		views = proxyViews()
	}
	runLock.Unlock()

	proxies, err := json.Marshal(views)
	if err != nil {
		return proxySnapshotReply{}, err
	}
	token := proxySnapshotToken(revision, proxies)
	// Diagnostics travel with normal refreshes, outside the cache validator.
	reply := proxySnapshotReply{Snapshot: token, Probes: adapter.URLTestTotals()}
	if token == previous {
		reply.Unmodified = true
	} else {
		reply.proxies = proxies
	}
	return reply, nil
}

func proxySnapshotToken(revision string, data []byte) string {
	digest := sha256.Sum256(data)
	return revision + ":" + hex.EncodeToString(digest[:])
}

// Encode the small envelope with the standard escaper. Its data object is
// last, so we can insert the bytes already produced by json.Marshal without
// making the encoder validate and escape the entire proxy list a second time.
func encodeFullProxySnapshot(result ActionResult, reply proxySnapshotReply) ([]byte, error) {
	header, err := json.Marshal(struct {
		ID     string             `json:"id"`
		Method Method             `json:"method"`
		Code   int                `json:"code"`
		Data   proxySnapshotReply `json:"data"`
	}{result.Id, result.Method, result.Code, reply})
	if err != nil {
		return nil, err
	}
	const field = `,"proxies":`
	data := make([]byte, 0, len(header)+len(field)+len(reply.proxies))
	data = append(data, header[:len(header)-2]...)
	data = append(data, field...)
	data = append(data, reply.proxies...)
	return append(data, '}', '}'), nil
}
