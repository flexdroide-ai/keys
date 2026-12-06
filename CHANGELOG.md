# Changelog

## 0.3.1 (2026-12-06)

- New README: guided tour, fzf explained from scratch, step-by-step upgrade guide (including 0.1 to 0.3), security and release notes
- The promo and tutorial videos are no longer stored in the repo; only the demo GIF used by the README stays
- macOS example module: new `⌥⌘V` line (Finder: move the copied file, the macOS cut and paste)
- Tests: the PowerShell suite reads the expected module sizes from the example files, so adding an example line no longer breaks CI
- Contributing: `CONTRIBUTING.md`, a `community/` folder for modules written by users, issue forms (Propose a module, Request a module, Bug report) and a pull request template
- `scripts/check-modules.sh`: checks every module (three fields, app field matching the file name) and, for community modules, the `# source:` and `# author:` lines; CI runs it on every push
- CI: a newer push cancels the runs it makes obsolete
- Docs: every shell example in the README can be pasted as is into zsh on macOS (no inline `#` comments, explanations moved into the text)
- Docs: the install guide no longer assumes git is present; the Windows steps now cover installing git, a new window after winget, the execution policy, a missing profile file, and a repo kept on another drive

## 0.3.0 (2026-11-29)

- New `keys -x` / `--export [text]`: prints a Markdown cheatsheet, one table per module, ready to print or paste into a doc
- fzf is easier to read: the app column is colored and a header lists the loaded modules; `NO_COLOR=1` or `KEYS_COLOR=0` turns colors off
- Security: control characters (ANSI escape sequences, carriage returns) in module files are removed before printing, so a shared module can't take over the terminal
- `keys -e` opens the editor without `eval` / `Invoke-Expression`: the editor value is split on spaces (`subl -w`, `code --wait` still work) but never run as code
- Releases: pushing a tag like `v0.3.0` publishes a GitHub Release with these notes; CI fails if the version differs between `keys.sh`, `keys.ps1` and this file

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
