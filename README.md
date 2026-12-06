<div align="center">

```
██╗  ██╗███████╗██╗   ██╗███████╗
██║ ██╔╝██╔════╝╚██╗ ██╔╝██╔════╝
█████╔╝ █████╗   ╚████╔╝ ███████╗
██╔═██╗ ██╔══╝    ╚██╔╝  ╚════██║
██║  ██╗███████╗   ██║   ███████║
╚═╝  ╚═╝╚══════╝   ╚═╝   ╚══════╝
```

**Your keyboard shortcuts, one command away.**
Plain text in, fuzzy search out. No app, no account, no cloud.

[![CI](https://github.com/flexdroide-ai/keys/actions/workflows/ci.yml/badge.svg)](https://github.com/flexdroide-ai/keys/actions/workflows/ci.yml)
![shells](https://img.shields.io/badge/shell-zsh%20%7C%20bash%20%7C%20PowerShell-3fd870)
![platforms](https://img.shields.io/badge/runs%20on-macOS%20%7C%20Linux%20%7C%20Windows-58a6ff)
[![License: MIT](https://img.shields.io/badge/license-MIT-f0be46)](LICENSE)

<img src="assets/keys-demo.gif" alt="keys demo: typing 'keyboard' narrows the list to the Windows and macOS shortcuts side by side" width="860">

</div>

```console
$ keys screenshot area          # fzf opens with 4 of 102 lines, Enter picks one
macos      | ⌃⇧⌘4             | screenshot: selected area to clipboard
```

---

## TL;DR

Install fzf (the fuzzy finder: optional, but you want it), get keys, load it, copy the example modules, then type `keys` and start typing:

```sh
brew install fzf
git clone https://github.com/flexdroide-ai/keys.git ~/.local/share/keys
echo 'source ~/.local/share/keys/keys.sh' >> ~/.zshrc && source ~/.zshrc
mkdir -p ~/.config/keys && cp ~/.local/share/keys/examples/*.txt ~/.config/keys/
keys
```

Windows? Jump to [Install on Windows](#windows-powershell).

---

## The story

This project started from a real need. After many years on Windows and Linux, I came back to macOS and found myself constantly stuck on the simplest things: switching keyboard language, taking a screenshot of an area, opening my clipboard history. My fingers kept reaching for the old combinations, and the new ones just wouldn't stick.

I didn't want another page in a note app to dig through. So I built a simple yet useful solution: one text file with the shortcuts I actually use most, and a single command to find them in seconds. It grew with me during the migration, and it works the same way on macOS, Linux and Windows, so it's just as handy for anyone switching in either direction.

---

## Why keys

- **Covers everything.** OS shortcuts, app shortcuts, your keyboard's Fn layer, your custom remaps: if you can write it down, keys finds it. Tools that read app menus can't see any of that.
- **Easy to maintain.** Adding a shortcut is one command or one line in an editor.
- **Modular.** One file per OS, app or keyboard: add a module for your new keyboard, drop the one for an app you no longer use.
- **Portable.** Plain UTF-8 text: keep it in git, sync it with your dotfiles, use the same files on every machine.

---

## Contents

- [Why keys](#why-keys)
- [Wait, what's fzf?](#wait-whats-fzf)
- [How keys works](#how-keys-works)
- [Install](#install)
- [Your first five minutes](#your-first-five-minutes)
- [Command reference](#command-reference)
- [Modules and file format](#modules-and-file-format)
- [Managing your shortcuts](#managing-your-shortcuts)
- [Beyond shortcuts: remember anything](#beyond-shortcuts-remember-anything)
- [Power moves](#power-moves)
- [Troubleshooting](#troubleshooting)
- [Printable cheatsheet (export)](#printable-cheatsheet-export)
- [Upgrading](#upgrading)
- [Security notes](#security-notes)
- [Releasing](#releasing)
- [Tests and CI](#tests-and-ci)
- [Contributing](#contributing)

---

## Wait, what's fzf?

[fzf](https://github.com/junegunn/fzf) is a **fuzzy finder**: you give it a list of lines, it shows them, and every letter you type filters the list *live*. It's the engine under the hood of keys, and once you get it you'll want it everywhere.

"Fuzzy" means the letters you type must appear **in order**, but **not necessarily next to each other**. So `scrsht` finds `screenshot`, and so does `screen`. Lazy typing is a feature, not a bug.

A few things worth knowing, in the order you'll need them:

| You do | fzf does |
|---|---|
| type `finder hidden` | keeps lines matching **both** words, in any order (space = AND) |
| `↑` / `↓` (or `Ctrl-K` / `Ctrl-J`) | moves the highlighted line |
| `Enter` | picks the highlighted line and prints it |
| `Esc` or `Ctrl-C` | gets you out, no harm done |

And when fuzzy is *too* fuzzy, fzf has a tiny search language:

| Type | Means | Example |
|---|---|---|
| `'word` | exact match, no fuzziness | `'emoji` |
| `^word` | line starts with | `^macos` (only the macos module) |
| `word$` | line ends with | `clipboard$` |
| `!word` | must **not** contain | `screenshot !windows` |
| `a \| b` | either one (OR) | `^k68 \| ^macos` |

Example: `^macos 'finder` shows only the macOS shortcuts for the Finder. A handful of keystrokes, zero googling.

No fzf installed? keys still works: it just prints the matching lines instead of opening the interactive picker.

---

## How keys works

There is no magic, and that's the point. keys is ~200 lines of shell that glue together your text files and fzf:

```mermaid
flowchart LR
    A["~/.config/keys/<br/>macos.txt · windows.txt · k68.txt …"] -->|read every *.txt| B["strip comments, blank lines<br/>and control characters"]
    B -->|one big list| C{fzf installed?}
    C -->|yes| D["fzf<br/>live fuzzy search"]
    C -->|no| E["grep<br/>plain filtered list"]
    D -->|Enter| F["the line you wanted<br/>(or your clipboard, with -c)"]
    E --> F
```

1. **Modules.** Every `*.txt` file in `~/.config/keys/` is a module: one for macOS, one for Windows, one for that keyboard with the mysterious Fn layer.
2. **Merge.** keys reads them all, skips comments and blank lines, removes control characters, and builds one list.
3. **Search.** The list goes to fzf (or to `grep` without fzf), pre-filled with whatever you typed after `keys`.
4. **Result.** You get the line. With `-c` it also lands in your clipboard.

Your shortcuts are never inside the program. The repo holds code and examples; **your data lives in `~/.config/keys/`**, so updating keys (`git pull`) can't touch it.

---

## Install

### macOS / Linux (zsh or bash)

1. **fzf**, optional but strongly recommended. On Linux use your package manager instead: `apt install fzf`, `dnf install fzf` or `pacman -S fzf`.

   ```sh
   brew install fzf
   ```

2. **Get keys.** Needs git. On macOS, if git is missing, the first `git` command offers to install Apple's Command Line Tools (Homebrew installs them too); on Linux use your package manager (`apt install git`, `dnf install git`, `pacman -S git`).

   ```sh
   git clone https://github.com/flexdroide-ai/keys.git ~/.local/share/keys
   ```

3. **Load it at every new terminal.** For bash, write to `~/.bashrc` instead of `~/.zshrc`.

   ```sh
   echo 'source ~/.local/share/keys/keys.sh' >> ~/.zshrc
   ```

4. **Start from the example modules** (keep only the ones you need):

   ```sh
   mkdir -p ~/.config/keys
   cp ~/.local/share/keys/examples/*.txt ~/.config/keys/
   ```

5. **Reload and check:** `keys -v` prints the installed version.

   ```sh
   source ~/.zshrc
   keys -v
   ```

**Already have the repo on disk?** Skip step 2 and run step 3 from inside that folder, so the path is filled in for you:

```sh
echo "source $(pwd)/keys.sh" >> ~/.zshrc
```

If you later move or rename that folder, update the `source` line in `~/.zshrc`.

### Windows (PowerShell)

Works in Windows PowerShell 5.1 (built in) and PowerShell 7.

1. **git and fzf.** Windows ships with neither. fzf is optional but strongly recommended; git is needed to get keys and to update it later.

   ```powershell
   winget install --id Git.Git -e --source winget
   winget install --id junegunn.fzf -e --source winget
   ```

2. **Open a new PowerShell window.** winget updates `PATH`, but only windows opened after the install see `git` and `fzf`.

3. **Allow local scripts.** Windows blocks every script by default, your profile and `keys.ps1` included. `RemoteSigned` runs scripts on your disk and still blocks unsigned ones downloaded from the internet.

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   ```

4. **Get keys:**

   ```powershell
   git clone https://github.com/flexdroide-ai/keys.git $HOME\keys
   ```

5. **Load it at every new window.** On a fresh system the profile file and its folder don't exist yet: the first line creates them only if they are missing, so it never touches a profile you already have.

   ```powershell
   if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
   Add-Content $PROFILE '. "$HOME\keys\keys.ps1"'
   ```

6. **Start from the example modules** (keep only the ones you need):

   ```powershell
   New-Item -ItemType Directory -Force $HOME\.config\keys | Out-Null
   Copy-Item $HOME\keys\examples\*.txt $HOME\.config\keys\
   ```

7. **Reload and check:** `keys -v` prints the installed version.

   ```powershell
   . $PROFILE
   keys -v
   ```

**Already have the repo on disk, or keep keys on another drive** (say `V:\Portable\keys`)? Do steps 1 to 3, then run these from the folder that contains `keys`, instead of steps 4 to 7. The profile is read from whatever folder PowerShell opens in, so it gets the full path, and the `Test-Path` check means a disconnected drive only skips keys instead of printing an error at every start:

```powershell
if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
Add-Content $PROFILE ('$k = "' + (Resolve-Path .\keys\keys.ps1).Path + '"; if (Test-Path $k) { . $k }')
New-Item -ItemType Directory -Force .\.config\keys | Out-Null
Copy-Item .\keys\examples\*.txt .\.config\keys\
Add-Content $PROFILE ('$env:KEYS_DIR = "' + (Resolve-Path .\.config\keys).Path + '"')
. $PROFILE
keys -p
keys -m
```

`keys -p` should print the modules folder on that drive. Prefer your modules in `$HOME\.config\keys`? Skip the `.config` lines and use step 6.

Still blocked by the execution policy? Your organization may enforce it through Group Policy: `Get-ExecutionPolicy -List` shows which scope sets it. If keys came as a zip download instead of `git clone`, also run `Unblock-File $HOME\keys\keys.ps1`.

---

## Your first five minutes

| Try | What happens |
|---|---|
| `keys` | browse everything: type a few letters, watch the list shrink |
| `keys -m` | see which modules are loaded and how big they are |
| `keys keyboard` | fzf opens already filtered: Mac and Windows side by side |
| `keys -l volume` | print matches, no UI (great for scripts) |
| `keys -a maccy "⇧⌘C" "open clipboard history"` | add your own: goes to `maccy.txt` |
| `keys -x macos > mac.md` | a printable Markdown cheatsheet of the macOS module |

What `keys -m` prints with the OS and keyboard examples:

```text
k68              23
macos            19
windows          15
```

57 shortcuts, three modules, zero configuration. The point of having both `macos` and `windows`: when you switch, you search the action you know, and the answer for both systems shows up next to each other.

---

## Command reference

| Command | What it does |
|---|---|
| `keys` | fuzzy search all modules |
| `keys TEXT` | fuzzy search, pre-filtered with TEXT |
| `keys -l [TEXT]` | print matching lines, no fzf (plain substring, case-insensitive) |
| `keys -c [TEXT]` | pick a line and copy it to the clipboard |
| `keys -x [TEXT]` | print a Markdown cheatsheet of all modules, or only of the matching lines |
| `keys -a APP KEYS ACTION` | append an aligned line to the module `APP.txt` (created if missing) |
| `keys -e [MODULE]` | open a module in your editor; no module opens the whole folder |
| `keys -m` | list modules and how many shortcuts each one has |
| `keys -p` | print the keys folder (or `KEYS_FILE` in single-file mode) |
| `keys -v` | version |
| `keys -h` | help |

Heads-up: `keys TEXT` uses fzf's fuzzy rules; `keys -l TEXT` is a plain substring match on the whole line. So `keys -l windows` also finds a macOS line that mentions "windows". Add a word to narrow it down.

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
  modules: k68 23 · macos 19 · windows 15
```

Colors are for display only: the line you pick, and what `keys -c` copies, is always plain text. They are on by default; set `NO_COLOR=1` (the [no-color.org](https://no-color.org) convention) or `KEYS_COLOR=0` to turn them off. The header stays either way. `keys -l` and `keys -x` never print colors.

---

## Modules and file format

```text
~/.config/keys/
├── macos.txt      macOS system shortcuts
├── windows.txt    Windows system shortcuts
├── k68.txt        Fn layer of a ZIYOULANG K68 keyboard
├── maccy.txt      your clipboard manager
└── ...            your own modules
```

Inside a module, one shortcut per line, three fields separated by `|`:

```text
# comments start with #
app        | keys             | action
macos      | ⌃Space           | switch keyboard input source (previous)
k68        | Fn+Esc           | ` (backtick)
windows    | Win+Space        | switch keyboard input language
```

House rules:

- **Name the module after the `app` field** (`k68.txt` holds `k68` lines). `keys -a` relies on it, and `keys ^k68` finds the whole module.
- Keep names lowercase and consistent: `macos`, `windows`, `maccy`, `vscode`.
- Prefix related actions with a word and a colon (`media: volume up`, `pane: split`): instant mini-categories for search.
- Alignment is cosmetic. Search works either way, and `keys -a` aligns for you.
- Files without the `.txt` extension, and hidden files, are ignored. Park your notes next to the modules if you like.

Bundled example modules, ready to copy:

| Module | Shortcuts | What's inside |
|---|---|---|
| `macos.txt` | 19 | Spotlight, app switching, screenshots, Finder tricks |
| `windows.txt` | 15 | Win key combos, snapping, virtual desktops, clipboard history |
| `k68.txt` | 23 | the Fn layer of a ZIYOULANG K68 68-key keyboard |

---

## Managing your shortcuts

- `keys -a osx "⌃Space" "switch keyboard language"` appends one aligned line to `osx.txt`;
- `keys -e osx` opens one module in your editor;
- `keys -e` opens the whole folder.

- With `-a`, pass the three fields as separate quoted arguments. Don't type the `|` yourself: unquoted, the shell treats it as a pipe.
- New device or app = new module. `keys -e maccy` creates `maccy.txt` and keys reads it straight away.
- To remove a module, delete its file. To hide a line without losing it, put `#` in front.

Pick your editor once. keys uses `$VISUAL`, then `$EDITOR`, then `vi` (Windows: `notepad`):

```sh
echo 'export EDITOR="subl -w"' >> ~/.zshrc
```

For VS Code, use `"code --wait"` instead of `"subl -w"`.

The value is split on spaces, so flags like `-w` and `--wait` work. It is never run as shell code (no `eval`), which also means quotes inside it are not interpreted: an editor path with spaces in it won't work. Use the command name on your `PATH` (`subl`, `code`) or a symlink instead.

---

## Printable cheatsheet (export)

`keys -x` prints your shortcuts as Markdown: one section per module, one table per section. Handy to print and keep next to the keyboard during the first days on a new system, or to paste into a doc, a wiki or a note app.

Every module, or only the lines that contain "macos":

```sh
keys -x > cheatsheet.md
keys -x macos > macos.md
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

---

## Beyond shortcuts: remember anything

keys was born for keyboard shortcuts, but under the hood it just searches lines of text. It doesn't care what's in them. So once it's installed, anything you look up twice a month can live in a module:

| Module | What goes in | Example line |
|---|---|---|
| `tmux.txt` (bundled) | 45 tmux shortcuts, same on every OS | `tmux \| prefix z \| pane: zoom / unzoom to full window` |
| `git.txt` | commands you always forget | `git \| git switch -c NAME \| new branch from here` |
| `kubectl.txt` | cluster one-liners | `kubectl \| k get pods -A -o wide \| every pod, every namespace` |
| `itil.txt` | acronyms and glossary | `itil \| MTTR \| mean time to restore` |
| `rhca.txt` | exam prep | `rhel \| nmcli con mod eth0 ipv4.dns 1.1.1.1 \| static DNS` |

Same commands, same format: `keys -a git "git switch -c NAME" "new branch from here"` creates `git.txt`, and `keys branch` finds it.

One rule: never put passwords or tokens in a module. They are plain text files.

---

## Power moves

**Keep your modules in git.** Point keys at your dotfiles and you get history, backup and sync for free:

```sh
echo 'export KEYS_DIR="$HOME/dotfiles/keys"' >> ~/.zshrc
```

**A shorter name.** Two letters beat four:

```sh
echo "alias sc='keys'" >> ~/.zshrc
```

**Make fzf look the way you like.** keys respects your fzf defaults:

```sh
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
```

**One module, one search.** `keys ^macos` (fzf syntax) shows only the macOS module. `keys ^macos 'finder` narrows it to the Finder.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| `keys: command not found` | the `source` line isn't in your shell config, or you didn't reload: `source ~/.zshrc` |
| `keys: fzf not found, showing a plain list` | install fzf (see [Install](#install)); everything else keeps working |
| `keys: no modules in ~/.config/keys` | copy the examples (install step 4) or add one with `keys -a` |
| keys reads only one file | you have `KEYS_FILE` set (single-file mode): remove it from your shell config |
| ⌘ ⌥ ⇧ show up as boxes | your terminal font lacks those glyphs; most modern monospace fonts have them |
| PowerShell refuses to load the script | `Unblock-File $HOME\keys\keys.ps1` |
| codes like `[36m` show up in the list | your terminal or fzf can't show colors: set `NO_COLOR=1` |
| `keys -e` fails with an editor path that has spaces | the editor value is never run as shell code, so quotes don't work: use `subl`, `code` or a symlink |

---

## Upgrading

Your modules live in `~/.config/keys/`, outside the program, so an upgrade never touches them. Upgrading is three steps: update the program, add any new example modules you want, then read the notes of the versions you are skipping.

### 1. Update the program

Installed with git, as in [Install](#install):

Get the latest version, reload it (or just open a new terminal), and check the version you are on now:

```sh
git -C ~/.local/share/keys pull
source ~/.zshrc
keys -v
```

Windows:

```powershell
git -C $HOME\keys pull
. $PROFILE
keys -v
```

- Loaded keys.sh from a folder of your own (the "already have the repo on disk" case)? Run `git pull` in that folder instead.
- Prefer a fixed version to following `main`? `git -C ~/.local/share/keys fetch --tags` and then `git -C ~/.local/share/keys checkout v0.3.0`. To go back to the latest version later: `git -C ~/.local/share/keys switch main`, then `pull` as above.
- Every version and its notes are listed on the [Releases page](https://github.com/flexdroide-ai/keys/releases).

### 2. Add new example modules, without overwriting yours

A new version can bring new example modules. A plain `cp` would overwrite any module of yours with the same name, so copy only the files you don't have yet:

```sh
cp -n ~/.local/share/keys/examples/*.txt ~/.config/keys/
```

On recent Linux versions `cp` may print a warning about `-n` being non-portable: it's harmless, the files you already have are left alone. On Windows:

```powershell
Get-ChildItem $HOME\keys\examples\*.txt |
    Where-Object { -not (Test-Path (Join-Path $HOME\.config\keys $_.Name)) } |
    Copy-Item -Destination $HOME\.config\keys\
```

### 3. Read the notes of the versions you skip

Apply them in order, oldest first.

**From 0.2 to 0.3.** Nothing to change: modules, options and environment variables all work as before. The only behaviour change is in `keys -e`: if your `EDITOR` relied on shell quoting (for example a quoted path with spaces), switch to the command name or a symlink, as explained in [Managing your shortcuts](#managing-your-shortcuts).

**From 0.1 to 0.2.** Version 0.1 read a single file, `~/.config/keys/shortcuts.txt`. That file sits in the keys folder, so from 0.2 on it is read as a module called `shortcuts`: nothing breaks. To go modular, split it into files named after the `app` field, or leave it and add new modules next to it. If you set `KEYS_FILE` in your shell config, you are in single-file mode: remove it (or replace it with `KEYS_DIR`) to use modules.

### Example: from 0.1.0 straight to 0.3.0

Four commands, one per step: update the program, check your settings, add the new example modules, reload and check.

```sh
git -C ~/.local/share/keys pull
grep -n 'KEYS_FILE\|EDITOR' ~/.zshrc
cp -n ~/.local/share/keys/examples/*.txt ~/.config/keys/
source ~/.zshrc && keys -v && keys -m
```

What to do with step 2's output:

- a line `export KEYS_FILE=...`: delete it to switch to modules, or keep it to stay with one file;
- an `EDITOR` value with quotes in it: replace it with the plain command name, for example `export EDITOR="subl -w"`.

After step 4, `keys -v` says `keys 0.3.0` and `keys -m` lists `shortcuts` (your 0.1 file) next to the new modules.

**Never installed keys, but wrote your own function** (something like `keys() { fzf --query="$*" < ~/somefile.txt }`)? Remove it from your shell config, follow [Install](#install), and copy your file into `~/.config/keys/` as a module.

---

## Tests and CI

One line per shell (bash, zsh, PowerShell):

```sh
bash tests/test.sh
KEYS_TEST_SHELL=zsh bash tests/test.sh
pwsh -NoProfile -File tests/test.ps1
```

Every push runs the suites on Ubuntu, macOS and Windows (PowerShell 7 and Windows PowerShell 5.1), plus `shellcheck` and the version check.

---

## Security notes

- Modules are plain text and are never executed: keys only reads and prints them.
- Before a line is printed, shown in fzf or exported, keys removes control characters: ANSI escape sequences, carriage returns and the other non-printing bytes (tabs are kept). A module you got from someone else can't recolor, clear or rewrite your terminal.
- `keys -e` never evaluates `$EDITOR` (see [Managing your shortcuts](#managing-your-shortcuts)).
- Never put passwords or tokens in a module: the files are plain text.

---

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

---

## Contributing

The easiest way in is a module: the shortcuts of an app, a tool or a keyboard you know well. You don't even need git: the **Propose a module** issue form takes the shortcuts as plain text. Missing a module? Ask for it with **Request a module**. Everything is explained in [CONTRIBUTING.md](CONTRIBUTING.md).

Looking for something to do? Browse the issues labeled [`module wanted`](https://github.com/flexdroide-ai/keys/labels/module%20wanted) or [`good first issue`](https://github.com/flexdroide-ai/keys/labels/good%20first%20issue).

### Community modules

Modules written by keys users live in [`community/`](community/). Copy the ones you want next to your own:

```sh
cp -n ~/.local/share/keys/community/<module>.txt ~/.config/keys/
```

| Module | System | Author |
|---|---|---|
| *none yet: yours could be the first* | | |

---

<div align="center">

**Your shortcuts. Plain text. Yours forever.**

[MIT](LICENSE) · made by someone who googled "mac screenshot area" one time too many

</div>
