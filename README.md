<p align="center">
  <a href="https://mivehchi.app/mac-setup"><picture><source media="(prefers-color-scheme: dark) and (min-width: 601px)" srcset="docs/readme/hero-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-phone-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/hero-phone-light.svg"><img alt="mac-dev-setup: set up, back up and restore a development Mac from one repository. Look first: ./setup.sh --dry-run. Target: Apple Silicon. Written in: Bash. Licence: MIT." src="docs/readme/hero-light.svg"></picture></a>
</p>

Bash scripts that set up a development Mac on Apple Silicon in 18 phases, and back it up and restore it when you move. They change system settings, shell files and installed software, so look first.

> **Read [Known problems](#known-problems) before a real run.** Today the package phase installs nothing on a current Homebrew, and the run can stop before the end.

<p align="center">
  <a href="docs/what-changes.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-changes-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-changes-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-changes-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-changes-phone-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-changes-mid-light.svg"><img alt="What changes: Every phase and what it writes on your Mac. Read first. Read." src="docs/readme/card-changes-light.svg"></picture></a>
  <a href="docs/undo.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-undo-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-undo-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-undo-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-undo-phone-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-undo-mid-light.svg"><img alt="Go back: Save your settings first, then undo by hand. No uninstaller. Undo." src="docs/readme/card-undo-light.svg"></picture></a>
  <a href="docs/migration.md"><picture><source media="(prefers-color-scheme: dark) and (min-width: 1280px)" srcset="docs/readme/card-move-dark.svg"><source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/readme/card-move-phone-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/card-move-mid-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/card-move-phone-light.svg"><source media="(max-width: 1279px)" srcset="docs/readme/card-move-mid-light.svg"><img alt="Move a Mac: Audit, back up with encryption, restore. Migration. Move." src="docs/readme/card-move-light.svg"></picture></a>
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
  <a href="https://mivehchi.app/mac-setup"><picture><source media="(prefers-color-scheme: dark) and (min-width: 601px)" srcset="docs/readme/strip-dark.svg"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/strip-phone-dark.svg"><source media="(max-width: 600px)" srcset="docs/readme/strip-phone-light.svg"><img alt="18: Phases, each announced as it runs. 120: Brewfile apps and tools: 50 formulae, 40 casks, 30 App Store. AES-256: Encrypts the .env files and SSH keys you back up. SHA-256: Backup manifest, checked before a restore" src="docs/readme/strip-light.svg"></picture></a>
</p>

## Look before you run

```bash
git clone https://github.com/parsamivehchi/mac-dev-setup.git ~/mac-dev-setup
cd ~/mac-dev-setup
./setup.sh --dry-run
```

The dry run prints what each phase would do and changes nothing. With the repository as it is, it stops at phase 16 ([why, and the one-line fix](#known-problems)).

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
| 3 and 4 | Asks for your password, adds three third-party Homebrew taps and runs the Brewfile (50 formulae, 40 casks, 30 App Store apps) |
| 5 to 7 | Installs Claude Code, uv and Bun |
| 8 | Downloads five Ollama models |
| 9 | Changes your global Git settings and makes an SSH key **without a passphrase** if you have none |
| 10 | Changes Dock, Finder, keyboard, screenshot, trackpad and Spaces settings, then restarts the Dock and Finder |
| 11 | Links your shell, Ghostty and Starship configs to this folder and starts Ollama at login |
| 12 to 15 | Restores from the newest folder in `backups/`, if there is one |
| 16 and 17 | Lists missing apps and checks the tools |
| 18 | Copies configs and docs to iCloud Drive, if the expected folder exists |

`./setup.sh --skip-restore` leaves out phases 12 to 15. The exact files and settings are in [What changes](docs/what-changes.md).

**Your network:** the LaunchAgent starts Ollama on `0.0.0.0:11434`, so other devices on your network can reach it. To keep it on your Mac only, change that value to `127.0.0.1:11434` in `LaunchAgents/com.user.ollama.plist` before you run.

## Go back

There is no uninstall script. Save your current settings **before** the first run, then follow [Go back](docs/undo.md). A replaced `.zshrc`, Ghostty config or Starship config is kept as `.bak` if it was a plain file. If it was a link, the link is replaced and no copy is made.

The linked files live in this folder, so do not delete or move the clone while they are in use.

## Known problems

Found by reading the scripts and running the safe parts on 2026-12-24, with Homebrew 7.0.22 and the system Bash of macOS.

1. **Phase 3 installs no packages.** `setup.sh` passes `--no-lock` to `brew bundle`, which current Homebrew rejects. The script then reports that the packages were installed. Until it is fixed, install Homebrew and the packages yourself before running `setup.sh`:
   ```bash
   for t in stripe/stripe-cli supabase/tap minicodemonkey/chief; do brew tap "$t"; done
   brew trust stripe/stripe-cli supabase/tap minicodemonkey/chief
   brew bundle --file=Brewfile
   ```
2. **The run stops at phase 16** while the `MANUAL_APPS` list in `setup.sh` is empty, so phases 17 and 18 do not run. Add one app name to the list.
3. **The run stops at phase 9** if Git already has your name and email. Remove the "Keep current config?" block near the top of `scripts/git_config.sh`, which needs a newer Bash than macOS has.
4. **`restore.sh` stops** when a repository from the backup already exists on disk, before it reaches the encrypted secrets.
5. **The `curl` one-liner in `bootstrap.sh` is not ready.** It holds a `YOUR_USERNAME` placeholder for forks. Use the `git clone` commands above.

## Move to a new Mac

`audit.sh` compares the Mac with the Brewfile, `backup.sh` exports configs and encrypts `.env` files and SSH keys with AES-256, and `restore.sh` puts them back after checking a SHA-256 manifest. Steps and cautions: [Move a Mac](docs/migration.md).

| Script | Purpose |
|---|---|
| `setup.sh` | The 18 phases (`--dry-run`, `--skip-restore`) |
| `audit.sh` | Readiness report before a move |
| `backup.sh` | Export configs and data, encrypt secrets (`--skip-secrets`, `--skip-projects`) |
| `restore.sh` | Restore from a backup folder |
| `bootstrap.sh` | Entry point for a fork: command line tools, Homebrew, clone, setup |
| `tests/verify.sh` | Checks tools and apps after setup |
| `scripts/icloud-sync.sh` | Mirror configs and docs to iCloud Drive |

## More

- [What is included and how to make it yours](docs/customize.md)
- [Fresh Mac rebuild guide](docs/rebuild-guide.md), [package reference](docs/dependencies.md), [app inventory](docs/apps-inventory.md), [config map](docs/configs-map.md)
- [Manual checklist](tests/checklist.md) and [lessons learned](LESSONS.md)

## What it does not do

- It does not undo itself.
- It does not save your old macOS settings before changing them.
- It does not support Intel Macs: paths assume Homebrew in `/opt/homebrew`.
- It does not back up your files, photos or app data. It is not a replacement for Time Machine.

## Requirements and licence

An Apple Silicon Mac, an internet connection, an administrator account and, for the App Store apps, a signed-in App Store. [MIT licence](LICENSE).
