#!/usr/bin/env bash
# Tests for keys.sh. Run under both shells:
#   bash tests/test.sh                       (tests the function in bash)
#   KEYS_TEST_SHELL=zsh bash tests/test.sh   (tests the function in zsh)
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET_SHELL="$(command -v "${KEYS_TEST_SHELL:-bash}")"
TMP="$(mktemp -d)"
# A UTF-8 locale is needed for character-based padding; C.UTF-8 on Linux, en_US.UTF-8 on macOS
if locale -a 2>/dev/null | grep -qix 'c.utf-\{0,1\}8'; then UTF8_LOCALE="C.UTF-8"; else UTF8_LOCALE="en_US.UTF-8"; fi
trap 'rm -rf "$TMP"' EXIT

DIR="$TMP/keys"
pass=0
fail=0

# run "<shell code>": sources keys.sh in the target shell with an isolated folder and no fzf
run() {
  env -i HOME="$TMP" PATH="$TMP/bin:/usr/bin:/bin" LC_ALL="$UTF8_LOCALE" \
    KEYS_DIR="$DIR" \
    "$TARGET_SHELL" -c ". '$ROOT/keys.sh'; $1" 2>&1
}

ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL [%s] %s\n' "$TARGET_SHELL" "$*"; }

check() { # name, expected exit code, expected substring, shell code
  local out code
  out="$(run "$4")"; code=$?
  if [ "$code" -eq "$2" ] && [[ "$out" == *"$3"* ]]; then ok; else
    bad "$1"; printf '  exit=%s (want %s)\n  output: %s\n' "$code" "$2" "$out"; fi
}

# --- basics ------------------------------------------------------------
check "help"              0 "usage:"          "keys -h"
check "version"           0 "keys 0.3"        "keys --version"
check "path is folder"    0 "$DIR"            "keys -p"
check "no modules"        1 "no modules in"   "keys -l"
check "modules: none"     1 "no modules in"   "keys -m"
check "unknown option"    2 "unknown option"  "keys -z"
check "add needs 3 args"  2 "usage: keys -a"  "keys -a macos '⌘Q'"
check "edit max 1 arg"    2 "usage: keys -e"  "keys -e a b"

# --- add creates one module per app ------------------------------------
check "add macos"         0 ""                "keys -a macos '⌘Q' 'quit app'"
check "add windows"       0 ""                "keys -a windows 'Win+L' 'lock screen'"
check "add k68"           0 ""                "keys -a k68 'Fn+Esc' 'backtick'"
for m in macos windows k68; do
  if [ -f "$DIR/$m.txt" ]; then ok; else bad "module file $m.txt not created"; fi
done
check "bad module name"   2 "invalid module"  "keys -a '../evil' 'x' 'y'"
check "hidden module name" 2 "invalid module" "keys -a '.hidden' 'x' 'y'"
if [ ! -e "$TMP/evil.txt" ]; then ok; else bad "path traversal wrote outside the folder"; fi

out="$(run "keys -l macos")"
want="macos      | ⌘Q               | quit app"
if [ "$out" = "$want" ]; then ok; else bad "add format"; printf '  got:  %s\n  want: %s\n' "$out" "$want"; fi

# --- reading across modules --------------------------------------------
check "list merges modules" 0 "lock screen"   "keys -l"
check "list from 3rd module" 0 "backtick"     "keys -l"
check "list filter"       0 "Fn+Esc"          "keys -l k68"
check "list case-insensitive" 0 "Win+L"       "keys -l WINDOWS"
check "list no match"     1 ""                "keys -l nothing-here"

printf '# only a comment\n\n' > "$DIR/empty.txt"
printf 'junk | ignored | not a module\n' > "$DIR/notes.md"
printf 'junk | ignored | hidden file\n' > "$DIR/.secret.txt"
check "non-txt ignored"   1 ""                "keys -l junk"
check "comments skipped"  1 ""                "keys -l comment"
check "modules list"      0 "k68"             "keys -m"
out="$(run "keys -m")"
want="$(printf '%s\n' "empty            0" "k68              1" "macos            1" "windows          1")"
if [ "$out" = "$want" ]; then ok; else bad "modules output"; printf '  got:\n%s\n  want:\n%s\n' "$out" "$want"; fi

# module file without a trailing newline must not glue lines together
printf 'tmux       | prefix d         | detach' > "$DIR/tmux.txt"
out="$(run "keys -l" | grep -c '|')"
if [ "$out" -eq 4 ]; then ok; else bad "line count with missing trailing newline: $out"; fi

# --- fzf ---------------------------------------------------------------
if ! PATH="/usr/bin:/bin" command -v fzf >/dev/null 2>&1; then
  check "fzf fallback"    0 "fzf not found"   "keys quit"
fi
mkdir -p "$TMP/bin"
# fzf stub: prints the options it received, then every input line
# shellcheck disable=SC2016
printf '#!/bin/sh\nfor a; do case "$a" in --query=*) echo "query=${a#--query=}";; --header=*) echo "header=${a#--header=}";; --ansi) echo "ansi=on";; esac; done\ncat\n' > "$TMP/bin/fzf"
chmod +x "$TMP/bin/fzf"
check "fzf gets query"    0 "query=quit app"  "keys quit app"
check "fzf gets all modules" 0 "detach"       "keys"
check "fzf header lists modules" 0 "header=modules: empty 0 · k68 1 · macos 1" "keys"
check "fzf colors on"     0 "ansi=on"         "keys"
out="$(run "keys")"
if [[ "$out" != *$'\033'* ]]; then ok; else bad "color codes leaked into the picked output"; fi
out="$(run "export NO_COLOR=1; keys")"
if [[ "$out" != *"ansi=on"* && "$out" != *$'\033'* ]]; then ok; else bad "NO_COLOR did not turn colors off"; fi
out="$(run "export KEYS_COLOR=0; keys")"
if [[ "$out" != *"ansi=on"* ]]; then ok; else bad "KEYS_COLOR=0 did not turn colors off"; fi
rm -rf "${TMP:?}/bin"

# --- control characters are stripped ----------------------------------
printf 'evil       | x                | \033[31mred\033[0m text\r\n' > "$DIR/evil.txt"
out="$(run "keys -l red")"
if [[ "$out" == *"red"* && "$out" != *$'\033'* && "$out" != *$'\r'* ]]; then ok; else bad "control characters not stripped: $(printf '%s' "$out" | od -c | head -2)"; fi
out="$(run "keys -x red")"
if [[ "$out" != *$'\033'* ]]; then ok; else bad "control characters leaked into export"; fi
rm -f "$DIR/evil.txt"

# --- export ------------------------------------------------------------
check "export title"      0 "# Keyboard shortcuts" "keys -x"
check "export module"     0 "## macos"        "keys -x"
check "export row"        0 "| ⌘Q | quit app |" "keys -x"
out="$(run "keys -x k68")"
if [[ "$out" == *"## k68"* && "$out" != *"## macos"* && "$out" != *"## empty"* ]]; then ok; else bad "export filter"; printf '%s\n' "$out"; fi
printf 'macos      | ⌘`               | cycle windows\n' > "$DIR/bt.txt"
check "export escapes backticks" 0 '| ⌘\` | cycle windows |' "keys -x cycle"
rm -f "$DIR/bt.txt"
check "export nothing"    1 "nothing to export" "keys -x zzz-nothing"

# --- editor ------------------------------------------------------------
check "edit module"       0 "$DIR/k68.txt"    "EDITOR=echo; keys -e k68"
check "edit with flags"   0 "--wait $DIR/k68.txt" "EDITOR='echo --wait'; keys -e k68"
check "edit path with spaces" 0 "$TMP/my keys/spaced.txt" "export KEYS_DIR='$TMP/my keys'; EDITOR=echo; keys -e spaced"
run "EDITOR='echo \$(touch $TMP/pwned)'; keys -e k68" >/dev/null
if [ ! -e "$TMP/pwned" ]; then ok; else bad "EDITOR value was executed as shell code"; fi
check "edit folder"       0 "$DIR"            "EDITOR=echo; keys -e"
check "edit bad name"     2 "invalid module"  "EDITOR=echo; keys -e ../x"

# --- single-file mode (0.1 behaviour) ----------------------------------
SINGLE="$TMP/single/shortcuts.txt"
check "file: path"        0 "$SINGLE"         "export KEYS_FILE='$SINGLE'; keys -p"
check "file: missing"     1 "no shortcut file" "export KEYS_FILE='$SINGLE'; keys -l"
check "file: add"         0 ""                "export KEYS_FILE='$SINGLE'; keys -a vim ':wq' 'save and quit'"
check "file: list"        0 "save and quit"   "export KEYS_FILE='$SINGLE'; keys -l"
check "file: export"      0 "## shortcuts"    "export KEYS_FILE='$SINGLE'; keys -x"
check "file: ignores folder" 1 ""             "export KEYS_FILE='$SINGLE'; keys -l backtick"
if [ ! -f "$DIR/vim.txt" ]; then ok; else bad "single-file add wrote a module"; fi

# --- example modules: every line has exactly three non-empty fields ----
for f in "$ROOT"/examples/*.txt; do
  bad_lines="$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$f" |
    awk -F'|' '{ for (i = 1; i <= NF; i++) gsub(/^ +| +$/, "", $i) }
               NF != 3 || $1 == "" || $2 == "" || $3 == "" { print NR": "$0 }')"
  if [ -z "$bad_lines" ]; then ok; else bad "example format in ${f##*/}:"; printf '%s\n' "$bad_lines"; fi
done

# --- scripts/check-modules.sh ------------------------------------------
M="$TMP/modroot"
mkdir -p "$M/examples" "$M/community"
printf 'macos | ⌘Q | quit app\n' > "$M/examples/macos.txt"
modcheck() { # name, expected exit code, expected substring
  local out code
  out="$(bash "$ROOT/scripts/check-modules.sh" "$M" 2>&1)"; code=$?
  if [ "$code" -eq "$2" ] && [[ "$out" == *"$3"* ]]; then ok; else
    bad "check-modules: $1"; printf '  exit=%s (want %s)\n  output: %s\n' "$code" "$2" "$out"; fi
}
modcheck "clean tree" 0 "modules OK"
printf '# source: https://code.visualstudio.com/docs\n# author: @someone\nvscode | ⌘P | quick open\n' > "$M/community/vscode.txt"
modcheck "good community module" 0 "modules OK"
printf 'vscode | ⌘P\n' >> "$M/community/vscode.txt"
modcheck "two fields" 1 "vscode.txt:4: expected three fields"
printf '# source: https://code.visualstudio.com/docs\n# author: @someone\ncode | ⌘P | quick open\n' > "$M/community/vscode.txt"
modcheck "app field must match file name" 1 'expected "vscode"'
printf '# author: @someone\nvscode | ⌘P | quick open\n' > "$M/community/vscode.txt"
modcheck "source required" 1 "missing a '# source"
printf '# source: https://code.visualstudio.com/docs\nvscode | ⌘P | quick open\n' > "$M/community/vscode.txt"
modcheck "author required" 1 "missing a '# author"
rm -f "$M/community/vscode.txt"
printf '# source: https://support.apple.com\n# author: @someone\nmacos | ⌘W | close\n' > "$M/community/macos.txt"
modcheck "no clash with examples" 1 "already used by examples/macos.txt"
rm -rf "$M"
out="$(bash "$ROOT/scripts/check-modules.sh" 2>&1)"
if [ "$out" = "modules OK" ]; then ok; else bad "repo modules: $out"; fi

printf '%s: %d passed, %d failed\n' "$TARGET_SHELL" "$pass" "$fail"
[ "$fail" -eq 0 ]
