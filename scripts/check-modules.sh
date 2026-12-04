#!/usr/bin/env bash
# Checks the module files in examples/ and community/:
#   - every line is "app | keys | action", three non-empty fields
#   - the app field matches the file name (k68.txt holds k68 lines)
#   - community modules also have "# source: https://..." and "# author: @user" lines
#     and don't reuse the name of an example module
# Usage: bash scripts/check-modules.sh [repo-root]
set -u
root="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
status=0

fail() {
  printf '%s\n' "$*" >&2
  status=1
}

check_lines() {
  awk -F'|' -v f="$1" -v name="$2" '
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
    {
      n = NF
      for (i = 1; i <= NF; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if (n != 3 || $1 == "" || $2 == "" || $3 == "") {
        printf "%s:%d: expected three fields: app | keys | action\n", f, NR; bad = 1
      } else if ($1 != name) {
        printf "%s:%d: app field is \"%s\", expected \"%s\" (the file name)\n", f, NR, $1, name; bad = 1
      }
    }
    END { exit bad }' "$1" >&2 || status=1
}

for dir in examples community; do
  for f in "$root/$dir"/*.txt; do
    [ -e "$f" ] || continue
    rel="$dir/${f##*/}"
    name="${f##*/}"
    name="${name%.txt}"
    check_lines "$f" "$name"
    if [ "$dir" = community ]; then
      grep -qE '^# source: https?://[^[:space:]]+' "$f" || fail "$rel: missing a '# source: https://...' line (official documentation)"
      grep -qE '^# author: @[A-Za-z0-9-]+' "$f" || fail "$rel: missing a '# author: @github-user' line"
      [ -e "$root/examples/${f##*/}" ] && fail "$rel: the name is already used by examples/${f##*/}"
    fi
  done
done

if [ "$status" -eq 0 ]; then
  echo "modules OK"
fi
exit "$status"
