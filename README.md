<p align="center">
  <a href="https://mivehchi.app/mac-setup"><picture><source media="(prefers-color-scheme: dark) and (min-width: 662px) and (max-width: 767px), (prefers-color-scheme: dark) and (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/hero-grid-dark.svg"><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/hero-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/hero-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/hero-phone-light.svg"><source media="(min-width: 662px) and (max-width: 767px), (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/hero-grid-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/hero-mid-light.svg"><img align="top" alt="mac-dev-setup: set up, back up and restore a development Mac from one repository. Look first: ./setup.sh --dry-run. Target: Apple Silicon. Written in: Bash. Licence: MIT." src="docs/readme/hero-light.svg"></picture></a>
</p>

Bash scripts that set up a development Mac on Apple Silicon in 18 phases, and back it up and restore it when you move. They change system settings, shell files and installed software, so look first.

> **Run the dry run first.** A real run installs about 120 packages and changes settings, and there is no uninstaller.

<p align="center">
  <a href="docs/what-changes.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 662px) and (max-width: 767px), (prefers-color-scheme: dark) and (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-changes-grid-dark.svg"><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-changes-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-changes-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-changes-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-changes-phone-light.svg"><source media="(min-width: 662px) and (max-width: 767px), (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-changes-grid-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-changes-mid-light.svg"><img align="top" alt="What changes: Every phase and what it writes on your Mac. Read first. Read." src="docs/readme/card-changes-light.svg"></picture></a><a href="docs/undo.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 662px) and (max-width: 767px), (prefers-color-scheme: dark) and (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-undo-grid-dark.svg"><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-undo-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-undo-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-undo-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-undo-phone-light.svg"><source media="(min-width: 662px) and (max-width: 767px), (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-undo-grid-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-undo-mid-light.svg"><img align="top" alt="Go back: Save your settings first, then undo by hand. No uninstaller. Undo." src="docs/readme/card-undo-light.svg"></picture></a><a href="docs/migration.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 662px) and (max-width: 767px), (prefers-color-scheme: dark) and (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-move-grid-dark.svg"><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-move-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-move-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-move-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-move-phone-light.svg"><source media="(min-width: 662px) and (max-width: 767px), (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/card-move-grid-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-move-mid-light.svg"><img align="top" alt="Move a Mac: Audit, back up with encryption, restore. Migration. Move." src="docs/readme/card-move-light.svg"></picture></a>
</p>

<p align="center">
  <a href="docs/what-changes.md">What changes</a> ·
  <a href="docs/undo.md">Go back</a> ·
  <a href="docs/migration.md">Move a Mac</a> ·
  <a href="#known-problems">Known problems</a> ·
  <a href="https://mivehchi.app/mac-setup">Web page</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

<p align="center">
  <a href="https://mivehchi.app/mac-setup"><picture><source media="(prefers-color-scheme: dark) and (min-width: 662px) and (max-width: 767px), (prefers-color-scheme: dark) and (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/strip-grid-dark.svg"><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/strip-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/strip-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/strip-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/strip-phone-light.svg"><source media="(min-width: 662px) and (max-width: 767px), (min-width: 934px) and (max-width: 1279px)" srcset="docs/readme/strip-grid-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/strip-mid-light.svg"><img align="top" alt="18: Phases, each announced as it runs. 120: Brewfile apps and tools: 50 formulae, 40 casks, 30 App Store. AES-256: Encrypts the .env files and SSH keys you back up. SHA-256: Backup manifest, checked before a restore" src="docs/readme/strip-light.svg"></picture></a>
</p>

## Look before you run

```bash
git clone https://github.com/parsamivehchi/mac-dev-setup.git ~/mac-dev-setup
cd ~/mac-dev-setup
./setup.sh --dry-run
```

The dry run prints what each of the 18 phases would do and changes nothing. A mistyped option is refused, so it cannot turn into a real run.

<p align="center">
  <a href="docs/what-changes.md">
    <picture><source media="(prefers-color-scheme: dark) and (min-width: 601px)" srcset="docs/readme/dry-run-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/dry-run-phone-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/dry-run-phone-light.svg"><img alt="Terminal dry run of setup.sh, phases 1 to 11: command line tools already installed, then would install Homebrew, 50 formulae, 40 casks, 30 App Store apps, Claude Code, uv, Bun and Ollama models, configure Git and SSH, apply macOS defaults, link .zshrc, Ghostty and Starship configs and install the Ollama LaunchAgent." src="docs/readme/dry-run-light.svg"></picture>
  </a>
</p>

The picture is an excerpt (phases 1 to 11) of a real dry run, started with an empty home folder and only the system tools on the path, much like a new Mac with the command line tools installed.

Then read what you are about to run: [`setup.sh`](setup.sh), the [`Brewfile`](Brewfile), [`config/zshrc`](config/zshrc), [`scripts/macos_defaults.sh`](scripts/macos_defaults.sh) and the [Ollama LaunchAgent](LaunchAgents/com.user.ollama.plist). The Brewfile and configs are one person's choices: fork and edit them.

## What it changes on your Mac

| Phase | What happens in a real run |
|---|---|
| 1 and 2 | Installs the Xcode command line tools and Homebrew, or updates Homebrew |
| 3 and 4 | Asks for your password, adds three third-party Homebrew taps and runs the Brewfile (50 formulae, 40 casks, 30 App Store apps). Listed packages you already have are **upgraded** |
| 5 to 7 | Installs Claude Code, uv and Bun |
| 8 | Downloads five Ollama models, about 39 GB |
| 9 | Fills in global Git settings you have not set and makes an SSH key **without a passphrase** if `~/.ssh/id_ed25519` does not exist |
| 10 | Saves your current values once, then changes Dock, Finder, keyboard, screenshot, trackpad and Spaces settings, then restarts the Dock and Finder |
| 11 | Links your shell, Ghostty and Starship configs to this folder and starts Ollama at login |
| 12 to 15 | Restores from the newest folder in `backups/`, if there is one |
| 16 and 17 | Lists missing apps and checks the tools |
| 18 | Copies configs and docs to iCloud Drive, if the expected folder exists |

After phase 11, `~/.zshrc` is a file in your clone. Anything added to it, by you or an installer, can end up in a commit: put API keys and other private lines in `~/.zshrc.local`.

`./setup.sh --skip-restore` leaves out phases 12 to 15. If a step fails, the run lists it at the end and exits with an error. The exact files and settings are in [What changes](docs/what-changes.md).

**Your network:** Ollama listens on `127.0.0.1:11434`, so only your Mac can reach it. `./setup.sh --ollama-lan` opens it to other devices on your network. Ollama asks for no password, so use that only on a network you trust. A LaunchAgent installed by an earlier version of this kit is left as it is: setup points it out and says how to close it.

## Go back

There is no uninstall script. Save your current settings **before** the first run, then follow [Go back](docs/undo.md). A replaced `.zshrc`, Ghostty config or Starship config is kept as `.bak` if it was a plain file (a later one gets a date on the end). If it was a link, its old target is noted beside it in a `.link.txt` file. The macOS settings are saved to `~/before-setup-<date>/` before the first write.

The linked files live in this folder, so do not delete or move the clone while they are in use.

## Known problems

Still open on 2026-12-24. The scripts are tested with stand-in commands in a temporary home folder (`./tests/test-scripts.sh`, system Bash of macOS). **They have not had a real run on a fresh Mac since the last fixes.**

1. **The `curl` one-liner in `bootstrap.sh` is untried on a new Mac.** Use the `git clone` commands above.
2. **Phase 1 waits for ever** if you close the command line tools dialog without installing. Press Ctrl and C, then run setup again.
3. **`audit.sh` can list a Brewfile formula as not installed** when another package brought it in.
4. **Some shell aliases name models that setup does not download** (`cc-local-heavy` and `cc-local-tiny` use `gemma4`). Pull them yourself or edit `scripts/pull_models.sh`.

## Move to a new Mac

`audit.sh` compares the Mac with the Brewfile, `backup.sh` exports configs and encrypts `.env` files and SSH keys with AES-256, and `restore.sh` puts them back after checking a SHA-256 manifest. `.env` files and repositories are only looked for in `~/Desktop/DEV`. It does not write over an `.env` file or a Claude memory note that is already there. Steps and cautions: [Move a Mac](docs/migration.md).

| Script | Purpose |
|---|---|
| `setup.sh` | The 18 phases (`--dry-run`, `--skip-restore`, `--ollama-lan`) |
| `audit.sh` | Readiness report before a move |
| `backup.sh` | Export configs and data, encrypt secrets (`--skip-secrets`, `--skip-projects`, `--export-config`) |
| `restore.sh` | Restore from a backup folder |
| `bootstrap.sh` | One-file start: command line tools, Homebrew, clone, setup |
| `tests/verify.sh` | Checks tools and apps after setup |
| `tests/test-scripts.sh` | Tests every script without touching your Mac |
| `scripts/icloud-sync.sh` | Mirror configs and docs to iCloud Drive |

## More

- [What is included and how to make it yours](docs/customize.md)
- [Fresh Mac rebuild guide](docs/rebuild-guide.md), [package reference](docs/dependencies.md), [app inventory](docs/apps-inventory.md), [config map](docs/configs-map.md)
- [Manual checklist](tests/checklist.md) and [lessons learned](LESSONS.md)

## What it does not do

- It does not undo itself.
- It does not put your old macOS settings back by itself. It saves them; you load them.
- It does not support Intel Macs: paths assume Homebrew in `/opt/homebrew`.
- It does not back up your files, photos or app data. It is not a replacement for Time Machine.

## Requirements and licence

An Apple Silicon Mac, an internet connection, an administrator account and, for the App Store apps, a signed-in App Store. [MIT licence](LICENSE).
