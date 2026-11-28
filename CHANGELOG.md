# Changelog

## 0.2.0 (2026-11-28)

- Modules: every `*.txt` file in `~/.config/keys` (or `KEYS_DIR`) is a module, and all of them are searched together
- `keys -a APP ...` appends to the module `APP.txt`, creating it if needed
- `keys -e [module]` opens one module, or the whole folder with no argument
- New `keys -m` lists modules with their shortcut count
- `KEYS_FILE` still works as single-file mode, exactly as in 0.1
- Docs: "Managing your shortcuts" section, local-clone install, upgrade from a hand-written function
- Examples split into `macos.txt`, `windows.txt` and a new `k68.txt` (ZIYOULANG K68 Fn layer)
- New example module `tmux.txt`: essential and power-user tmux shortcuts (checked against tmux 3.4 defaults)
- CI: `actions/checkout` v5 (Node 24)

## 0.1.0 (2026-10-09)

- First release: `keys` for zsh/bash (`keys.sh`) and PowerShell (`keys.ps1`)
- Fuzzy search with fzf, plain-list fallback without it
- `-l` list, `-c` copy, `-a` add, `-e` edit, `-p` path
- Example file with the most useful macOS and Windows system shortcuts
