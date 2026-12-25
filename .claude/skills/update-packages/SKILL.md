---
name: update-packages
description: Compare the packages installed on this machine (Homebrew formulae and casks, and Mac App Store apps on macOS) with .chezmoidata/packages.yaml, then add, remove or uninstall what the user picks. Use when the user asks to sync, update or review the package list, or asks what is installed but not tracked. Works on macOS and Linux.
---

# Update the package list

The package list is `.chezmoidata/packages.yaml`. `run_onchange_install-packages.sh.tmpl` turns it into a Brewfile for `brew bundle`. Sections:

- `packages.shared.brews`: formulae for every machine (macOS and the Linux work laptop, both use Homebrew).
- `packages.darwin.brews`, `packages.darwin.casks`: macOS only.
- `packages.darwin.mas`: Mac App Store apps, as `{ name: '...', id: ... }`.
- `packages.darwin.safari_extensions`: Safari extensions from the App Store, in the same format and kept apart from `mas`.

## 1. Compare

Run `bash .claude/skills/update-packages/compare.sh` from the repo root. It only reads. On Linux it compares against `shared` alone, because the `darwin` sections don't apply there.

## 2. Report and ask

Present the results as a table with a suggestion for each package. Don't edit anything yet.

- **Not tracked:** suggest `shared` for command-line tools wanted on every machine and `darwin` for macOS-only tools. Say when something is better handled elsewhere: language servers and runtimes (e.g. `gopls`) through asdf or the language's own tooling.
- **App Store apps:** never propose the whole `mas list`. List the untracked apps and let the user choose. Safari extensions go in `safari_extensions`.
- **Tracked but not installed:** ask whether to remove the entry or install the package. On Linux, a missing `shared` formula may still be wanted; don't assume it should go.
- **Tracked but only a dependency:** not a problem. Keeping it tracked protects it from `brew autoremove`.
- **Not managed by Homebrew:** some tools come from asdf on the work laptop (e.g. terragrunt; the fish `tg` alias depends on it), and Linux has distro packages. Don't suggest adding these to Homebrew, and don't flag aliases for them as broken.

After the table, collect the choices with `AskUserQuestion` instead of asking in prose:

- **Untracked formulae:** one question each, with the options `shared`, `darwin`, leave untracked and uninstall. On Linux, leave out `darwin`.
- **Untracked casks:** one multi-select question, "Which casks should be tracked?". Leftovers stay installed and untracked.
- **Untracked App Store apps:** one multi-select question, in the same way.
- **Tracked but not installed:** one question each: install, remove the entry, or leave as is.
- Put the suggested option first, marked "(Recommended)", and say in its description what the package is.
- The tool takes at most 4 questions per call and 2 to 4 options per question. Split longer lists over several questions or calls. If a multi-select has only one package, ask a track / leave untracked question instead.
- Skip categories with nothing to decide. An unselected package means no change, never uninstall.
- Choosing uninstall here only names the package; still confirm as described in step 4.

If the tool isn't available, ask in the reply.

## 3. Apply what the user picks

- Keep every list in alphabetical order (`mas` and `safari_extensions` by name). Use `mas list` for the exact name and id.
- Check the YAML still parses: `ruby -ryaml -e 'YAML.load_file(".chezmoidata/packages.yaml")'` (or `python3 -c 'import yaml…'` where ruby is missing).
- Check the generated Brewfile without installing anything:
  ```sh
  chezmoi execute-template < run_onchange_install-packages.sh.tmpl | sed -n '/<<EOF/,/^EOF/p' | sed '1d;$d' > "$TMP/Brewfile"
  brew bundle check --no-upgrade --file="$TMP/Brewfile"
  ```
- Install new packages directly (`brew install`, `brew install --cask`, `mas install <id>`) only when the user agrees.

## 4. Uninstalling

Only uninstall what the user names, and confirm before you do.

1. Before uninstalling, look for a running service (`brew services list`).
2. Run `brew uninstall <name>`, then `brew autoremove`, and report which dependencies autoremove took. Suggest tracking any of them the user uses directly.
3. Homebrew can leave a service running from a deleted binary, along with its launch agent (macOS: `~/Library/LaunchAgents/sh.brew.<name>.plist`) or its systemd user unit (Linux). Stop the service and remove that file as part of the uninstall.
4. Report leftover data folders with their sizes (e.g. `~/.<name>`, `~/.config/<name>`, `~/.local/share/<name>`). Ask before deleting any of them.

## Don'ts

- Don't commit unless the user asks.
- Don't run a full `chezmoi apply`: it runs the install script. If configuration files need applying, use `chezmoi apply --exclude scripts`.
