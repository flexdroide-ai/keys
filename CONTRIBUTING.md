# Contributing to keys

Thanks for helping! The easiest and most useful contribution is a **module**: one text file with the shortcuts of an app, a tool or a keyboard.

Keys started as a tool for one person's shortcut amnesia. Every module, fix and idea you share makes it useful for many more: thank you for your time and your know-how.

## Ways to contribute

| You want to… | Do this |
|---|---|
| share a module and you know git | open a pull request that adds `community/<name>.txt` (see below) |
| share a module without git | open an issue with the **Propose a module** form and paste the shortcuts there |
| ask for a module you need | open an issue with the **Request a module** form |
| report a bug | open an issue with the **Bug report** form |
| pick something to work on | browse the issues labeled [`module wanted`](https://github.com/flexdroide-ai/keys/labels/module%20wanted) or [`good first issue`](https://github.com/flexdroide-ai/keys/labels/good%20first%20issue) |

## Adding a community module

1. Create `community/<name>.txt`. Use a short, lowercase name: letters, digits and `-` (for example `vscode-macos.txt`).
2. Start the file with these two lines:

   ```text
   # source: https://link-to-the-official-documentation
   # author: @your-github-user
   ```

3. Add one shortcut per line, three fields separated by `|`, and use the file name as the first field:

   ```text
   vscode-macos | ⌘P               | quick open a file
   vscode-macos | ⌘⇧P              | command palette
   ```

4. Check it locally: `bash scripts/check-modules.sh` must print `modules OK`.
5. Open a pull request. CI runs the same check on every push.

Rules that keep modules trustworthy:

- **Only shortcuts you can verify**, from the official documentation linked in `# source:`. No guesses, no shortcuts that only work with your own remaps.
- **Descriptions in English**, short and lowercase, like the bundled examples. A prefix groups related actions: `pane: split`, `media: volume up`.
- **One system per module** when shortcuts differ between systems: `vscode-macos.txt` and `vscode-windows.txt`, not one mixed file.
- **Don't reuse a name from `examples/`.** People copy both folders into the same place, and one file would overwrite the other.
- No passwords, tokens or personal data, ever: modules are plain text and public.

When your module is merged, it gets a row in the **Community modules** table of the README, with your name on it.

## Changing the code

keys has two implementations that must behave the same: `keys.sh` (zsh and bash) and `keys.ps1` (PowerShell).

- Change both, and add tests to `tests/test.sh` and `tests/test.ps1`.
- Run the suites before opening the pull request:

  ```sh
  bash tests/test.sh
  KEYS_TEST_SHELL=zsh bash tests/test.sh
  pwsh -NoProfile -File tests/test.ps1
  shellcheck keys.sh tests/test.sh scripts/*.sh
  ```

- Add a line under `## Unreleased` in `CHANGELOG.md`.

## License

By contributing, you agree that your contribution is released under the project's [MIT license](LICENSE).
