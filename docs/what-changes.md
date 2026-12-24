# What changes on your Mac

This is what a real run of `./setup.sh` writes. `./setup.sh --dry-run` changes nothing. A step that fails is listed at the end and the run exits with an error. See also [Known problems](../README.md#known-problems) and [Go back](undo.md).

## Software (phases 1 to 8)

- Xcode command line tools, if missing.
- Homebrew through its official install script, or `brew update` if present.
- Your password is asked once and kept active for the length of the run.
- Homebrew taps `stripe/stripe-cli`, `supabase/tap` and `minicodemonkey/chief` are added and marked as trusted.
- Everything in the [Brewfile](../Brewfile). `brew bundle` also upgrades listed packages you already have, which can move tools such as Node, Python or Go to a new major version.
- If `brew trust` fails, setup turns Homebrew's tap trust check off for that run.
- Claude Code with `npm install -g`, uv with the installer from astral.sh, Bun with the installer from bun.sh.
- Ollama models `qwen3-coder`, `qwen2.5-coder:14b`, `deepseek-r1:14b`, `llama3.2:3b` and `nomic-embed-text`, about 39 GB in total.

## Git and SSH (phase 9)

- Asks for your name and email if Git has none, or if you choose not to keep them.
- Sets globally: `init.defaultBranch main`, `pull.rebase true`, `core.editor "code --wait"`, `push.autoSetupRemote true`, each only if you have no value of your own.
- If `~/.ssh/id_ed25519` does not exist, makes it **with an empty passphrase** and adds it to the SSH agent. You can add one afterwards with `ssh-keygen -p -f ~/.ssh/id_ed25519`.

## macOS settings (phase 10)

Before the first write, the five domains below are exported to `~/before-setup-<date>/`. If an export fails, nothing is changed. The values are written again on every run.

| Domain | Keys written |
|---|---|
| `com.apple.dock` | `autohide`, `tilesize` (36), `autohide-delay`, `autohide-time-modifier`, `show-recents`, `mineffect` (scale), `mru-spaces` |
| `NSGlobalDomain` | `AppleShowAllExtensions`, `KeyRepeat`, `InitialKeyRepeat`, `NSAutomaticSpellingCorrectionEnabled`, `NSAutomaticCapitalizationEnabled`, `NSAutomaticDashSubstitutionEnabled`, `NSAutomaticQuoteSubstitutionEnabled`, `com.apple.swipescrolldirection` (natural scrolling off) |
| `com.apple.finder` | `ShowPathbar`, `ShowStatusBar`, `FXPreferredViewStyle` (list), `_FXSortFoldersFirst`, `FXEnableExtensionChangeWarning` |
| `com.apple.screencapture` | `location` (`~/Screenshots`), `type` (png), `disable-shadow` |
| `com.apple.AppleMultitouchTrackpad` | `Clicking` (tap to click) |

It also shows the `~/Library` folder, creates `~/Screenshots` and restarts the Dock and Finder.

## Files (phase 11)

| Path | What happens |
|---|---|
| `~/.zshrc` | Linked to `config/zshrc` |
| `~/.config/ghostty/config` | Linked to `config/ghostty/config` |
| `~/.config/starship.toml` | Linked to `config/starship.toml` |
| `~/Library/LaunchAgents/com.user.ollama.plist` | Copied and loaded, unless one is already there |

A plain file in the way is renamed to `.bak`, or to `.bak.<date>` if a `.bak` is there already. A link to somewhere else is replaced, and its old target is noted in `<file>.link.txt`.

The LaunchAgent runs `ollama serve` at login, restarts it if it quits, writes to `/tmp/ollama.log` and listens on `127.0.0.1:11434`, which only your Mac can reach. With `--ollama-lan` it listens on `0.0.0.0:11434` instead, with no password, for other devices on your network. If another Ollama already holds port 11434, the agent keeps restarting and fills `/tmp/ollama.err`. An agent that is already there is not changed.

`~/.zshrc` is now a file in your clone, so lines added to it can be committed and pushed. Put private lines in `~/.zshrc.local`, which the `zshrc` reads.

The `zshrc` sets its own prompt, aliases and Ollama variables, reads `VERCEL_TOKEN` from your Keychain and colours each Ghostty pane. Note that `cc-skip` and the `cc-local` aliases run Claude Code **with permission prompts turned off**.

## Restore and sync (phases 12 to 18)

These use the newest folder in `backups/` and do nothing without one.

- Claude Code: settings files are added only if absent. Memory files are added only if absent.
- VS Code and Cursor: listed extensions are installed; settings, keybindings and snippets are added only if absent.
- Raycast: preferences are added only if absent.
- Repositories in the backup's list are cloned into `~/Desktop/DEV/`.
- Phase 18 copies `zshrc`, the Ghostty, Starship and Ollama configs, the Brewfile and four docs into `iCloud Drive/@ BACKUPS & CONFIGURATIONS/mac-setup-mirror/`, only if the `@ BACKUPS & CONFIGURATIONS` folder exists. Without it the phase is skipped.
