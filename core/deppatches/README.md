# Local dependency fixes

The build uses the pinned upstream module versions and applies source patches
in a temporary Go workspace. The patches contain only differences.
The module copies in the workspace include the original licenses and notices.

| Module | Upstream commit | License |
|---|---|---|
| Mihomo v1.19.34 | `0455d0d28c4526937380505153e65a843d8612e8` | GPL-3.0 |
| sing-tun v0.4.29 | `e454d9c11e5a41ee348dd22fda93e9bb441ea2d8` | GPL-3.0 |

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
