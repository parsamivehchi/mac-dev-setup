# What is included, and how to make it yours

## Brewfile: 120 entries

- **50 formulae**: git, gh, bat, eza, fzf, ripgrep, fd, jq, node, python, go, ollama and more.
- **40 casks**: Ghostty, Cursor, VS Code, Docker, Raycast, Rectangle, Claude, ChatGPT, Arc and more.
- **30 App Store apps**: Xcode, Bitwarden, Perplexity, Amphetamine and more.

## Configuration

- **zshrc**: custom prompt, Git aliases, Claude Code aliases (Anthropic and local Ollama), Ghostty pane colours, Python virtual environment helpers.
- **Ghostty**: Catppuccin theme, JetBrains Mono Nerd Font, drop-down terminal on Ctrl and backtick.
- **Git and SSH**: identity and an ed25519 key.
- **Ollama**: a LaunchAgent and five models.

## Make it yours

1. `Brewfile`: add or remove packages.
2. `config/zshrc`: aliases, path, prompt.
3. `config/ghostty/config`: terminal looks and keys.
4. `scripts/pull_models.sh`: which models to download.
5. `scripts/macos_defaults.sh`: which settings to change.
6. `bootstrap.sh`: set `REPO_SLUG` to your fork (`owner/name`). The iCloud note takes its address from the clone's `origin`.
7. `setup.sh`: list the apps you install by hand in `MANUAL_APPS`.
8. Keep API tokens in the Keychain, not in files:
   ```bash
   security add-generic-password -a "$USER" -s "TOKEN_NAME" -w "value" -U
   ```
   A command typed this way stays in your shell history.

## Layout

```
mac-dev-setup/
  setup.sh  audit.sh  backup.sh  restore.sh  bootstrap.sh
  Brewfile
  config/        zshrc, Ghostty, Starship, Ollama, Claude Code, VS Code, Cursor
  scripts/       Git, macOS settings, models, restore helpers, iCloud sync
  LaunchAgents/  Ollama background service
  docs/          guides and package reference
  tests/         verify.sh and a manual checklist
  site/          the web page at mivehchi.app/mac-setup
  backups/       made by backup.sh, ignored by Git
```
