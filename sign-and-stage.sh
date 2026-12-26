#!/usr/bin/env bash
# Prepare a public release manifest for an already reviewed, successful workflow.
set -euo pipefail
cd "$(dirname "$0")"
repo=erqiwu0726-jpg/metrolist-custom
run=${1:?Supply the successful candidate run ID}
: "${METROLIST_DEBUG_KEYSTORE_PATH:?Local path to the original keystore required}"
: "${ANDROID_HOME:?Android SDK required}"
[[ "$run" =~ ^[0-9]+$ ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
gh api "repos/$repo/actions/runs/$run" --jq 'select(.conclusion=="success" and .head_branch=="main" and .path==".github/workflows/candidate.yml") | .head_sha' > "$tmp/revision"
test "$(cat "$tmp/revision")" = "$(git rev-parse HEAD)"
gh run download "$run" -R "$repo" --pattern 'candidate-*' -D "$tmp"
mapfile -t apks < <(find "$tmp" -name candidate.apk)
[[ ${#apks[@]} == 1 ]]
tools="$ANDROID_HOME/build-tools/37.0.0"
apk=Metrolist-Custom-arm64.apk
test ! -e "$apk"
version=$("$tools/aapt" dump badging "${apks[0]}" | sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p")
"$tools/apksigner" sign --ks "$METROLIST_DEBUG_KEYSTORE_PATH" --ks-key-alias androiddebugkey --v4-signing-enabled false --out "$apk" "${apks[0]}"
digest=$(sha256sum "$apk" | cut -d' ' -f1)
python3 verify.py "v$version" "$digest" "${apks[0]}"
source_hash=$(sha256sum "${apks[0]}" | cut -d' ' -f1)
zstd --long=27 --patch-from="${apks[0]}" "$apk" -o "$tmp/signed.zst"
base64 -w0 "$tmp/signed.zst" | jq -Rs --arg tag "v$version" --arg sha256 "$digest" --arg candidate "$source_hash" --argjson run "$run" \
  '{tag:$tag,sha256:$sha256,run:$run,candidate_sha256:$candidate,signature_patch:.}' > publish.json
echo 'Review the signed file and publish.json. Only publish.json goes into git.'
