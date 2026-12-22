#!/bin/bash
set -euo pipefail
app=$1
dist=$2
arch=$3
case "$arch" in
  arm64) cpu=arm64 ;;
  amd64) cpu=x86_64 ;;
  *) echo "Unsupported Mac architecture: $arch" >&2; exit 1 ;;
esac

contents="$app/Contents"
plist="$contents/Info.plist"
for binary in "$contents/MacOS/GektusClashX" "$contents/MacOS/GektusClashCore" \
              "$contents/Frameworks/Sparkle.framework/Sparkle" \
              "$contents/Frameworks/App.framework/App"; do
  lipo "$binary" -verify_arch "$cpu"
done
for executable in GektusClashX GektusClashCore; do
  [[ "$(lipo -archs "$contents/MacOS/$executable")" == "$cpu" ]]
done
[[ "$(plutil -extract SUFeedURL raw "$plist")" == "https://raw.githubusercontent.com/gektusvpn/GektusClashX/sparkle/$arch/appcast.xml" ]]
if [[ -n "${GITHUB_RUN_NUMBER:-}" ]]; then
  [[ "$(plutil -extract CFBundleVersion raw "$plist")" == "$GITHUB_RUN_NUMBER" ]]
  [[ "$(plutil -extract CFBundleIdentifier raw "$plist")" == com.gektus.clashx ]]
  [[ "$(plutil -extract SUPublicEDKey raw "$plist")" == "$(plutil -extract SUPublicEDKey raw macos/Runner/Info.plist)" ]]
  [[ "$(plutil -extract LSMinimumSystemVersion raw "$plist")" == 12.0 ]]
  codesign -dv "$app" 2>&1 | grep -F 'Signature=adhoc'
fi
# Verify bundled code in its wrapper so codesign can resolve sealed resources.
codesign --verify --strict "$contents/MacOS/GektusClashCore"
codesign --verify --deep --strict --verbose=2 "$app"

# Preserve symlinks, executable bits and nested code signatures.
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/GektusClashX.app"
ln -s /Applications "$stage/Applications"
mkdir -p "$dist"
dmg="$dist/GektusClashX-macos-$arch.dmg"
hdiutil create -ov -volname GektusClashX -srcfolder "$stage" -format UDZO "$dmg"
hdiutil verify "$dmg"
