//go:build android && cgo

package tun

import "C"
import (
	"core/state"
	"fmt"

	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/listener/sing_tun"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
)

type Props struct {
	Fd       int    `json:"fd"`
	Gateway  string `json:"gateway"`
	Gateway6 string `json:"gateway6"`
	Portal   string `json:"portal"`
	Portal6  string `json:"portal6"`
	Dns      string `json:"dns"`
	Dns6     string `json:"dns6"`
}

func Start(fd int, cfg LC.Tun, plan state.AndroidRoutePlan) (listener *sing_tun.Listener, err error) {
	defer func() {
		if r := recover(); r != nil {
			log.Errorln("startTUN panic recovered: %v", r)
			listener = nil
			err = fmt.Errorf("tun init panic: %v", r)
		}
	}()
	listener, err = sing_tun.New(androidListenerOptions(fd, cfg, plan), tunnel.Tunnel)
	if err != nil {
		return nil, err
	}

	return listener, nil
}
