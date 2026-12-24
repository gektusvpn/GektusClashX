#!/usr/bin/env bash
set -euo pipefail

case "$1" in
  prepare)
    mkdir -p feeds
    git ls-remote --heads origin refs/heads/sparkle | cut -f1 > feeds/parent
    if [[ -s feeds/parent ]]; then
      git fetch --no-tags origin refs/heads/sparkle
      [[ "$(git rev-parse FETCH_HEAD)" == "$(cat feeds/parent)" ]]
      for arch in arm64 amd64; do
        mkdir -p "feeds/$arch"
        git show "FETCH_HEAD:$arch/appcast.xml" > "feeds/$arch/appcast.xml"
      done
    fi
    ;;
  test-tools)
    # macOS interoperability test only. Linux release signing uses Go.
    archive="$RUNNER_TEMP/Sparkle.tar.xz"
    curl -fsSL --retry 3 https://github.com/sparkle-project/Sparkle/releases/download/2.11.0/Sparkle-2.11.0.tar.xz -o "$archive"
    echo "34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e  $archive" | shasum -a 256 -c -
    mkdir -p "$RUNNER_TEMP/sparkle"
    tar -xf "$archive" -C "$RUNNER_TEMP/sparkle"
    ;;
  publish)
    # Never advertise a different DMG on a retry of an already published tag.
    for arch in arm64 amd64; do
      asset="GektusClashX-macos-$arch.dmg"
      digest=$(gh release download "$GITHUB_REF_NAME" -p "$asset" -O - | sha256sum)
      [[ "${digest%% *}" == "$(sha256sum "dist/$asset" | cut -d' ' -f1)" ]]
    done
    # An isolated index keeps project files and build products out of the feed
    # branch. A concurrent release causes a non-fast-forward failure.
    parent=$(cat feeds/parent)
    args=()
    if [[ -n "$parent" ]]; then
      git fetch --no-tags origin refs/heads/sparkle
      [[ "$(git rev-parse FETCH_HEAD)" == "$parent" ]]
      args=(-p "$parent")
    fi
    export GIT_INDEX_FILE="$RUNNER_TEMP/sparkle.index"
    git read-tree --empty
    for arch in arm64 amd64; do
      blob=$(git hash-object -w "feeds/$arch/appcast.xml")
      git update-index --add --cacheinfo "100644,$blob,$arch/appcast.xml"
    done
    commit=$(git -c user.name=github-actions\[bot\] -c user.email=41898282+github-actions\[bot\]@users.noreply.github.com \
      commit-tree "$(git write-tree)" "${args[@]}" -m "Sparkle $GITHUB_REF_NAME")
    git push origin "$commit:refs/heads/sparkle"
    ;;
  *) exit 2 ;;
esac
