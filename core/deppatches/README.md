# Local dependency fixes

The build uses the pinned upstream module versions and applies source patches
in a temporary Go workspace. The patches contain only differences.
The module copies in the workspace include the original licenses and notices.

| Module | Upstream commit | License |
|---|---|---|
| Mihomo v1.19.34 | `0455d0d28c4526937380505153e65a843d8612e8` | GPL-3.0 |
| sing-tun v0.4.29 | `e454d9c11e5a41ee348dd22fda93e9bb441ea2d8` | GPL-3.0 |
| maxminddb-golang v1.12.0 | `1f4a2629d2e568b65bffa3c860be34edd41be494` | ISC |

The preparer requires Git and the project's Go toolchain. It checks the
selected versions and checksums, verifies the extracted cached contents,
and applies the patches to private copies. It prints the path to the generated
`go.work`. The sibling `patch-manifest.txt` records module checksums and
the SHA-256 of each applied patch. Preparation fails if source verification
or patch application fails.

`setup.dart` and the standalone core workflow both create and clean up their
own workspace. The Makefile and application workflow use `setup.dart`.
Android Gradle packages prebuilt libraries from `libclash/android` in both
debug and release. Before invoking Gradle or `flutter build apk` directly,
regenerate those libraries with `dart setup.dart android --out core`.
Use `go version -m` on the built core to check its Mihomo and sing-tun workspace
replacements. Run parallel ABI builds in distinct output directories.

For direct Go testing on Linux or macOS, run from `core`:

```sh
GOWORK=off go mod verify
workspace=$(GOWORK=off go run ./deppatches) || exit 1
trap 'rm -rf -- "$(dirname "$workspace")"' EXIT
GOWORK="$workspace" go test ./...
GOWORK="$workspace" go test -race -tags=with_gvisor ./...
GOWORK="$workspace" go test -race -count=25 -run '^TestDNSDuringConfigReload$' .
```

The Linux test for the second TCP bind covers `system` and, with `with_gvisor`,
`mixed`. The tests use loopback sockets and a synthetic DNS configuration.
Direct `go build` and `go test` in `core` need the prepared workspace. The
Held picks integrations require the patched API and fail to compile without it.

The Held picks patch gives URLTest and Fallback a temporary, per-instance
choice independent of their manual pin. See `core/held_picks.go` for the profile
and proxy identity checks. The provider picks patch extends that choice to
members after provider overrides. A full apply restores eligible selections
after provider initialization and before external traffic resumes. An
independent refresh matches the previous member against the current list when
the group next selects a route. Unchanged responses retain Mihomo's original
objects and history. Changed lists get their own native health-check batch
with the existing interval, timeout and lazy policy.

## Unified delay

Mihomo measures latency with a HEAD request and, when unified delay is enabled,
tries a second HEAD on the same connection to exclude setup time. The unified
delay patch skips the second request when the first response closes the
connection. It also prevents the HTTP transport from reusing a closed socket
on a retry. If the second request fails, the first response keeps its original
duration and status. The optional failure is reported only at debug level.
The initial request can still fail and the configured status criteria still
apply. TestUnifiedDelayProbe exercises these cases on a loopback server.

The application reads anonymous, process-wide probe totals from the normal
proxy snapshot, including unchanged responses. No extra probe or timer is
started. `ok` and `failed` describe final results including the status check.
`warmOK` counts second HTTP responses regardless of status. `warmFailed`
counts failed second requests, and `warmSkipped` counts closed connections
or expired contexts after the first response. These counters reset on process
restart. They contain no URLs, names or error strings.

## GEO updates

The GEO patch shares one installer between manual, controller, scheduled and
first-use downloads. It streams through Mihomo's HTTP transport, validates a
staging file next to the destination, and commits only while the source and
confirmed GEO requirements still match. A failed first-use repair preserves
the existing file. Each file commits independently.

DAT validation walks protobuf categories and validates CIDRs or domain
records. It checks categories in the confirmed profile's routing rules,
sub-rules and DNS matchers. Independently loaded classical rule-providers
and the availability of data for a particular attribute or country in an
MMDB are outside that category check. MMDB validation uses MaxMind's tree
and record verifier and checks the expected database role. Limits are
256 MiB per file, 32 MiB per DAT category and 524,288 records per category.

For `Meta-geoip0` only, the verifier accepts an empty description and
search-tree references to inline strings in arrays. It checks the entire
data section against the string or flat string-array format used by
Mihomo. Every top-level record must be reachable from the tree, and each
array pointer must resolve to the start of a string. The standard verifier
continues to handle all other database types.

Unix replacement uses an atomic same-directory rename, file synchronization
and best-effort directory synchronization. Windows uses a write-through
replacement and reports a busy destination if Windows refuses to replace an
active mmap. On Unix the candidate is opened before rename and the same mapping
is published afterwards. An open failure preserves the previous file for a
cold start. MMDB reader locks drain in-flight lookups before closing the old
mapping. DAT matcher caches are invalidated after replacement. Existing
GEOIP and GEOSITE rules, including DNS rules that look up these matchers on
each call, use the new data on the next match. An already obtained matcher
remains a snapshot. GEO updates leave proxy groups and VPN state alone.

When updating either module, review the corresponding upstream files and
remove the patch if upstream includes the fix. Otherwise rebase the patch,
update the pinned version and checksum in `prepare.go`, and repeat the race
and bind tests.

## Known issue to verify before a stable release

- **TCP Fast Open read/close race in Mihomo v1.19.34.** A provider health
  check with `override.tfo: true` reported a data race between
  `(*tfoConn).Close` and `(*tfoConn).Read` in
  `component/dialer/tfo.go` when cancellation closed an active connection.
  The diagnostic log and loopback reproducer are recorded under
  `$XDG_STATE_HOME/gektusclashx/stage3.1.1/tfo-race` on the development
  machine (`XDG_STATE_HOME` defaults to `~/.local/state`). Before a stable
  release, rerun the reproducer under `-race` with TFO enabled and verify
  connection cancellation. Keep this verification separate from GEO changes.

## Binary MRS rule-providers

The MRS patch bounds the native Mihomo parser for HTTP refreshes, local files,
cached and bundled providers, and direct calls to the binary converter. The
compressed input limit is 64 MiB. A smaller configured HTTP size limit takes
precedence. The decoded stream is limited to 96 MiB, the Zstandard window to
32 MiB, and the reserved block to 1 MiB. Domain data is limited to 32 MiB of
edge labels, with proportional bounds for the bitmaps and a depth limit of
1,024. IP sets support up to 2,097,152 ordered, disjoint ranges. The header
count is capped at 16,777,216. Merged ranges and deduplicated domain patterns
can legitimately number fewer than the header's original input count.

The parser allocates as bytes arrive, verifies the domain trie topology and
IP range ordering, then reads to the end of the Zstandard stream. These
bounds apply per parse. The compressed input, decoded structure, decoder
window, and previous live rule set can overlap in memory.

An MRS refresh validates a private strategy first. Cache writes use a
same-directory temporary file, file synchronization and rename. The provider
publishes the new immutable strategy only after the write succeeds.
A replaced or stopped provider cannot publish from an outstanding fetch.
Local files written by external tools remain the responsibility of those
tools. An interrupted process may leave an unreferenced temporary cache file.

QuickStart and initial profile setup report unavailable MRS providers before
starting external listeners if there is no usable cache or explicit fallback.
A full runtime reconfiguration still uses Mihomo's nontransactional apply
path. The first fetch of a newly introduced HTTP rule-provider on that path
can fail after the candidate tunnel policy has been installed. Independent
refreshes of an already initialized provider preserve its last good rules.

## Subscription preparation

On a running core, the host prepares referenced routing and supported DNS
rule-providers and providers referenced by proxy groups. Each prepared
resource belongs to the private candidate. The normal provider parser checks
cache, bundle and download data. Unnamed requests and explicit DIRECT use
the live tunnel. Named requests use the candidate's private proxies and
groups, including prepared proxy-provider members, before publishing any
rules. HTTP and authentication settings are retained without triggering
metadata callbacks. Missing names, implicit COMPATIBLE fallback and
dialer-proxy hops requiring live name resolution cannot bootstrap a download.
A usable cache or explicit provider fallback can satisfy that dependency.
Conflicting HTTP sources sharing a cache path are rejected.
Prepared contents are passed to provider initialization once. The existing
provider update loop takes over afterwards.

Cold startup uses the candidate's inner routing for bootstrap and checks the
required providers before enabling external listeners. Explicit fallback
entries remain supported. Unreferenced providers and some indirect
dependencies still follow native initialization rules. Mihomo's remaining
listener, DNS, GEO and component updates are not one transaction. A prepared
resource can be used in memory even when its cache write later fails.

The UI stages each subscription beside the profile YAML with a small
operation record. It confirms uncertain results with the core, and keeps the
candidate while Binder cannot resolve the operation. File replacement,
profile preferences and the autonomous snapshot are individually saved.
Android confirms the autonomous snapshot before Flutter replaces the YAML.
The journal then records publication of the profile and provider settings
before cleanup. A private Android snapshot receipt can resume Flutter's
work after the core process has changed. Live setup replay protection covers
the most recent 64 operation IDs in one Go process. These files do not form
a cross-process atomic transaction.

## Proxy selection

Flutter uses the existing changeProxy action with a structured request and a
bounded in-memory receipt. A receipt carries the configured snapshot key,
live profile revision and group selection revision. Legacy string-form actions
are still accepted. The Mihomo patch makes Selector reads atomic and informs
the host of controller API mutations under the existing selection lock.
Fallback probes outside that lock and commits only against the same group
and current selection. Resolver references are published together so a
concurrent profile apply cannot race with the probe or DNS reset.

The core snapshots tracked TCP/UDP sessions before modifying the route.
With closeconnections enabled it closes that snapshot once outside runLock.
With closeconnections disabled it schedules Mihomo's resolver transport reset.
A change to the manual/automatic mode alone leaves these connections alone.
The receipt window does not persist across a process restart. Android updates
only selected-map and only when both the profile ID and snapshot key match.
External controller changes update the live selection. Without a later
confirmed Flutter snapshot write those changes are not stored by this bridge.

Subscription redirects, newdomain, fallback and the GitHub proxy adjust the
main download URL. HTTP provider paths still depend on the profile and
configured provider URL. Changing the main URL can leave provider paths
unchanged. Changing an external provider URL normally selects a new path.
The stage 3.2.1 guard remains in place for explicit path conflicts and
incompatible sources that share a path.

## Routing and missing members

The routing patch lets the host supply a fallback for GLOBAL before publication
without replacing a manual preference. A removed Fallback pin resumes normal
health-based selection. Atomic mode reads and writes allow live routing changes
while tunnel workers handle connections.
