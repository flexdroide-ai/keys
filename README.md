# keys

A simple, plain-text keyboard shortcut cheatsheet for your terminal.

All your shortcuts live in **plain text files**, one per line, split into modules (one file per OS, app or keyboard). Type `keys`, start typing, and [fzf](https://github.com/junegunn/fzf) finds what you need. No app, no database, no lock-in: the file is yours, readable and diffable forever.

```
$ keys screenshot
macos      | ⇧⌘4              | screenshot: selected area to file
macos      | ⌃⇧⌘4             | screenshot: selected area to clipboard
windows    | Win+Shift+S      | screenshot: selected area to clipboard
```

Works on **macOS and Linux** (zsh, bash) and on **Windows** (PowerShell 5.1 and 7+).

This project started from a real need. After years on Windows and Linux, I moved to macOS and found myself constantly stuck on the simplest things: switching keyboard language, taking a screenshot of an area, opening my clipboard history. My fingers kept reaching for the old combinations, and the new ones just wouldn’t stick.

I didn’t want another page in a note app to dig through. So I built a simple yet useful solution: one text file with the shortcuts I actually use most, and a single command to find them in seconds. It grew with me during the migration, and it works the same way on macOS, Linux and Windows, so it’s just as handy for anyone switching in either direction.

## Why

- **Easy to maintain.** Adding a shortcut is one command or one line in an editor.
- **Modular.** One file per OS, app or keyboard: add a module for your new keyboard, drop the one for an app you no longer use.
- **Covers everything.** OS shortcuts, app shortcuts, your tmux prefix, your custom remaps. Tools that read app menus can't see those.
- **Portable.** Plain UTF-8 text: keep it in git, sync it with your dotfiles, use the same files on every machine.

## Modules and file format

Every `*.txt` file in the keys folder is a **module**, and `keys` searches all of them at once:

```
~/.config/keys/
├── macos.txt      macOS system shortcuts
├── windows.txt    Windows system shortcuts
├── k68.txt        Fn layer of a ZIYOULANG K68 keyboard
├── tmux.txt       tmux essentials and power moves
└── ...            your own modules
```

Inside a module, one shortcut per line:

```
# comments start with #
app        | keys             | action
macos      | ⌃Space           | switch keyboard input source (previous)
k68        | Fn+Esc           | ` (backtick)
```

- Three fields separated by `|`. Blank lines and `#` comments are ignored.
- Name the module after the `app` field (`k68.txt` holds `k68` lines): `keys -a` relies on it, and `keys k68` finds the whole module.
- Keep names lowercase and consistent (`macos`, `windows`, `tmux`, `vscode`…).
- Alignment is cosmetic: search works either way.
- Other files in the folder (no `.txt` extension, or hidden) are ignored.

Default folder: `~/.config/keys`. Override it with `KEYS_DIR` (handy if you keep your modules in a dotfiles repo).

**Single-file mode.** Set `KEYS_FILE` to one file and `keys` uses only that file, exactly as in version 0.1.

## Install

### macOS / Linux (zsh or bash)

```sh
# 1. fzf (optional but recommended; without it keys prints a plain filtered list)
brew install fzf            # or your distro's package manager

# 2. get keys
git clone https://github.com/flexdroide-ai/keys.git ~/.local/share/keys

# 3. load it in your shell (~/.zshrc or ~/.bashrc)
echo 'source ~/.local/share/keys/keys.sh' >> ~/.zshrc

# 4. start from the example modules (copy only the ones you need)
mkdir -p ~/.config/keys
cp ~/.local/share/keys/examples/*.txt ~/.config/keys/

source ~/.zshrc
```

**Already have the repo on disk** (for example, you cloned or created it yourself)? Skip step 2 and run step 3 from inside that folder, so the path is filled in for you:

```sh
echo "source $(pwd)/keys.sh" >> ~/.zshrc
```

If you later move or rename that folder, update the `source` line in `~/.zshrc`.

### Windows (PowerShell, untested so far)

```powershell
# 1. fzf (optional but recommended)
winget install junegunn.fzf

# 2. get keys
git clone https://github.com/flexdroide-ai/keys.git $HOME\keys

# 3. load it in your profile
Add-Content $PROFILE '. "$HOME\keys\keys.ps1"'

# 4. start from the example modules (copy only the ones you need)
New-Item -ItemType Directory -Force $HOME\.config\keys | Out-Null
Copy-Item $HOME\keys\examples\*.txt $HOME\.config\keys\

. $PROFILE
```

If your execution policy blocks the script, run `Unblock-File $HOME\keys\keys.ps1`, or allow local scripts with `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

## Usage

| Command | What it does |
|---|---|
| `keys` | fuzzy search all modules |
| `keys tmux` | fuzzy search, pre-filtered with "tmux" |
| `keys -l [text]` | print matching lines, no fzf (good for scripts and quick looks) |
| `keys -c [text]` | pick a line and copy it to the clipboard |
| `keys -x [text]` | print a Markdown cheatsheet of all modules, or only of the matching lines |
| `keys -a APP KEYS ACTION` | append an aligned line to the module `APP.txt` (created if missing) |
| `keys -e [module]` | open a module in `$VISUAL` / `$EDITOR` (Windows: `notepad`); no module opens the folder |
| `keys -m` | list modules and how many shortcuts each one has |
| `keys -p` | print the keys folder (or `KEYS_FILE` in single-file mode) |
| `keys -v` | version |
| `keys -h` | help |

Search matches the whole line, so `keys -l windows` also finds a macOS action that mentions "windows". Add a word to narrow it down.

Environment variables:

| Variable | Default | Purpose |
|---|---|---|
| `KEYS_DIR` | `~/.config/keys` | the folder with your modules |
| `KEYS_FILE` | unset | single-file mode: use only this file (0.1 behaviour) |
| `VISUAL`, `EDITOR` | `vi` (Windows: `notepad`) | editor for `keys -e` |
| `NO_COLOR` | unset | any non-empty value turns colors off |
| `KEYS_COLOR` | `1` | `0` turns colors off |

### Colors and the module header

Inside fzf, keys colors the `app` column (cyan), dims the `|` separators and shows a header with the loaded modules:

```text
  modules: k68 23 · macos 18 · windows 15
```

Colors are for display only: the line you pick, and what `keys -c` copies, is always plain text. They are on by default; set `NO_COLOR=1` (the [no-color.org](https://no-color.org) convention) or `KEYS_COLOR=0` to turn them off. The header stays either way. `keys -l` and `keys -x` never print colors.

## Managing your shortcuts

The repo holds only the program and the examples. **Your shortcuts live in `~/.config/keys/`**, one `.txt` file per module, and that is the only place you edit. Updating keys (`git pull`) never touches them.

Three ways to change them:

```sh
keys -a osx "⌃Space" "switch keyboard language"   # append one aligned line to osx.txt (created if missing)
keys -e osx                                        # open one module in your editor
keys -e                                            # open the whole folder
```

- With `-a`, pass the three fields as separate arguments. Don't type the `|` yourself: unquoted, the shell treats it as a pipe.
- A new device or app is just a new module: `keys -e tmux` creates `tmux.txt`, and `keys` reads it straight away. Nothing else to configure.
- To remove a module, delete its file. Lines you want to keep but hide can be commented out with `#`.
- `keys -m` shows which modules are loaded and how many shortcuts each one has.

The editor is `$VISUAL`, then `$EDITOR`, then `vi` (Windows: `notepad`). To use Sublime Text or VS Code, set it in your shell config:

```sh
echo 'export EDITOR="subl -w"' >> ~/.zshrc     # or "code --wait"
```

The value is split on spaces, so flags like `-w` and `--wait` work. It is never run as shell code (no `eval`), which also means quotes inside it are not interpreted: an editor path with spaces in it won't work. Use the command name on your `PATH` (`subl`, `code`) or a symlink instead.

## Printable cheatsheet (export)

`keys -x` prints your shortcuts as Markdown: one section per module, one table per section. Handy to print and keep next to the keyboard during the first days on a new system, or to paste into a doc, a wiki or a note app.

```sh
keys -x > cheatsheet.md          # every module
keys -x macos > macos.md         # only the lines that contain "macos"
```

What it looks like:

```markdown
# Keyboard shortcuts

## macos

| Keys | Action |
| --- | --- |
| ⌘Space | Spotlight search |
| ⌃Space | switch keyboard input source (previous) |
```

How it behaves, exactly:

- The filter works like `keys -l`: plain text, case-insensitive, matched against the whole line. `keys -x macos` therefore gives you the macos module, plus any other line that mentions "macos".
- Modules come in file-name order; a module with no matching line is left out.
- Backticks are escaped (`` \` ``) so they don't open a code span by mistake.
- A line without `|` separators ends up in the Action column, with Keys left empty.
- Nothing matches: keys prints `keys: nothing to export for "…"` on stderr and exits with an error. Nothing goes to stdout, but a `>` redirect still leaves an empty file behind.

On Windows PowerShell 5.1, `>` writes UTF-16 files. Use `keys -x | Set-Content -Encoding UTF8 cheatsheet.md` there (PowerShell 7 writes UTF-8 with `>` already).

## Security notes

- Modules are plain text and are never executed: keys only reads and prints them.
- Before a line is printed, shown in fzf or exported, keys removes control characters: ANSI escape sequences, carriage returns and the other non-printing bytes (tabs are kept). A module you got from someone else can't recolor, clear or rewrite your terminal.
- `keys -e` never evaluates `$EDITOR` (see [Managing your shortcuts](#managing-your-shortcuts)).
- Never put passwords or tokens in a module: the files are plain text.

## Upgrading

### From 0.2 to 0.3

Nothing to change: modules, options and environment variables all work as before. The only behaviour change is in `keys -e`: if your `EDITOR` relied on shell quoting (for example a quoted path with spaces), switch to the command name or a symlink, as explained in [Managing your shortcuts](#managing-your-shortcuts).

### From 0.1

Version 0.1 read a single file, `~/.config/keys/shortcuts.txt`. That file sits in the keys folder, so 0.2 keeps reading it as a module called `shortcuts`: nothing breaks. To go modular, split it into files named after the `app` field, or leave it as it is and add new modules next to it.

If you set `KEYS_FILE` in your shell config, you are in single-file mode: remove it (or replace it with `KEYS_DIR`) to use modules.

If you used a hand-written function instead (for example `keys() { fzf --query="$*" < ~/somefile.txt }`), remove it from your shell config, `source` keys.sh as shown in Install, and copy your file into `~/.config/keys/` as a module.

## Tests

```sh
bash tests/test.sh                        # bash
KEYS_TEST_SHELL=zsh bash tests/test.sh    # zsh
pwsh -NoProfile -File tests/test.ps1      # PowerShell
```

CI runs them on Ubuntu, macOS and Windows (PowerShell 7 and Windows PowerShell 5.1), plus `shellcheck` and the version check.

## Releasing

For maintainers. A release is a git tag; GitHub Actions does the rest.

1. Set the new version in `keys.sh` (`KEYS_VERSION="X.Y.Z"`) and `keys.ps1` (`$script:KeysVersion = 'X.Y.Z'`).
2. Add a `## X.Y.Z (YYYY-MM-DD)` entry at the top of `CHANGELOG.md`. Keep that heading format: the scripts look for it.
3. Check locally: `bash scripts/check-version.sh` (CI also runs it on every push and fails if the three versions differ).
4. Commit, push, then tag:

   ```sh
   git tag vX.Y.Z
   git push origin vX.Y.Z
   ```

The `Release` workflow then checks that the tag matches the version, runs the bash and zsh tests, and publishes a GitHub Release called `keys X.Y.Z` whose notes are that version's CHANGELOG section (`bash scripts/release-notes.sh X.Y.Z` prints them locally).

## License

[MIT](LICENSE)
