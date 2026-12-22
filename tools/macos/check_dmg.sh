#!/bin/bash
# Validate the mounted image. Running the core requires a matching host.
set -euo pipefail
arch=$1
case "$arch" in
  arm64) cpu=arm64 ;;
  amd64) cpu=x86_64 ;;
  *) exit 2 ;;
esac
host=$(uname -m)
if [[ "$host" != "$cpu" ]]; then
  [[ "${2:-}" == --cross-check && "$cpu" == arm64 && "$host" == x86_64 ]] || exit 2
fi
dmg="dist/GektusClashX-macos-$arch.dmg"
mountpoint=$(mktemp -d)
hdiutil attach -readonly -nobrowse -mountpoint "$mountpoint" "$dmg"
trap 'hdiutil detach "$mountpoint"' EXIT

app="$mountpoint/GektusClashX.app"
contents="$app/Contents"
[[ "$(readlink "$mountpoint/Applications")" == /Applications ]]
codesign --verify --deep --strict --verbose=2 "$app"
otool -L "$contents/MacOS/GektusClashX" | grep -F 'Sparkle.framework/'
sparkle="$contents/Frameworks/Sparkle.framework/Versions/Current"
for binary in "$contents/MacOS/GektusClashX" "$contents/MacOS/GektusClashCore" \
              "$contents/Frameworks/App.framework/App" \
              "$contents/Frameworks/FlutterMacOS.framework/FlutterMacOS" \
              "$sparkle/Sparkle" "$sparkle/Autoupdate" \
              "$sparkle/Updater.app/Contents/MacOS/Updater" \
              "$contents/Library/LoginItems/LaunchAtLoginHelper.app/Contents/MacOS/LaunchAtLoginHelper"; do
  test -x "$binary"
  lipo "$binary" -verify_arch "$cpu"
done
# Also check every bundled Flutter plugin for the requested architecture.
for framework in "$contents"/Frameworks/*.framework; do
  binary="$framework/$(basename "$framework" .framework)"
  lipo "$binary" -verify_arch "$cpu"
done
version=$(awk '$1 == "github.com/metacubex/mihomo" { print $2; exit }' core/go.mod)
test -n "$version"
core="$contents/MacOS/GektusClashCore"
if [[ "$host" == "$cpu" ]]; then
  python3 tools/macos/check_core.py "$core" "$version"
else
  metadata=$(go version -m "$core")
  grep -F 'GOOS=darwin' <<< "$metadata"
  grep -F 'GOARCH=arm64' <<< "$metadata"
  grep -F "github.com/metacubex/mihomo/constant.Version=$version" <<< "$metadata"
  echo "::notice::ARM64 DMG verified on Intel. Core runtime check requires Apple Silicon."
fi
