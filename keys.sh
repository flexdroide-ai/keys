# shellcheck shell=bash
#
# keys: a tiny plain-text keyboard shortcut cheatsheet for your terminal.
# Works in zsh and bash. Source it from your shell config:
#
#   source /path/to/keys/keys.sh
#
# Shortcuts live in modules: every *.txt file in the keys folder is one module
# (macos.txt, windows.txt, k68.txt, tmux.txt...). One shortcut per line:
#
#   app | keys | action
#
# Folder: $KEYS_DIR, default ${XDG_CONFIG_HOME:-$HOME/.config}/keys
# Single-file mode (as in 0.1): set $KEYS_FILE and only that file is used.
# Colors in fzf: on by default; set NO_COLOR=1 (or KEYS_COLOR=0) to turn them off.

KEYS_VERSION="0.3.0"

keys() {
  local cmd="${1:-}"
  local line target

  case "$cmd" in
    -h|--help)
      _keys_help
      ;;
    -v|--version)
      printf 'keys %s\n' "$KEYS_VERSION"
      ;;
    -p|--path)
      if [ -n "${KEYS_FILE:-}" ]; then printf '%s\n' "$KEYS_FILE"; else _keys_dir; printf '\n'; fi
      ;;
    -m|--modules)
      _keys_modules
      ;;
    -e|--edit)
      shift
      if [ "$#" -gt 1 ]; then
        printf 'usage: keys -e [module]\n' >&2
        return 2
      fi
      if [ "$#" -eq 0 ] && [ -z "${KEYS_FILE:-}" ]; then
        target="$(_keys_dir)"          # no module given: open the whole folder
        mkdir -p "$target" || return 1
      else
        target="$(_keys_target "${1:-}")" || return 2
        mkdir -p "$(dirname "$target")" || return 1
      fi
      _keys_open "$target"
      ;;
    -a|--add)
      shift
      if [ "$#" -ne 3 ]; then
        printf 'usage: keys -a <app> <keys> <action>\n' >&2
        return 2
      fi
      target="$(_keys_target "$1")" || return 2
      mkdir -p "$(dirname "$target")" || return 1
      printf '%s | %s | %s\n' "$(_keys_pad "$1" 10)" "$(_keys_pad "$2" 16)" "$3" >> "$target"
      ;;
    -l|--list)
      shift
      _keys_lines >/dev/null || return 1
      _keys_lines | grep -i -F -- "$*"
      ;;
    -x|--export)
      shift
      _keys_export "$*"
      ;;
    -c|--copy)
      shift
      line="$(_keys_pick "$*")" || return 1
      [ -n "$line" ] || return 1
      printf '%s' "$line" | _keys_clip || return 1
      printf 'copied: %s\n' "$line"
      ;;
    -*)
      printf 'keys: unknown option %s (try keys -h)\n' "$cmd" >&2
      return 2
      ;;
    *)
      _keys_pick "$*"
      ;;
  esac
}

_keys_dir() {
  printf '%s' "${KEYS_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/keys}"
}

# Print the module files to read, one per line, in a stable order.
_keys_files() {
  if [ -n "${KEYS_FILE:-}" ]; then
    if [ -f "$KEYS_FILE" ]; then printf '%s\n' "$KEYS_FILE"; fi
    return 0
  fi
  local dir
  dir="$(_keys_dir)"
  [ -d "$dir" ] || return 0
  find "$dir" -maxdepth 1 -type f -name '*.txt' ! -name '.*' 2>/dev/null | LC_ALL=C sort
}

# File that a module name maps to (for -a and -e).
_keys_target() {
  if [ -n "${KEYS_FILE:-}" ]; then
    printf '%s' "$KEYS_FILE"
    return 0
  fi
  case "$1" in
    ''|.*|*[!A-Za-z0-9._-]*)
      printf 'keys: invalid module name "%s" (use letters, digits, . _ -)\n' "$1" >&2
      return 1
      ;;
  esac
  printf '%s/%s.txt' "$(_keys_dir)" "$1"
}

# Print shortcut lines from all modules, skipping comments and blank lines.
_keys_lines() {
  local files f
  files="$(_keys_files)"
  if [ -z "$files" ]; then
    if [ -n "${KEYS_FILE:-}" ]; then
      printf 'keys: no shortcut file at %s (create it with keys -e or keys -a)\n' "$KEYS_FILE" >&2
    else
      printf 'keys: no modules in %s (add one with keys -a, or copy the examples there)\n' "$(_keys_dir)" >&2
    fi
    return 1
  fi
  printf '%s\n' "$files" | while IFS= read -r f; do
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$f"
  done | _keys_sanitize
  return 0
}

# Drop control characters (ANSI escapes, CR...) so a module can't take over the terminal.
_keys_sanitize() {
  LC_ALL=C tr -d '\000-\010\013-\037\177'
}

# List modules with how many shortcuts each one holds.
_keys_modules() {
  local files f name n
  files="$(_keys_files)"
  if [ -z "$files" ]; then
    _keys_lines >/dev/null
    return 1
  fi
  printf '%s\n' "$files" | while IFS= read -r f; do
    name="${f##*/}"
    name="${name%.txt}"
    n="$(grep -c -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$f")"
    printf '%s %s\n' "$(_keys_pad "$name" 16)" "$n"
  done
}

# Colors are on unless NO_COLOR is set (https://no-color.org) or KEYS_COLOR=0.
_keys_color() {
  [ -z "${NO_COLOR:-}" ] && [ "${KEYS_COLOR:-1}" != "0" ]
}

# App column in cyan, separators dimmed.
_keys_colorize() {
  local esc
  esc="$(printf '\033')"
  sed -e "s/^\([^|]*\)|/${esc}[36m\1${esc}[0m|/" -e "s/|/${esc}[90m|${esc}[0m/g"
}

_keys_strip_ansi() {
  local esc
  esc="$(printf '\033')"
  sed -e "s/${esc}\[[0-9;]*m//g"
}

# One-line summary of the loaded modules, shown as the fzf header.
_keys_header() {
  _keys_modules | awk '{ printf "%s%s %s", (NR > 1 ? " · " : "modules: "), $1, $2 }'
}

# Open a file in $VISUAL / $EDITOR without eval: the editor value is split on spaces
# ("subl -w", "code --wait" work), but never run as shell code.
_keys_open() {
  local ed="${VISUAL:-${EDITOR:-vi}}" noglob=0
  if [ -n "${ZSH_VERSION:-}" ]; then
    setopt localoptions shwordsplit noglob
  else
    case $- in *f*) ;; *) set -f; noglob=1 ;; esac
  fi
  # shellcheck disable=SC2086
  set -- $ed "$1"
  if [ "$noglob" = 1 ]; then set +f; fi
  "$@"
}

# Markdown cheatsheet of all modules (or of the lines matching TEXT), one table per module.
_keys_export() {
  local files f name rows
  _keys_lines >/dev/null || return 1
  if ! _keys_lines | grep -q -i -F -- "$1"; then
    printf 'keys: nothing to export for "%s"\n' "$1" >&2
    return 1
  fi
  files="$(_keys_files)"
  printf '# Keyboard shortcuts\n'
  printf '%s\n' "$files" | while IFS= read -r f; do
    name="${f##*/}"
    name="${name%.txt}"
    # backticks are escaped so they don't open a Markdown code span
    # shellcheck disable=SC2016
    rows="$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$f" | _keys_sanitize | grep -i -F -- "$1" |
      sed 's/`/\\`/g' |
      awk -F'|' '{ for (i = 1; i <= NF; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
                   if (NF < 3) printf "|  | %s |\n", $0; else printf "| %s | %s |\n", $2, $3 }')"
    [ -n "$rows" ] || continue
    printf '\n## %s\n\n| Keys | Action |\n| --- | --- |\n%s\n' "$name" "$rows"
  done
}

# Pad to N characters (not bytes, so symbols like ⌘ align in bash too).
_keys_pad() {
  local s="$1"
  while [ "${#s}" -lt "$2" ]; do s="$s "; done
  printf '%s' "$s"
}

# Interactive pick with fzf; plain filtered list if fzf is missing.
_keys_pick() {
  _keys_lines >/dev/null || return 1
  if command -v fzf >/dev/null 2>&1; then
    if _keys_color; then
      _keys_lines | _keys_colorize | fzf --ansi --no-sort --header="$(_keys_header)" --query="$1" | _keys_strip_ansi
    else
      _keys_lines | fzf --no-sort --header="$(_keys_header)" --query="$1"
    fi
  else
    printf 'keys: fzf not found, showing a plain list\n' >&2
    _keys_lines | grep -i -F -- "$1"
  fi
}

# Copy stdin to the system clipboard.
_keys_clip() {
  if command -v pbcopy >/dev/null 2>&1; then pbcopy
  elif command -v wl-copy >/dev/null 2>&1; then wl-copy
  elif command -v xclip >/dev/null 2>&1; then xclip -selection clipboard
  elif command -v xsel >/dev/null 2>&1; then xsel --clipboard --input
  elif command -v clip.exe >/dev/null 2>&1; then clip.exe
  else
    printf 'keys: no clipboard tool found (pbcopy, wl-copy, xclip, xsel)\n' >&2
    return 1
  fi
}

_keys_help() {
  cat <<'EOF'
keys: plain-text keyboard shortcut cheatsheet

usage:
  keys [text]                    fuzzy search all modules (fzf), optionally pre-filtered
  keys -l, --list [text]         print matching lines (no fzf)
  keys -c, --copy [text]         pick a line and copy it to the clipboard
  keys -x, --export [text]       print a Markdown cheatsheet (all modules, or matching lines)
  keys -a, --add APP KEYS ACTION append a line to the module APP (APP.txt)
  keys -e, --edit [module]       open a module in $VISUAL / $EDITOR (no module: the folder)
  keys -m, --modules             list modules and how many shortcuts each has
  keys -p, --path                print the keys folder (or $KEYS_FILE)
  keys -v, --version             print version
  keys -h, --help                show this help

modules: every *.txt file in $KEYS_DIR (default ~/.config/keys)
line format (one per line, # for comments):
  app | keys | action
single-file mode: set $KEYS_FILE to use only that file
colors: on in fzf; NO_COLOR=1 or KEYS_COLOR=0 turns them off
EOF
}
