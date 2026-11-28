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

KEYS_VERSION="0.2.0"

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
      # eval so that EDITOR values with flags (e.g. "subl -w", "code --wait") work in zsh too
      eval "${VISUAL:-${EDITOR:-vi}}" '"$target"'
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
  done
  return 0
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
    _keys_lines | fzf --query="$1" --no-sort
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
EOF
}
