package state

const DefaultIpv4Address = "172.19.0.1/30"
const DefaultIpv6Address = "fdfe:dcba:9876::1/126"

type AndroidVpnOptions struct {
	AndroidRoutePlan
	RouteRevision        uint64         `json:"routeRevision"`
	Stack                string         `json:"stack"`
	CongestionController string         `json:"congestionController,omitempty"`
	Enable               bool           `json:"enable"`
	Port                 int            `json:"port"`
	AccessControl        *AccessControl `json:"accessControl"`
	AllowBypass          bool           `json:"allowBypass"`
	SystemProxy          bool           `json:"systemProxy"`
	BypassDomain         []string       `json:"bypassDomain"`
	Ipv4Address          string         `json:"ipv4Address"`
	Ipv6Address          string         `json:"ipv6Address"`
	IncludePackage       []string       `json:"includePackage"`
	ExcludePackage       []string       `json:"excludePackage"`
}

type AccessControl struct {
	Enable     bool     `json:"enable"`
	Mode       string   `json:"mode"`
	AcceptList []string `json:"acceptList"`
	RejectList []string `json:"rejectList"`
}

type AndroidVpnRawOptions struct {
	Enable        bool           `json:"enable"`
	AccessControl *AccessControl `json:"accessControl"`
	AllowBypass   bool           `json:"allowBypass"`
	SystemProxy   bool           `json:"systemProxy"`
	Ipv6          bool           `json:"ipv6"`
}

type State struct {
	VpnProps           AndroidVpnRawOptions `json:"vpn-props"`
	CurrentProfileName string               `json:"current-profile-name"`
	BypassDomain       []string             `json:"bypass-domain"`
}

var CurrentState = &State{
	CurrentProfileName: "",
}
