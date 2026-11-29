#!/usr/bin/env bash
# Fails if the version differs between keys.sh, keys.ps1 and the top CHANGELOG entry,
# or (when a tag such as v0.3.0 is given) between those and the tag.
#   bash scripts/check-version.sh [vX.Y.Z]
set -eu
cd "$(dirname "$0")/.."

sh_v="$(sed -n 's/^KEYS_VERSION="\(.*\)"$/\1/p' keys.sh)"
ps_v="$(tr -d '\r' < keys.ps1 | sed -n "s/^\$script:KeysVersion = '\(.*\)'$/\1/p")"
cl_v="$(sed -n 's/^## \([0-9][0-9.]*\) .*/\1/p' CHANGELOG.md | head -n 1)"
tag="${1:-}"
tag="${tag#v}"

printf 'keys.sh=%s  keys.ps1=%s  CHANGELOG=%s%s\n' "$sh_v" "$ps_v" "$cl_v" "${tag:+  tag=$tag}"

if [ -z "$sh_v" ] || [ "$sh_v" != "$ps_v" ] || [ "$sh_v" != "$cl_v" ]; then
  echo "version mismatch between keys.sh, keys.ps1 and CHANGELOG.md" >&2
  exit 1
fi
if [ -n "$tag" ] && [ "$tag" != "$sh_v" ]; then
  echo "tag v$tag does not match version $sh_v" >&2
  exit 1
fi
echo "versions match"
