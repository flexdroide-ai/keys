#!/usr/bin/env bash
# Prints the CHANGELOG section of one version, used as GitHub Release notes.
#   bash scripts/release-notes.sh 0.3.0
set -eu
cd "$(dirname "$0")/.."
v="${1:?usage: release-notes.sh VERSION}"
awk -v v="$v" '
  /^## / { if (found) exit; if (index($0, "## " v " ") == 1) { found = 1; next } }
  found { print }
  END { if (!found) { print "no CHANGELOG entry for " v > "/dev/stderr"; exit 1 } }
' CHANGELOG.md
