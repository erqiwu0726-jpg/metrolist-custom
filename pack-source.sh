#!/usr/bin/env bash
# Assemble the exact pinned source with its submodules and the Mihomo wrapper's source.
set -euo pipefail
overlay=$(cd "$(dirname "$0")" && pwd)
root=$PWD
test ! -e Metrolist-source.tar.gz
base=$(cat "$overlay/base-commit")
[[ "$base" =~ ^[a-f0-9]{40}$ ]]
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/Metrolist" "$stage/third_party/libmihomo-android"
archive() {
  curl -fsSL --retry 3 "https://codeload.github.com/$1/tar.gz/$2" | tar xz --strip-components=1 -C "$3"
}
archive MetrolistGroup/Metrolist "$base" "$stage/Metrolist"
archive oviron/libmihomo-android e98daa10e5fb72feca2839d99aff70019fd4ec36 "$stage/third_party/libmihomo-android"
cd "$stage/Metrolist"
for pair in 'MetrolistGroup/metroproto metroproto' 'xiph/opus opusDecoder/src/main/jni/libopus'; do
  repo=${pair%% *}
  path=${pair#* }
  pin=$(gh api "repos/MetrolistGroup/Metrolist/contents/$path?ref=$base" --jq .sha)
  [[ "$pin" =~ ^[a-f0-9]{40}$ ]]
  mkdir -p "$path"
  archive "$repo" "$pin" "$path"
done
bash "$overlay/prepare.sh"
cp "$overlay/README.md" "$stage/BUILD.md"
tar czf "$root/Metrolist-source.tar.gz" -C "$stage" Metrolist third_party BUILD.md
