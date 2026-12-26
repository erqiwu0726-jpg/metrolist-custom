#!/usr/bin/env bash
# Run in a clean upstream checkout. Never puts the signing key in the source tree.
set -euo pipefail
overlay=$(cd "$(dirname "$0")" && pwd)
test -f androidApp/build.gradle.kts
if [[ -d .git ]]; then
  git apply --3way --whitespace=error "$overlay/custom.patch"
else
  git apply --whitespace=error "$overlay/custom.patch"
fi
python3 - <<'PY'
from pathlib import Path
import re
p = Path('androidApp/build.gradle.kts')
s, n = re.subn(r'(?m)^        versionCode = [0-9]+\n        versionName = appVersion$', '''        versionCode = providers.gradleProperty("customBuild").orNull?.toInt() ?: 159
        versionName = "$appVersion-custom.$versionCode"''', p.read_text())
if n != 1:
    raise SystemExit("Review the new upstream version configuration")
p.write_text(s)
PY
mkdir -p androidApp/libs
aar=libmihomo-android-v0.3.13.aar
dst=androidApp/libs/$aar
if [[ ! -f "$dst" ]]; then
  curl -fLsS --retry 3 "https://github.com/oviron/libmihomo-android/releases/download/v0.3.13/$aar" -o "$dst"
fi
echo "c6c2787e5dd888a8f9193501506dfa3a4f8a38fbd51adefccf67d84d0c8e0fb5  $dst" | sha256sum --check
