# Local dependency fixes

The build uses the pinned upstream module versions and applies two source
patches in a temporary Go workspace. The patches contain only differences.
The module copies in the workspace include the original licenses and notices.

| Module | Upstream commit | License |
|---|---|---|
| Mihomo v1.19.34 | `0455d0d28c4526937380505153e65a843d8612e8` | GPL-3.0 |
| sing-tun v0.4.29 | `e454d9c11e5a41ee348dd22fda93e9bb441ea2d8` | GPL-3.0 |

The preparer requires Git and the project's Go toolchain. It checks the
selected versions and Go module checksums, copies the modules from the Go
module cache, and applies the patches to the copies. It prints the path to
the generated `go.work`. The build via `setup.dart` and the standalone core
workflow both select that workspace.

For direct Go testing on Linux or macOS, run from `core`:

```sh
GOWORK=off go mod verify
workspace=$(GOWORK=off go run ./deppatches) || exit 1
GOWORK="$workspace" go test ./...
GOWORK="$workspace" go test -race -tags=with_gvisor ./...
GOWORK="$workspace" go test -race -count=25 -run '^TestDNSDuringConfigReload$' .
```

The Linux test for the second TCP bind covers `system` and, with `with_gvisor`,
`mixed`. The tests use loopback sockets and a synthetic DNS configuration.
The generated workspace and copies can be removed after use.

When updating either module, review the corresponding upstream files and
remove the patch if upstream includes the fix. Otherwise rebase the patch,
update the pinned version and checksum in `prepare.go`, and repeat the race
and bind tests.
