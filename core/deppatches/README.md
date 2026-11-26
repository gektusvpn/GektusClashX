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
