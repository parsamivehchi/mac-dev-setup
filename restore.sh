#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Mac Migration Restore
# Restores configs, data, and secrets from a backup.
# Run on your NEW Mac AFTER setup.sh completes.
#
# Usage: ./restore.sh <backup_dir>
#        ./restore.sh backups/20260227_153000
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Helpers ----------------------------------------------------------------

header() {
    echo ""
    echo -e "\033[1;36m━━━ $1\033[0m"
}

ok() { echo -e "  \033[1;32m✓\033[0m $1"; }
warn() { echo -e "  \033[1;33m!\033[0m $1"; }
fail() { echo -e "  \033[1;31m✗\033[0m $1"; }
info() { echo -e "  \033[0;37m·\033[0m $1"; }
skip() { echo -e "  \033[1;33m→\033[0m $1 (skipping)"; }

FAILED=0
failed() { fail "$1"; FAILED=1; }

# Decrypted archives never stay on disk, however the script ends
TMPFILE=""
STAGE=""
trap '[[ -z "$TMPFILE" ]] || rm -f "$TMPFILE"; [[ -z "$STAGE" ]] || rm -rf "$STAGE"' EXIT

# A repository address without the user name or token some carry
no_token() {
    sed -e 's#^\([Hh][Tt][Tt][Pp][Ss]\{0,1\}://\)[^/]*@#\1#' \
        -e 's#^\([A-Za-z+]*://[^/:@]*\):[^/]*@#\1@#' <<<"$1"
}

# Unpack the .env archive aside, then copy only the files that are not there yet
restore_env() {
    local file rel dest added=0 same=0 kept=0
    STAGE=$(mktemp -d "${TMPDIR:-/tmp}/env-restore.XXXXXX")
    if ! tar xzf "$TMPFILE" -C "$STAGE"; then
        failed "Some .env files could not be unpacked"
    fi
    while IFS= read -r -d '' file <&3; do
        rel="${file#"$STAGE"/}"
        # Older backups hold the whole old path (Users/<name>/Desktop/DEV/...)
        case "$rel" in
            Desktop/DEV/*) ;;
            */Desktop/DEV/*) rel="Desktop/DEV/${rel#*/Desktop/DEV/}" ;;
            *) failed "Not under Desktop/DEV, not restored: ${rel}"; continue ;;
        esac
        dest="$HOME/$rel"
        if [[ -e "$dest" || -L "$dest" ]]; then
            if cmp -s "$file" "$dest"; then
                same=$((same + 1))
            else
                warn "Kept the file already there: ~/${rel}"
                kept=$((kept + 1))
            fi
        elif mkdir -p "$(dirname "$dest")" && cp -pP "$file" "$dest"; then
            added=$((added + 1))
        else
            failed "Could not restore ~/${rel}"
        fi
    done 3< <(find "$STAGE" \( -type f -o -type l \) -print0)
    rm -rf "$STAGE"
    ok ".env files: ${added} restored, ${same} already the same, ${kept} kept as they were"
    if [[ "$kept" -gt 0 ]]; then
        info "To read the backup's copies, unpack the archive into an empty folder:"
        info "openssl enc -aes-256-cbc -d -pbkdf2 -in <backup>/secrets/env_files.tar.gz.enc | tar xzf - -C <folder>"
    fi
}

# ============================================================================
# Validate backup
# ============================================================================

if [[ $# -lt 1 || "$1" == -h || "$1" == --help ]]; then
    echo "Usage: ./restore.sh <backup_dir>"
    echo ""
    echo "Available backups:"
    if [[ -d "${SCRIPT_DIR}/backups" ]]; then
        ls -1d "${SCRIPT_DIR}"/backups/*/ 2>/dev/null | while read -r d; do
            echo "  $(basename "$d")"
        done
    else
        echo "  (none found)"
    fi
    [[ $# -ge 1 ]] && exit 0
    exit 1
fi

BACKUP_DIR="$1"
# Handle relative paths
if [[ ! "$BACKUP_DIR" = /* ]]; then
    BACKUP_DIR="${SCRIPT_DIR}/${BACKUP_DIR}"
fi

if [[ ! -d "$BACKUP_DIR" ]]; then
    fail "Backup directory not found: $BACKUP_DIR"
    exit 1
fi

echo -e "\033[1;34m╔════════════════════════════════════════╗\033[0m"
echo -e "\033[1;34m║    Mac Migration Restore               ║\033[0m"
echo -e "\033[1;34m╚════════════════════════════════════════╝\033[0m"
echo ""
info "Restoring from: ${BACKUP_DIR}"

# ============================================================================
# 1. Verify Manifest
# ============================================================================
header "1. Verifying Backup Integrity"

MANIFEST="$BACKUP_DIR/manifest.json"
if [[ -f "$MANIFEST" ]]; then
    if VERIFY_RESULT=$(python3 -c "
import json, hashlib, os, sys

manifest = json.load(open(sys.argv[1]))
backup_dir = sys.argv[2]
errors = 0
checked = 0

for rel_path, meta in manifest.get('files', {}).items():
    fpath = os.path.join(backup_dir, rel_path)
    if not os.path.exists(fpath):
        print(f'  MISSING: {rel_path}')
        errors += 1
        continue
    sha = hashlib.sha256(open(fpath, 'rb').read()).hexdigest()
    if sha != meta['sha256']:
        print(f'  CORRUPT: {rel_path}')
        errors += 1
    checked += 1

if errors > 0:
    print(f'  {errors} errors found in {checked + errors} files')
    sys.exit(1)
else:
    print(f'  All {checked} files verified OK')
" "$MANIFEST" "$BACKUP_DIR" 2>&1); then
        ok "$VERIFY_RESULT"
    else
        fail "Backup integrity check failed:"
        echo "$VERIFY_RESULT"
        read -rp "  Continue anyway? [y/N] " CONFIRM || CONFIRM=""
        [[ "$CONFIRM" =~ ^[Yy] ]] || exit 1
    fi
else
    warn "No manifest.json found - skipping integrity check"
fi

# ============================================================================
# 2. Claude Code
# ============================================================================
header "2. Restoring Claude Code"

if [[ -d "$BACKUP_DIR/claude" ]]; then
    if bash "${SCRIPT_DIR}/scripts/restore_claude.sh" "$BACKUP_DIR"; then
        ok "Claude Code restore complete"
    else
        failed "Claude Code restore was not complete"
    fi
else
    info "No Claude backup found, skipping"
fi

# ============================================================================
# 3. Editors (VS Code + Cursor)
# ============================================================================
header "3. Restoring Editors"

if [[ -d "$BACKUP_DIR/editors" ]]; then
    if bash "${SCRIPT_DIR}/scripts/restore_editors.sh" "$BACKUP_DIR"; then
        ok "Editor restore complete"
    else
        failed "Editor restore was not complete"
    fi
else
    info "No editor backup found, skipping"
fi

# ============================================================================
# 4. Raycast
# ============================================================================
header "4. Restoring Raycast"

if [[ -d "$BACKUP_DIR/raycast" ]]; then
    if bash "${SCRIPT_DIR}/scripts/restore_raycast.sh" "$BACKUP_DIR"; then
        ok "Raycast restore complete"
    else
        failed "Raycast restore was not complete"
    fi
else
    info "No Raycast backup found, skipping"
fi

# ============================================================================
# 5. Project Data
# ============================================================================
header "5. Restoring Project Data"

PROJECT_BACKUP="$BACKUP_DIR/project-data"
if [[ -d "$PROJECT_BACKUP" ]]; then
    # >>> CUSTOMIZE: Add project-specific data restore here <<<
    # Example:
    # if [[ -f "$PROJECT_BACKUP/my-project-data.tar.gz" ]]; then
    #     tar xzf "$PROJECT_BACKUP/my-project-data.tar.gz" -C "$HOME/projects/my-project"
    #     ok "my-project data restored"
    # fi

    # Clone git repos
    if [[ -f "$PROJECT_BACKUP/git_repos.txt" ]]; then
        echo ""
        info "Git repositories to clone:"
        while IFS='|' read -r name remote _ <&3; do
            [[ "$name" == "#"* ]] && continue
            [[ -z "$name" ]] && continue
            TARGET="$HOME/Desktop/DEV/$name"
            if [[ -d "$TARGET" ]]; then
                skip "$name already exists"
            elif [[ "$remote" == "no-remote" ]]; then
                skip "$name has no remote"
            else
                read -rp "  Clone $name from $(no_token "$remote")? [Y/n] " CONFIRM || CONFIRM="n"
                if [[ ! "$CONFIRM" =~ ^[Nn] ]]; then
                    if git clone "$remote" "$TARGET" </dev/null 2>/dev/null; then
                        ok "Cloned $name"
                    else
                        failed "Failed to clone $name"
                    fi
                fi
            fi
        done 3< "$PROJECT_BACKUP/git_repos.txt"
    fi
else
    info "No project data backup found, skipping"
fi

# ============================================================================
# 6. Secrets
# ============================================================================
header "6. Restoring Secrets"

SECRETS_BACKUP="$BACKUP_DIR/secrets"
if [[ -d "$SECRETS_BACKUP" ]]; then
    # .env files
    if [[ -f "$SECRETS_BACKUP/env_files.tar.gz.enc" ]]; then
        echo ""
        echo "  Decrypting .env files..."
        TMPFILE=$(mktemp)
        if openssl enc -aes-256-cbc -d -salt -pbkdf2 \
            -in "$SECRETS_BACKUP/env_files.tar.gz.enc" \
            -out "$TMPFILE" 2>/dev/null; then
            restore_env
        else
            failed "Decryption failed (wrong passphrase?)"
        fi
        rm -f "$TMPFILE"
    fi

    # SSH keys
    if [[ -f "$SECRETS_BACKUP/ssh_keys.tar.gz.enc" ]]; then
        echo ""
        if [[ -d "$HOME/.ssh" ]] && [[ -n "$(ls -A "$HOME/.ssh" 2>/dev/null)" ]]; then
            warn "${HOME}/.ssh already has content"
            read -rp "  Restore SSH keys anyway? [y/N] " CONFIRM || CONFIRM="n"
        else
            CONFIRM="y"
        fi

        if [[ "$CONFIRM" =~ ^[Yy] ]]; then
            echo "  Decrypting SSH keys..."
            TMPFILE=$(mktemp)
            if openssl enc -aes-256-cbc -d -salt -pbkdf2 \
                -in "$SECRETS_BACKUP/ssh_keys.tar.gz.enc" \
                -out "$TMPFILE" 2>/dev/null; then
                # Keep what is there now (setup may have just made a new key)
                SSH_OK=true
                if [[ -d "$HOME/.ssh" ]] && [[ -n "$(ls -A "$HOME/.ssh" 2>/dev/null)" ]]; then
                    if SSH_OLD=$(mktemp -d "$HOME/.ssh.before-restore-$(date +%Y%m%d-%H%M%S).XXXXXX") &&
                        cp -pR "$HOME/.ssh/." "$SSH_OLD/" && chmod 700 "$SSH_OLD"; then
                        ok "Current ~/.ssh copied to ${SSH_OLD}"
                    else
                        SSH_OK=false
                    fi
                fi
                if [[ "$SSH_OK" == false ]]; then
                    failed "Could not copy the current ~/.ssh, so SSH keys were not restored"
                elif tar xzf "$TMPFILE" -C "$HOME"; then
                    chmod 700 "$HOME/.ssh"
                    chmod 600 "$HOME/.ssh"/id_* 2>/dev/null || true
                    chmod 644 "$HOME/.ssh"/*.pub 2>/dev/null || true
                    ok "Restored SSH keys with correct permissions"
                else
                    failed "SSH keys could not be unpacked"
                fi
            else
                failed "Decryption failed (wrong passphrase?)"
            fi
            rm -f "$TMPFILE"
        fi
    fi
else
    info "No secrets backup found, skipping"
fi

# ============================================================================
# Summary
# ============================================================================
echo ""
echo -e "\033[1;34m════════════════════════════════════════\033[0m"
if [[ "$FAILED" == 0 ]]; then
    echo -e "\033[1;32m  Restore Complete!\033[0m"
else
    echo -e "\033[1;31m  Restore finished with failed steps (see above)\033[0m"
fi
echo -e "\033[1;34m════════════════════════════════════════\033[0m"
echo ""
echo "  Next steps:"
echo "    1. Run ./tests/verify.sh for automated checks"
echo "    2. Walk through tests/checklist.md for manual verification"
echo "    3. Open Claude Code - plugins will auto-download"
echo "    4. Open VS Code/Cursor - verify extensions loaded"
echo "    5. Open Raycast - re-import settings if needed"
echo ""
exit "$FAILED"
