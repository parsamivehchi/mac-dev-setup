#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Mac Setup for LLM Development
# One-command bootstrap. A second run keeps your files, but writes the macOS
# settings again and may upgrade Homebrew packages.
#
# Usage: ./setup.sh [--dry-run] [--skip-restore] [--ollama-lan]
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOTAL_PHASES=18
DRY_RUN=false
SKIP_RESTORE=false
OLLAMA_LAN=false
BREW_BIN="${BREW_BIN:-/opt/homebrew/bin/brew}"
FAILED_STEPS=""
USAGE="Usage: ./setup.sh [--dry-run] [--skip-restore] [--ollama-lan]"

for arg in "$@"; do
    case "$arg" in
        --dry-run)      DRY_RUN=true ;;
        --skip-restore) SKIP_RESTORE=true ;;
        --ollama-lan)   OLLAMA_LAN=true ;;
        -h|--help)
            echo "$USAGE"
            echo "  --dry-run       Show what would be done without making changes"
            echo "  --skip-restore  Skip phases 12-15 (config/data restoration)"
            echo "  --ollama-lan    Let other devices on your network use Ollama (no password)"
            exit 0
            ;;
        *)
            # A mistyped --dry-run must never turn into a real run
            echo "Unknown option: $arg" >&2
            echo "$USAGE" >&2
            exit 2
            ;;
    esac
done

# --- Helpers ----------------------------------------------------------------

phase() {
    local num="$1"
    local msg="$2"
    echo -e "\n\033[1;34m[Phase ${num}/${TOTAL_PHASES}]\033[0m ${msg}"
}

success() {
    echo -e "  \033[1;32m✓\033[0m $1"
}

skip() {
    echo -e "  \033[1;33m→\033[0m $1 (already done, skipping)"
}

fail() {
    echo -e "  \033[1;31m✗\033[0m $1"
}

dry() {
    echo -e "  \033[1;35m[dry-run]\033[0m $1"
}

# A step that did not work: say so now, list it at the end, exit non-zero
failed() {
    fail "$1"
    FAILED_STEPS="${FAILED_STEPS}    - $1\n"
}

if [[ "$DRY_RUN" == true ]]; then
    echo -e "\033[1;35m══ DRY RUN MODE - no changes will be made ══\033[0m"
    echo ""
fi

# ============================================================================
# Phase 1: Xcode Command Line Tools
# ============================================================================
phase 1 "Installing Xcode CLI tools..."

if xcode-select -p &>/dev/null; then
    skip "Xcode CLI tools installed"
else
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would install Xcode CLI tools"
    else
        echo "  Installing Xcode CLI tools (this may open a dialog)..."
        xcode-select --install 2>/dev/null || true
        echo "  Waiting for Xcode CLI tools installation to complete..."
        until xcode-select -p &>/dev/null; do
            sleep 5
        done
        success "Xcode CLI tools installed"
    fi
fi

# ============================================================================
# Phase 2: Homebrew
# ============================================================================
phase 2 "Installing Homebrew..."

if command -v brew &>/dev/null; then
    skip "Homebrew installed"
    if [[ "$DRY_RUN" != true ]]; then
        echo "  Updating Homebrew..."
        if brew update --quiet; then
            success "Homebrew updated"
        else
            failed "brew update failed"
        fi
    fi
else
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would install Homebrew"
    else
        echo "  Installing Homebrew..."
        # Assigned first: a failed download stops here instead of running nothing
        installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        /bin/bash -c "$installer"
        if [[ -x "$BREW_BIN" ]]; then
            eval "$("$BREW_BIN" shellenv)"
        fi
        if ! command -v brew &>/dev/null; then
            fail "Homebrew was not installed"
            exit 1
        fi
        success "Homebrew installed"
    fi
fi

# ============================================================================
# Phase 3: Brew Bundle
# ============================================================================
phase 3 "Installing Homebrew packages (Brewfile)..."

# --- Make this phase fully non-interactive (no per-package y/n, no hints) ----
export HOMEBREW_NO_ENV_HINTS=1
export HOMEBREW_NO_INSTALL_CLEANUP=1
export NONINTERACTIVE=1
if [[ "$DRY_RUN" != true ]]; then
    # One sudo prompt for the whole run; keep it warm so casks never block.
    sudo -v
    ( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) >/dev/null 2>&1 &
    SUDO_KEEPALIVE_PID=$!
    trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT
    # Homebrew 6 silently ignores untrusted taps, so trust the ones the Brewfile uses.
    for t in stripe/stripe-cli supabase/tap minicodemonkey/chief; do
        brew tap "$t" 2>/dev/null || true
    done
    brew trust stripe/stripe-cli supabase/tap minicodemonkey/chief 2>/dev/null \
        || export HOMEBREW_NO_REQUIRE_TAP_TRUST=1
fi

if [[ -f "${SCRIPT_DIR}/Brewfile" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
        FORMULAE_COUNT=$(grep -c '^brew ' "${SCRIPT_DIR}/Brewfile" || true)
        CASK_COUNT=$(grep -c '^cask ' "${SCRIPT_DIR}/Brewfile" || true)
        MAS_COUNT=$(grep -c '^mas ' "${SCRIPT_DIR}/Brewfile" || true)
        dry "Would install ${FORMULAE_COUNT} formulae, ${CASK_COUNT} casks, ${MAS_COUNT} App Store apps (and upgrade listed ones already installed)"
    else
        if brew bundle --file="${SCRIPT_DIR}/Brewfile" --quiet; then
            success "Brewfile packages installed"
        else
            failed "brew bundle did not install everything (see the messages above)"
        fi
    fi
else
    failed "Brewfile not found at ${SCRIPT_DIR}/Brewfile"
fi

# ============================================================================
# Phase 4: Mac App Store Verification
# ============================================================================
phase 4 "Verifying Mac App Store apps..."

if command -v mas &>/dev/null; then
    MAS_INSTALLED=$( (mas list 2>/dev/null || true) | wc -l | tr -d ' ')
    success "${MAS_INSTALLED} App Store apps installed"
    echo "  If apps are missing, sign in to the App Store and run this again."
else
    if [[ "$DRY_RUN" == true ]]; then
        fail "mas CLI not installed yet (Phase 3 installs it)"
    else
        failed "mas CLI not installed (should have been installed in Phase 3)"
    fi
fi

# ============================================================================
# Phase 5: Claude Code
# ============================================================================
phase 5 "Installing Claude Code..."

if command -v claude &>/dev/null; then
    skip "Claude Code already installed"
else
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would install Claude Code via npm"
    elif command -v npm &>/dev/null; then
        if npm install -g @anthropic-ai/claude-code; then
            success "Claude Code installed"
        else
            failed "Claude Code did not install"
        fi
    else
        failed "Claude Code not installed: npm not found, install Node.js first"
    fi
fi

# ============================================================================
# Phase 6: uv (Python package manager)
# ============================================================================
phase 6 "Installing uv..."

if command -v uv &>/dev/null; then
    skip "uv already installed"
else
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would install uv"
    else
        if curl -LsSf https://astral.sh/uv/install.sh | sh; then
            export PATH="$HOME/.local/bin:$PATH"   # so phase 17 can find it
            success "uv installed"
        else
            failed "uv did not install"
        fi
    fi
fi

# ============================================================================
# Phase 7: Bun (JS runtime)
# ============================================================================
phase 7 "Installing Bun..."

if command -v bun &>/dev/null; then
    skip "Bun already installed"
else
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would install Bun"
    else
        if curl -fsSL https://bun.sh/install | bash; then
            export PATH="$HOME/.bun/bin:$PATH"     # so phase 17 can find it
            success "Bun installed"
        else
            failed "Bun did not install"
        fi
    fi
fi

# ============================================================================
# Phase 8: Ollama Models
# ============================================================================
phase 8 "Pulling Ollama models..."

if [[ -x "${SCRIPT_DIR}/scripts/pull_models.sh" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would pull Ollama models (five, about 39 GB in total)"
    else
        if bash "${SCRIPT_DIR}/scripts/pull_models.sh"; then
            success "Ollama models pulled"
        else
            failed "Some Ollama models were not pulled"
        fi
    fi
else
    failed "scripts/pull_models.sh not found or not executable"
fi

# ============================================================================
# Phase 9: Git + SSH
# ============================================================================
phase 9 "Configuring Git and SSH..."

if [[ -x "${SCRIPT_DIR}/scripts/git_config.sh" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would configure Git and SSH"
    else
        if bash "${SCRIPT_DIR}/scripts/git_config.sh"; then
            success "Git and SSH configured"
        else
            failed "Git and SSH setup is not complete"
        fi
    fi
else
    failed "scripts/git_config.sh not found or not executable"
fi

# ============================================================================
# Phase 10: macOS Defaults
# ============================================================================
phase 10 "Applying macOS defaults..."

if [[ -x "${SCRIPT_DIR}/scripts/macos_defaults.sh" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would apply macOS defaults"
    else
        if bash "${SCRIPT_DIR}/scripts/macos_defaults.sh"; then
            success "macOS defaults applied"
        else
            failed "macOS defaults were not all applied"
        fi
    fi
else
    failed "scripts/macos_defaults.sh not found or not executable"
fi

# ============================================================================
# Phase 11: Symlink Configs (dotfiles)
# ============================================================================
phase 11 "Symlinking configuration files..."

link_config() {
    local src="$1"
    local dst="$2"
    local dst_dir
    dst_dir="$(dirname "$dst")"

    if [[ ! -f "$src" ]]; then
        failed "Source not found: ${src}"
        return
    fi

    if [[ "$DRY_RUN" == true ]]; then
        if [[ -L "$dst" ]]; then
            local current_target
            current_target="$(readlink "$dst")"
            if [[ "$current_target" == "$src" ]]; then
                skip "$(basename "$dst") already linked"
            else
                dry "Would relink $(basename "$dst")"
            fi
        elif [[ -f "$dst" ]]; then
            dry "Would backup and link $(basename "$dst")"
        else
            dry "Would link $(basename "$dst")"
        fi
        return
    fi

    mkdir -p "$dst_dir"

    if [[ -L "$dst" ]]; then
        local current_target
        current_target="$(readlink "$dst")"
        if [[ "$current_target" == "$src" ]]; then
            skip "$(basename "$dst") already linked"
            return
        fi
        echo "  $(basename "$dst") was a link to ${current_target} (noted in ${dst}.link.txt)"
        echo "${dst} -> ${current_target}" >> "${dst}.link.txt"
        rm -f "$dst"
    elif [[ -f "$dst" ]]; then
        # The first .bak holds the original, so a later run never writes over it
        local keep="${dst}.bak" n=1 stamp
        stamp="$(date +%Y%m%d-%H%M%S)"
        if [[ -e "$keep" || -L "$keep" ]]; then keep="${dst}.bak.${stamp}"; fi
        while [[ -e "$keep" || -L "$keep" ]]; do
            n=$((n + 1))
            keep="${dst}.bak.${stamp}-${n}"
        done
        echo "  Backing up existing $(basename "$dst") to ${keep}"
        mv "$dst" "$keep"
    fi

    ln -sf "$src" "$dst"
    success "Linked $(basename "$dst")"
}

link_config "${SCRIPT_DIR}/config/zshrc" "${HOME}/.zshrc"
link_config "${SCRIPT_DIR}/config/ghostty/config" "${HOME}/.config/ghostty/config"

# Starship config (optional - zshrc uses custom prompt by default, but starship is available)
if [[ -f "${SCRIPT_DIR}/config/starship.toml" ]]; then
    link_config "${SCRIPT_DIR}/config/starship.toml" "${HOME}/.config/starship.toml"
fi

# Install Ollama LaunchAgent
LAUNCHAGENT_SRC="${SCRIPT_DIR}/LaunchAgents/com.user.ollama.plist"
LAUNCHAGENT_DST="${HOME}/Library/LaunchAgents/com.user.ollama.plist"

if [[ "$OLLAMA_LAN" == true ]]; then
    echo -e "  \033[1;33m!\033[0m --ollama-lan: Ollama will answer other devices on your network, with no password."
    echo "    Anyone who can reach this Mac can run and change your models."
fi

if [[ -f "$LAUNCHAGENT_SRC" ]]; then
    if [[ -L "$LAUNCHAGENT_DST" || -f "$LAUNCHAGENT_DST" ]]; then
        skip "Ollama LaunchAgent already installed"
        if grep -q '0\.0\.0\.0' "$LAUNCHAGENT_DST" 2>/dev/null; then
            echo -e "  \033[1;33m!\033[0m It lets other devices on your network use Ollama. To stop that,"
            echo "    change 0.0.0.0 to 127.0.0.1 in ${LAUNCHAGENT_DST}, then log out and in."
        elif [[ "$OLLAMA_LAN" == true ]]; then
            echo "  It was not changed. Unload and delete it, then run setup again with --ollama-lan."
        fi
    elif [[ "$DRY_RUN" == true ]]; then
        dry "Would install Ollama LaunchAgent"
    else
        mkdir -p "${HOME}/Library/LaunchAgents"
        if [[ "$OLLAMA_LAN" == true ]]; then
            sed 's/127\.0\.0\.1:11434/0.0.0.0:11434/' "$LAUNCHAGENT_SRC" > "$LAUNCHAGENT_DST"
        else
            cp "$LAUNCHAGENT_SRC" "$LAUNCHAGENT_DST"
        fi
        if launchctl load "$LAUNCHAGENT_DST"; then
            success "Ollama LaunchAgent installed and loaded"
        else
            failed "Ollama LaunchAgent copied but not loaded"
        fi
    fi
fi

# ============================================================================
# Phase 12: Claude Code Config Restore
# ============================================================================
phase 12 "Restoring Claude Code configuration..."

if [[ "$SKIP_RESTORE" == true ]]; then
    skip "Skipped (--skip-restore)"
elif [[ -x "${SCRIPT_DIR}/scripts/restore_claude.sh" ]]; then
    # Find the most recent backup
    LATEST_BACKUP=$(ls -1d "${SCRIPT_DIR}"/backups/*/ 2>/dev/null | sort | tail -1 || true)
    if [[ -n "$LATEST_BACKUP" ]] && [[ -d "$LATEST_BACKUP/claude" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            dry "Would restore Claude config from $(basename "$LATEST_BACKUP")"
        else
            if bash "${SCRIPT_DIR}/scripts/restore_claude.sh" "$LATEST_BACKUP"; then
                success "Claude Code config restored"
            else
                failed "Claude Code config was not fully restored"
            fi
        fi
    else
        skip "No Claude backup found in backups/"
    fi
else
    failed "scripts/restore_claude.sh not found or not executable"
fi

# ============================================================================
# Phase 13: Editor Settings Restore
# ============================================================================
phase 13 "Restoring editor settings..."

if [[ "$SKIP_RESTORE" == true ]]; then
    skip "Skipped (--skip-restore)"
elif [[ -x "${SCRIPT_DIR}/scripts/restore_editors.sh" ]]; then
    LATEST_BACKUP=$(ls -1d "${SCRIPT_DIR}"/backups/*/ 2>/dev/null | sort | tail -1 || true)
    if [[ -n "$LATEST_BACKUP" ]] && [[ -d "$LATEST_BACKUP/editors" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            dry "Would restore editor settings from $(basename "$LATEST_BACKUP")"
        else
            if bash "${SCRIPT_DIR}/scripts/restore_editors.sh" "$LATEST_BACKUP"; then
                success "Editor settings restored"
            else
                failed "Editor settings were not fully restored"
            fi
        fi
    else
        skip "No editor backup found in backups/"
    fi
else
    failed "scripts/restore_editors.sh not found or not executable"
fi

# ============================================================================
# Phase 14: Raycast Preferences Restore
# ============================================================================
phase 14 "Restoring Raycast preferences..."

if [[ "$SKIP_RESTORE" == true ]]; then
    skip "Skipped (--skip-restore)"
elif [[ -x "${SCRIPT_DIR}/scripts/restore_raycast.sh" ]]; then
    LATEST_BACKUP=$(ls -1d "${SCRIPT_DIR}"/backups/*/ 2>/dev/null | sort | tail -1 || true)
    if [[ -n "$LATEST_BACKUP" ]] && [[ -d "$LATEST_BACKUP/raycast" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            dry "Would restore Raycast preferences from $(basename "$LATEST_BACKUP")"
        else
            if bash "${SCRIPT_DIR}/scripts/restore_raycast.sh" "$LATEST_BACKUP"; then
                success "Raycast preferences restored"
            else
                failed "Raycast preferences were not fully restored"
            fi
        fi
    else
        skip "No Raycast backup found in backups/"
    fi
else
    failed "scripts/restore_raycast.sh not found or not executable"
fi

# ============================================================================
# Phase 15: Project Data Restore
# ============================================================================
phase 15 "Restoring project data..."

if [[ "$SKIP_RESTORE" == true ]]; then
    skip "Skipped (--skip-restore)"
else
    LATEST_BACKUP=$(ls -1d "${SCRIPT_DIR}"/backups/*/ 2>/dev/null | sort | tail -1 || true)
    if [[ -n "$LATEST_BACKUP" ]] && [[ -d "$LATEST_BACKUP/project-data" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            dry "Would restore project data from $(basename "$LATEST_BACKUP")"
        else
            PROJECT_BACKUP="$LATEST_BACKUP/project-data"

            # Git repos
            if [[ -f "$PROJECT_BACKUP/git_repos.txt" ]]; then
                while IFS='|' read -r name remote _ <&3; do
                    [[ "$name" == "#"* ]] && continue
                    [[ -z "$name" ]] && continue
                    TARGET="$HOME/Desktop/DEV/$name"
                    if [[ -d "$TARGET" ]]; then
                        skip "$name"
                    else
                        if [[ "$remote" == "no-remote" ]]; then
                            skip "$name has no remote, nothing to clone"
                        elif git clone "$remote" "$TARGET" </dev/null 2>/dev/null; then
                            success "Cloned $name"
                        else
                            failed "Failed to clone $name"
                        fi
                    fi
                done 3< "$PROJECT_BACKUP/git_repos.txt"
            fi
        fi
    else
        skip "No project data backup found in backups/"
    fi
fi

# ============================================================================
# Phase 16: Manual App Checklist
# ============================================================================
phase 16 "Checking for non-Homebrew apps..."

# >>> CUSTOMIZE: Add apps that aren't managed by Homebrew or the App Store <<<
MANUAL_APPS=(
    # "Adobe Creative Cloud"
    # "Logitech Options+"
    # Add your manually-installed apps here
)

MISSING_MANUAL=0
for app in ${MANUAL_APPS[@]+"${MANUAL_APPS[@]}"}; do
    if [[ ! -d "/Applications/${app}.app" ]]; then
        echo -e "  \033[0;37m·\033[0m ${app} - manual install needed"
        MISSING_MANUAL=$((MISSING_MANUAL + 1))
    fi
done

if [[ "$MISSING_MANUAL" -eq 0 ]]; then
    success "All manual apps present"
else
    echo "  ${MISSING_MANUAL} apps require manual installation"
fi

# ============================================================================
# Phase 17: Verification
# ============================================================================
phase 17 "Verifying installations..."

TOOLS=(
    "git" "gh" "brew" "node" "npm" "python3" "uv" "bun"
    "bat" "eza" "fzf" "rg" "fd" "jq" "yq"
    "tmux" "stow" "starship" "zoxide"
    "ollama" "claude" "btop" "htop"
    "mas" "deno" "ffmpeg" "lazygit" "ncdu" "pandoc"
)

pass_count=0
fail_count=0

for tool in "${TOOLS[@]}"; do
    if command -v "$tool" &>/dev/null; then
        success "${tool}"
        pass_count=$((pass_count + 1))
    else
        fail "${tool} not found in PATH"
        fail_count=$((fail_count + 1))
    fi
done

if [[ "$fail_count" -gt 0 && "$DRY_RUN" != true ]]; then
    failed "${fail_count} tools not found in PATH (listed under phase 17)"
fi

# ============================================================================
# Phase 18: iCloud Sync (optional)
# ============================================================================
phase 18 "Syncing configs to iCloud..."

ICLOUD_SYNC="${SCRIPT_DIR}/scripts/icloud-sync.sh"
if [[ ! -d "$HOME/Library/Mobile Documents/com~apple~CloudDocs/@ BACKUPS & CONFIGURATIONS" ]]; then
    echo -e "  \033[1;33m→\033[0m No iCloud backup folder, so nothing is copied to iCloud (optional)"
elif [[ -x "$ICLOUD_SYNC" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
        dry "Would sync configs and docs to iCloud"
    else
        bash "$ICLOUD_SYNC" && success "iCloud sync complete" || {
            failed "iCloud sync failed"
        }
    fi
else
    failed "scripts/icloud-sync.sh not found or not executable"
fi

# ============================================================================
# Summary
# ============================================================================
echo ""
echo -e "\033[1;34m════════════════════════════════════════\033[0m"
if [[ "$DRY_RUN" == true ]]; then
    echo -e "\033[1;35m  Dry Run Complete! (no changes made)\033[0m"
elif [[ -n "$FAILED_STEPS" ]]; then
    echo -e "\033[1;31m  Mac Setup finished with failed steps\033[0m"
else
    echo -e "\033[1;32m  Mac Setup Complete!\033[0m"
fi
echo -e "\033[1;34m════════════════════════════════════════\033[0m"
echo ""
echo "  Tools verified: ${pass_count} passed, ${fail_count} failed"
echo ""
if [[ -n "$FAILED_STEPS" ]]; then
    echo "  Failed steps (fix the cause, then run ./setup.sh again; that writes the"
    echo "  macOS settings again and may upgrade Homebrew packages):"
    echo -e "$FAILED_STEPS"
fi
if [[ "$DRY_RUN" != true && -L "$HOME/.zshrc" ]]; then
    echo "  Your ~/.zshrc is now a file in this Git clone. Put private lines, such as"
    echo "  API keys, in ~/.zshrc.local instead."
    echo ""
fi
echo "  Next steps:"
echo "    1. Restart your terminal (or run: source ~/.zshrc)"
echo "    2. Add your SSH key to GitHub: https://github.com/settings/keys"
echo "    3. Store API tokens in Keychain:"
echo "       security add-generic-password -a \"\$USER\" -s \"VERCEL_TOKEN\" -w \"your-token\" -U"
echo "    4. Start Ollama: ollama serve (or it runs via LaunchAgent)"
if [[ "$SKIP_RESTORE" == true ]]; then
    echo "    5. Run ./restore.sh <backup_dir> to restore configs and data"
fi
echo "    6. Run ./tests/verify.sh for comprehensive verification"
echo "    7. Walk through tests/checklist.md for manual checks"
echo "    8. Import Raycast/Rectangle/Stats configs from iCloud backup"
echo ""

if [[ -n "$FAILED_STEPS" ]]; then
    exit 1
fi
