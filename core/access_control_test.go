package main

import (
	"core/state"
	"testing"
)

func TestAccessControlStateReplacesOldSnapshot(t *testing.T) {
	previous := *state.CurrentState
	t.Cleanup(func() { *state.CurrentState = previous })

	const enabled = `{"vpn-props":{"accessControl":{"enable":true,"mode":"acceptSelected","acceptList":["a"]}}}`
	for _, tc := range []struct {
		name    string
		json    string
		wantNil bool
	}{
		{"disabled", `{"vpn-props":{"accessControl":{"enable":false,"mode":"acceptSelected","acceptList":["a"]}}}`, false},
		{"legacy missing enable", `{"vpn-props":{"accessControl":{"mode":"acceptSelected","acceptList":["a"]}}}`, false},
		{"null enable and lists", `{"vpn-props":{"accessControl":{"enable":null,"acceptList":null}}}`, false},
		{"null access control", `{"vpn-props":{"accessControl":null}}`, true},
		{"legacy missing access control", `{"vpn-props":{}}`, true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if err := handleSetState(enabled); err != nil {
				t.Fatal(err)
			}
			applied := state.CurrentState.VpnProps.AccessControl
			if applied == nil || !applied.Enable || len(applied.AcceptList) != 1 {
				t.Fatalf("enabled snapshot lost: %+v", applied)
			}
			if err := handleSetState(tc.json); err != nil {
				t.Fatal(err)
			}
			applied = state.CurrentState.VpnProps.AccessControl
			if (applied == nil) != tc.wantNil || applied != nil && applied.Enable {
				t.Fatalf("obsolete access control stayed enabled: %+v", applied)
			}
		})
	}
}

func TestInvalidAccessControlSnapshotPreservesPreviousPolicy(t *testing.T) {
	previous := *state.CurrentState
	t.Cleanup(func() { *state.CurrentState = previous })

	if err := handleSetState(`{"vpn-props":{"accessControl":{"enable":true,"rejectList":["old"]}}}`); err != nil {
		t.Fatal(err)
	}
	if err := handleSetState(`{"vpn-props":{"accessControl":{"enable":false,"rejectList":42}}}`); err == nil {
		t.Fatal("expected invalid snapshot to be rejected")
	}
	ac := state.CurrentState.VpnProps.AccessControl
	if ac == nil || !ac.Enable || len(ac.RejectList) != 1 || ac.RejectList[0] != "old" {
		t.Fatalf("failed snapshot changed applied access control: %+v", ac)
	}
}
