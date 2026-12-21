package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/outbound"
	"github.com/metacubex/mihomo/common/utils"
	"github.com/metacubex/mihomo/log"
)

func TestUnifiedDelayProbe(t *testing.T) {
	previous := adapter.UnifiedDelay.Load()
	defer adapter.UnifiedDelay.Store(previous)
	expected, err := utils.NewUnsignedRanges[uint16]("204")
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		name          string
		first, second int
		wantRequests  int32
		wantAlive     bool
	}{
		{"disabled", 204, 0, 1, true},
		{"connection-close", 204, 0, 1, true},
		{"dropped-connection", 204, 0, 2, true},
		{"deadline", 204, 0, 2, true},
		{"wrong-first-status", 503, 0, 2, false},
		{"wrong-second-status", 204, 503, 2, false},
		{"warm-success", 204, 204, 2, true},
		{"first-request-failed", 0, 0, 1, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			adapter.UnifiedDelay.Store(tc.name != "disabled")
			var count atomic.Int32
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.Method != http.MethodHead {
					t.Errorf("unexpected method %s", r.Method)
				}
				status := tc.first
				if count.Add(1) == 1 {
					if tc.name == "connection-close" {
						w.Header().Set("Connection", "close")
					}
				} else {
					if tc.name == "deadline" {
						<-r.Context().Done()
						return
					}
					status = tc.second
				}
				if status == 0 {
					panic(http.ErrAbortHandler)
				}
				w.WriteHeader(status)
			}))
			defer server.Close()

			proxy := adapter.NewProxy(outbound.NewDirect())
			events := log.Subscribe()
			defer log.UnSubscribe(events)
			ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
			defer cancel()
			before := adapter.URLTestTotals()
			delay, err := proxy.URLTest(ctx, server.URL, expected)
			want := before
			if tc.wantAlive {
				want.OK++
			} else {
				want.Failed++
			}
			switch tc.name {
			case "connection-close":
				want.WarmSkipped++
			case "dropped-connection", "deadline", "wrong-first-status":
				want.WarmFailed++
			case "wrong-second-status", "warm-success":
				want.WarmOK++
			}
			if got := adapter.URLTestTotals(); got != want {
				t.Errorf("probe totals = %+v, want %+v", got, want)
			}
			if (err != nil) != (tc.first == 0) || (delay == 0) != (tc.first == 0) {
				t.Errorf("delay=%d, error=%v", delay, err)
			}
			if tc.name == "deadline" && delay >= 400 {
				t.Errorf("failed second HEAD inflated the first measurement to %d ms", delay)
			}
			if got := count.Load(); got != tc.wantRequests {
				t.Errorf("received %d HEAD requests, want %d", got, tc.wantRequests)
			}
			if checked, alive := proxy.HealthCheckResult(server.URL, expected); !checked || alive != tc.wantAlive {
				t.Errorf("checked=%v, alive=%v, want alive=%v", checked, alive, tc.wantAlive)
			}
			// Drain the asynchronous logger through a marker sent after URLTest.
			log.Debugln("end of probe %s", server.URL)
			for event := range events {
				if event.Payload == "end of probe "+server.URL {
					break
				}
				if event.LogLevel >= log.WARNING && strings.Contains(event.Payload, server.URL) {
					t.Errorf("unexpected probe warning or error: %s", event.Payload)
				}
			}
		})
	}
}
