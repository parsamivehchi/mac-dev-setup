# Go back

There is no uninstall script. These steps are manual.

## Before the first run: save what you have

Setup saves the five macOS settings domains below to `~/before-setup-<date>/` before it first writes to them. It does not save the rest, so do this yourself.

```bash
mkdir -p ~/before-setup && cd ~/before-setup
for d in com.apple.dock com.apple.finder NSGlobalDomain com.apple.screencapture com.apple.AppleMultitouchTrackpad; do
  defaults export "$d" "$d.plist"
done
cp ~/.gitconfig gitconfig
ls -l ~/.zshrc ~/.config/ghostty/config ~/.config/starship.toml > configs.txt
cp -L ~/.zshrc zshrc
cp -L ~/.config/ghostty/config ghostty-config
cp -L ~/.config/starship.toml starship.toml
ls ~/.ssh > ssh.txt
```

An error for a file you do not have is fine. These copies hold your own settings: do not commit them.

## macOS settings

Delete the keys the script wrote, then load your saved values (from `~/before-setup`, or from the dated folder setup made). A key you had never set goes back to the macOS default. Loading a saved file also puts back any other setting in it that you changed since.

```bash
cd ~/before-setup
del() { d=$1; shift; for k in "$@"; do defaults delete "$d" "$k" 2>/dev/null; done; }
del com.apple.dock autohide tilesize autohide-delay autohide-time-modifier show-recents mineffect mru-spaces
del com.apple.finder ShowPathbar ShowStatusBar FXPreferredViewStyle _FXSortFoldersFirst FXEnableExtensionChangeWarning
del NSGlobalDomain AppleShowAllExtensions KeyRepeat InitialKeyRepeat NSAutomaticSpellingCorrectionEnabled NSAutomaticCapitalizationEnabled NSAutomaticDashSubstitutionEnabled NSAutomaticQuoteSubstitutionEnabled com.apple.swipescrolldirection
del com.apple.screencapture location type disable-shadow
del com.apple.AppleMultitouchTrackpad Clicking
for f in *.plist; do defaults import "${f%.plist}" "$f"; done
chflags hidden ~/Library
killall Dock Finder
```

Log out and in again for keyboard and trackpad settings.

## Config files and Ollama

```bash
launchctl unload ~/Library/LaunchAgents/com.user.ollama.plist
rm ~/Library/LaunchAgents/com.user.ollama.plist
for f in ~/.zshrc ~/.config/ghostty/config ~/.config/starship.toml; do
  [ -L "$f" ] && rm "$f"
  [ -f "$f.bak" ] && mv "$f.bak" "$f"
done
```

The `.bak` without a date is the oldest copy. If a file was a link before, its target is in the `.link.txt` file beside it: make that link again.

## Git and SSH

Copy `~/before-setup/gitconfig` back to `~/.gitconfig`. If `restore.sh` unpacked SSH keys, your earlier `~/.ssh` is in `~/.ssh.before-restore-*`. Delete `~/.ssh/id_ed25519` and `id_ed25519.pub` **only if** they are not listed in `~/before-setup/ssh.txt`, and remove the key from GitHub if you added it.

## Software

- One package: `brew uninstall <name>`, or `brew uninstall --cask <name>`.
- Claude Code: `npm uninstall -g @anthropic-ai/claude-code`.
- A model: `ollama rm <model>`.
- uv: [uninstall steps](https://docs.astral.sh/uv/getting-started/installation/). Bun: [installation page](https://bun.sh/docs/installation). Homebrew: [uninstall script](https://github.com/Homebrew/install).
- Both installers may have added lines to your shell profile. Check it.

Do not use `brew bundle cleanup` for this: it removes what is **not** in the Brewfile.
