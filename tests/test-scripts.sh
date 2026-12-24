#!/bin/bash
# ============================================================================
# Script tests - safe to run on any Mac.
#
# Everything runs on a COPY of the repo, in a temporary HOME, with a PATH that
# holds only stubs and a short list of file tools. brew, git, defaults, sudo,
# curl, launchctl and the rest are stubs that write what they were asked to a
# log. Uses the system Bash (/bin/bash, 3.2), which is what a new Mac has.
#
# Usage: ./tests/test-scripts.sh          (KEEP=1 keeps the temporary folder)
# ============================================================================
set -u

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHELLCHECK="$(command -v shellcheck || true)"
PYTHON="$(python3 -c 'import sys; print(sys.executable)')"
GIT_REAL="$(command -v git || true)"
# A failed mktemp prints nothing, and cd "" stays in the current folder, which the
# exit trap would then remove. So stop here unless a new folder really exists.
T="$(mktemp -d)" || exit 1
[[ -n "$T" && -d "$T" ]] || { echo "No temporary folder, so nothing was run." >&2; exit 1; }
T="$(cd "$T" && pwd -P)"
cleanup() {
    if [[ "${KEEP:-0}" == 1 ]]; then echo "Kept: $T"; return; fi
    case "$T" in
        ''|/|"$HOME"|"$SRC") echo "Not removing '$T'" >&2 ;;
        *) rm -rf "$T" ;;
    esac
}
trap cleanup EXIT

PASS=0
FAILED=0
pass() { PASS=$((PASS + 1)); }
bad() { FAILED=$((FAILED + 1)); echo "  FAIL: $1"; }
# assert "description" command...
assert() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then pass; else bad "$d"; fi; }
refute() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then bad "$d"; else pass; fi; }
has() { grep -qF -- "$1" "$OUT"; }
called() { grep -qE -- "$1" "$LOG"; }
section() { echo "== $1"; }

# --- Stubs ------------------------------------------------------------------

mkdir -p "$T/safe" "$T/stubs" "$T/tmp"
ln -s /bin/bash "$T/safe/bash"
ln -s /bin/bash "$T/safe/sh"
ln -s "$PYTHON" "$T/safe/python3"
for tool in awk basename cat chmod cmp comm cp cut date df dirname du find grep \
    head ln ls mkdir mv readlink rm sed sort stat tail tar tee touch tr wc; do
    for dir in /bin /usr/bin; do
        if [[ -x "$dir/$tool" ]]; then ln -s "$dir/$tool" "$T/safe/$tool"; break; fi
    done
done

# macOS mktemp ignores TMPDIR; keep temporary files where the tests can see them
printf '#!/bin/bash\n[[ $# -gt 0 ]] && exec /usr/bin/mktemp "$@"\nexec /usr/bin/mktemp "$TMPDIR/tmp.XXXXXX"\n' > "$T/safe/mktemp"
chmod +x "$T/safe/mktemp"

cat > "$T/stub" <<'STUB'
#!/bin/bash
name="${0##*/}"
[[ "$name" == sleep ]] && exec /bin/sleep 0.1
echo "$name $*" >> "$STUB_LOG"
case "$name" in
    xcode-select) exit 0 ;;
    brew)
        case "${1:-}" in
            bundle)
                for a in "$@"; do
                    [[ "$a" == --no-lock ]] && { echo "Error: invalid option: --no-lock" >&2; exit 1; }
                done
                if [[ "${2:-}" == dump ]]; then
                    for a in "$@"; do [[ "$a" == --file=* ]] && echo 'brew "jq"' > "${a#--file=}"; done
                    exit 0
                fi
                exit "${STUB_BUNDLE_RC:-0}" ;;
            shellenv) echo "export PATH=\"$(dirname "$0"):\$PATH\"" ;;
            leaves) echo jq ;;
            list) echo ghostty ;;
        esac ;;
    mas)
        case "${1:-}" in
            list) echo "937984704 Amphetamine (5.3)" ;;
            account) echo "Error: Unexpected argument 'account'" >&2; exit 64 ;;
        esac ;;
    git)
        store="$HOME/.stubgit"
        if [[ "${1:-}" == config ]]; then
            mkdir -p "$store"
            if [[ "${3:-}" == --includes ]]; then set -- "$1" "$2" "${@:4}"; fi
            if [[ $# -ge 4 ]]; then echo "$4" > "$store/$3"
            else [[ -f "$store/$3" ]] && cat "$store/$3" || exit 1; fi
        elif [[ "${1:-}" == clone ]]; then
            [[ -t 0 ]] || cat >/dev/null    # like ssh, reads whatever stdin holds
            mkdir -p "$3/.git"
            echo "$2" > "$3/.git/origin"
            printf '#!/usr/bin/env bash\necho "fake setup ran: $*"\n' > "$3/setup.sh"
        elif [[ "${1:-}" == -C && "${3:-}" == remote ]]; then
            [[ -f "$2/.git/origin" ]] && cat "$2/.git/origin" || exit 2
        elif [[ "${1:-}" == -C && "${3:-}" == branch ]]; then
            echo main
        fi ;;
    defaults)
        [[ "${STUB_DEFAULTS_RC:-0}" == 0 ]] || exit 1
        [[ "${1:-}" == export ]] && echo "plist $2" > "$3" ;;
    openssl)
        [[ "${STUB_OPENSSL_RC:-0}" == 0 ]] || exit 1
        in=""; out=""
        while [[ $# -gt 0 ]]; do
            [[ "$1" == -in ]] && in="$2"
            [[ "$1" == -out ]] && out="$2"
            shift
        done
        cp "$in" "$out" ;;
    ssh-keygen)
        while [[ $# -gt 0 ]]; do
            if [[ "$1" == -f ]]; then echo key > "$2"; echo "ssh-ed25519 AAAA test" > "$2.pub"; fi
            shift
        done ;;
    ssh-agent) echo "SSH_AUTH_SOCK=$HOME/agent; export SSH_AUTH_SOCK;" ;;
    pgrep) exit 1 ;;
    launchctl) exit "${STUB_LAUNCHCTL_RC:-0}" ;;
    curl) [[ "${STUB_CURL_RC:-0}" == 0 ]] && echo true || exit 22 ;;
    code|cursor)
        case "${1:-}" in
            --list-extensions) echo test.extension ;;
            --install-extension) exit "${STUB_EXT_RC:-0}" ;;
        esac ;;
    ollama) [[ "${1:-}" == pull ]] && exit "${STUB_PULL_RC:-0}"; exit 0 ;;
    scutil) echo "Sample's Mac" ;;
    sw_vers) echo 15.0 ;;
    sysctl) echo 0 ;;
esac
exit 0
STUB
chmod +x "$T/stub"
STUB_NAMES="brew bun chflags claude code cursor curl defaults git killall launchctl mas npm
ollama open openssl osascript pgrep pkill scutil sleep softwareupdate ssh-add ssh-agent
ssh-keygen sudo sw_vers sysctl uv xattr xcode-select
bat btop deno eza fd ffmpeg fzf gh htop jq lazygit ncdu node pandoc rg starship stow tmux yq zoxide"
for n in $STUB_NAMES; do ln -s "$T/stub" "$T/stubs/$n"; done

# stubs_without name... : a second stub folder that lacks some commands
stubs_without() {
    local dir n x skip
    dir="$(mktemp -d "$T/stubs.XXXXXX")"
    for n in $STUB_NAMES; do
        skip=0
        for x in "$@"; do [[ "$n" == "$x" ]] && skip=1; done
        [[ $skip == 1 ]] || ln -s "$T/stub" "$dir/$n"
    done
    echo "$dir"
}

# --- Fixtures ----------------------------------------------------------------

new_repo() {
    local dir
    dir="$(mktemp -d "$T/repo.XXXXXX")" && [[ -d "$dir" ]] || return 1
    (cd "$SRC" && tar cf "$T/repo.tar" --exclude=.git --exclude=backups --exclude='audit_report_*' .)
    (cd "$dir" && tar xf "$T/repo.tar")
    echo "$dir"
}

new_home() {
    local h
    h="$(mktemp -d "$T/home.XXXXXX")" && [[ -d "$h" ]] || return 1
    mkdir -p "$h/Library/Preferences" "$h/Library/Application Support/Code/User" \
        "$h/Library/Application Support/Cursor/User" "$h/Library/Application Support/com.raycast.macos" \
        "$h/.claude/projects/p/memory" "$h/.claude/plugins" "$h/.ssh" \
        "$h/Desktop/DEV/sample repo/.git" \
        "$h/Library/Mobile Documents/com~apple~CloudDocs/@ BACKUPS & CONFIGURATIONS"
    echo "https://github.com/example/sample.git" > "$h/Desktop/DEV/sample repo/.git/origin"
    echo "SAMPLE=1" > "$h/Desktop/DEV/sample repo/.env"
    echo '{}' > "$h/.claude/settings.json"
    echo '{}' > "$h/.claude/plugins/installed_plugins.json"
    echo note > "$h/.claude/projects/p/memory/note.md"
    echo '{}' > "$h/Library/Application Support/Code/User/settings.json"
    echo '{}' > "$h/Library/Application Support/Cursor/User/settings.json"
    echo plist > "$h/Library/Preferences/com.raycast.macos.plist"
    echo '{}' > "$h/Library/Application Support/com.raycast.macos/config.json"
    echo key > "$h/.ssh/id_ed25519"
    echo pub > "$h/.ssh/id_ed25519.pub"
    echo old > "$h/.zshrc"
    echo "$h"
}

set_identity() {
    mkdir -p "$1/.stubgit"
    echo "Sample Person" > "$1/.stubgit/user.name"
    echo "sample@example.com" > "$1/.stubgit/user.email"
}

# run_in HOME STUBDIR STDIN_TEXT script args...  -> sets RC, OUT, LOG
run_in() {
    local h="$1" s="$2" input="$3"
    shift 3
    OUT="$(mktemp "$T/out.XXXXXX")"
    LOG="$(mktemp "$T/log.XXXXXX")"
    printf '%b' "$input" > "$T/stdin"
    env -i HOME="$h" PATH="$s:$T/safe" USER=sample TMPDIR="$T/tmp" STUB_LOG="$LOG" \
        STUB_BUNDLE_RC="${STUB_BUNDLE_RC:-0}" STUB_PULL_RC="${STUB_PULL_RC:-0}" \
        STUB_OPENSSL_RC="${STUB_OPENSSL_RC:-0}" STUB_LAUNCHCTL_RC="${STUB_LAUNCHCTL_RC:-0}" \
        STUB_CURL_RC="${STUB_CURL_RC:-0}" STUB_EXT_RC="${STUB_EXT_RC:-0}" \
        STUB_DEFAULTS_RC="${STUB_DEFAULTS_RC:-0}" \
        BREW_BIN="${BREW_BIN:-$T/none}" \
        /bin/bash "$@" < "$T/stdin" > "$OUT" 2>&1
    RC=$?
}

# Path, type, link target and contents of everything under a folder
tree_state() {
    "$PYTHON" -I - "$1" <<'PY'
import hashlib, os, sys
root = sys.argv[1]
for d, dirs, files in sorted(os.walk(root)):
    for n in sorted(dirs + files):
        p = os.path.join(d, n)
        if os.path.islink(p):
            v = "link " + os.readlink(p)
        elif os.path.isdir(p):
            v = "dir"
        else:
            v = hashlib.sha256(open(p, "rb").read()).hexdigest()
        print(os.path.relpath(p, root), v)
PY
}

PLIST=Library/LaunchAgents/com.user.ollama.plist

# --- Static checks -----------------------------------------------------------

section "static checks"
SCRIPTS=()
while IFS= read -r f; do SCRIPTS+=("$f"); done < <(find "$SRC" -name '*.sh' -not -path '*/.git/*' -not -path '*/backups/*' | sort)
for f in "${SCRIPTS[@]}"; do
    assert "bash 3.2 syntax: ${f#"$SRC"/}" /bin/bash -n "$f"
    [[ "$f" == */test-scripts.sh ]] && continue
    refute "bash 4 only syntax: ${f#"$SRC"/}" grep -nE '\$\{[A-Za-z_]+(\[[^]]*\])?(,,?|\^\^?)\}|declare -A|mapfile|readarray|&>>' "$f"
done
if [[ -n "$SHELLCHECK" ]]; then
    if "$SHELLCHECK" -S warning "${SCRIPTS[@]}"; then pass; else bad "shellcheck"; fi
else
    echo "  shellcheck not installed, skipped"
fi

section "this test script without a temporary folder"
mkdir -p "$T/nomktemp" "$T/canary"
printf '#!/bin/bash\nexit 1\n' > "$T/nomktemp/mktemp"
chmod +x "$T/nomktemp/mktemp"
echo keep > "$T/canary/keep"
RC=0
(cd "$T/canary" && env -i HOME="$T/canary" PATH="$T/nomktemp:$T/safe" /bin/bash "$SRC/tests/test-scripts.sh") \
    >/dev/null 2>&1 || RC=$?
assert "it stops when mktemp fails" test "$RC" != 0
assert "it leaves the folder it was started from" grep -qx keep "$T/canary/keep"

# --- backup.sh ---------------------------------------------------------------

section "backup.sh"
REPO="$(new_repo)"
H="$(new_home)"
run_in "$H" "$T/stubs" 'y\n' "$REPO/backup.sh"
assert "backup exits 0" test "$RC" = 0
BK="$(find "$REPO/backups" -mindepth 1 -maxdepth 1 -type d | head -1)"
assert "manifest written (computer name has an apostrophe)" test -s "$BK/manifest.json"
assert ".env under a folder with a space is in the archive" \
    bash -c "tar tzf '$BK/secrets/env_files.tar.gz.enc' | grep -q 'sample repo/.env'"
assert "no plain temporary archive left behind" test -z "$(ls -A "$T/tmp")"
assert "backup leaves config/ alone by default" \
    bash -c "diff -r '$SRC/config' '$REPO/config'"
refute "backup no longer calls config/ safe to commit" has "safe to commit"
RX="$(new_repo)"
echo '{"env":{"MINE":"1"}}' > "$H/.claude/settings.json"
echo "https://user:tok-SECRET@github.com/example/sample.git" > "$H/Desktop/DEV/sample repo/.git/origin"
run_in "$H" "$T/stubs" 'n\n' "$RX/backup.sh" --export-config
assert "--export-config copies into config/" grep -q MINE "$RX/config/claude/settings.json"
assert "--export-config says to read the diff" has "git diff -- config/"
refute "no token in the repo list" grep -r tok-SECRET "$RX"/backups/*/project-data
assert "address is kept without the token" grep -rq '|https://github.com/example/sample.git|' "$RX"/backups/*/project-data
assert ".env paths are relative to HOME" \
    bash -c "tar tzf '$BK/secrets/env_files.tar.gz.enc' | grep -qx 'Desktop/DEV/sample repo/.env'"
R6="$(new_repo)"
run_in "$H" "$T/stubs" '' "$R6/audit.sh"
for _ in 1 2 3 4 5 6 7 8 9 10; do has "Report saved to" && break; /bin/sleep 0.5; done
assert "audit report written" bash -c "grep -q github.com/example/sample.git '$R6'/audit_report_*"
refute "no token on screen or in the audit report" grep -r tok-SECRET "$OUT" "$R6"/audit_report_*
echo '{}' > "$H/.claude/settings.json"
echo "https://github.com/example/sample.git" > "$H/Desktop/DEV/sample repo/.git/origin"
run_in "$H" "$T/stubs" '' "$REPO/backup.sh" --skip-secret
assert "backup rejects an unknown option" test "$RC" = 2
R2="$(new_repo)"
STUB_OPENSSL_RC=1 run_in "$H" "$T/stubs" 'y\n' "$R2/backup.sh"
refute "failed encryption is not reported as success" has "Encrypted .env files"
assert "failed encryption gives a non-zero exit" test "$RC" != 0
assert "failed encryption leaves no plain archive" test -z "$(ls -A "$T/tmp")"
R2="$(new_repo)"
run_in "$H" "$T/stubs" '' "$R2/backup.sh"
assert "backup with no answer on stdin still finishes" has "Backup Complete"

H4="$(new_home)"
rm -rf "$H4/Desktop/DEV"
run_in "$H4" "$T/stubs" 'n\n' "$(new_repo)/backup.sh"
assert "no project folder is warned about" has "NOT saved: ~/Desktop/DEV does not exist"
assert "the warning is repeated in the summary" has "No repository list and no .env files were saved"
H4="$(new_home)"
rm -rf "$H4/Desktop/DEV/sample repo/.git"
echo "LOCAL=1" > "$H4/Desktop/DEV/sample repo/.env.local"
mv "$H4/Desktop/DEV" "$H4/projects"
ln -s "$H4/projects" "$H4/Desktop/DEV"
R5="$(new_repo)"
run_in "$H4" "$T/stubs" 'n\n' "$R5/backup.sh"
assert "a folder with no repository is warned about" has "No Git repository directly in ~/Desktop/DEV"
assert ".env.local is taken, through a linked DEV folder" \
    bash -c "tar tzf '$R5'/backups/*/secrets/env_files.tar.gz.enc | grep -qx 'Desktop/DEV/sample repo/.env.local'"
run_in "$H4" "$T/stubs" '' "$R5/restore.sh" --help
assert "restore --help prints usage" has "Usage: ./restore.sh"
assert "restore --help exits 0" test "$RC" = 0

# --- setup.sh, dry run -------------------------------------------------------

section "setup.sh --dry-run"
HD="$(new_home)"
for variant in with-brew bare; do
    if [[ $variant == bare ]]; then S="$(stubs_without brew bun claude mas uv ollama)"; else S="$T/stubs"; fi
    before_home="$(tree_state "$HD")"
    before_repo="$(tree_state "$REPO")"
    run_in "$HD" "$S" '' "$REPO/setup.sh" --dry-run
    assert "dry run exits 0 ($variant)" test "$RC" = 0
    refute "dry run does not say .zshrc was replaced ($variant)" has "is now a file in this Git clone"
    for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do
        assert "dry run reaches phase $n ($variant)" has "[Phase $n/18]"
    done
    assert "dry run leaves HOME alone ($variant)" test "$before_home" = "$(tree_state "$HD")"
    assert "dry run leaves the repo alone ($variant)" test "$before_repo" = "$(tree_state "$REPO")"
    refute "dry run calls only read-only commands ($variant)" \
        grep -qvE '^(xcode-select -p|mas list)$' "$LOG"
    refute "no shell errors in dry run ($variant)" grep -qE 'unbound variable|command not found' "$OUT"
done
for bad_flag in --dryrun --dry_run -n; do
    before_home="$(tree_state "$HD")"
    run_in "$HD" "$T/stubs" '' "$REPO/setup.sh" "$bad_flag"
    assert "unknown option $bad_flag is refused" test "$RC" = 2
    assert "unknown option $bad_flag changes nothing" test "$before_home" = "$(tree_state "$HD")"
done
run_in "$HD" "$T/stubs" '' "$REPO/setup.sh" --dry-run --ollama-lan
assert "--ollama-lan warns" has "other devices on your network"

# --- setup.sh, fake real run -------------------------------------------------

section "setup.sh, fake real run"
HR="$(new_home)"
set_identity "$HR"
# two repos that are not on disk yet, so phase 15 has to clone both
printf '%s\n' "extra|https://github.com/example/extra.git|main" \
    "last|https://github.com/example/last.git|main" >> "$BK/project-data/git_repos.txt"
run_in "$HR" "$T/stubs" '\n' "$REPO/setup.sh"
assert "real run exits 0" test "$RC" = 0
for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do
    assert "real run reaches phase $n" has "[Phase $n/18]"
done
assert "phase 15 clones every listed repo" test -d "$HR/Desktop/DEV/extra/.git" -a -d "$HR/Desktop/DEV/last/.git"
assert "brew bundle runs" called '^brew bundle '
refute "brew bundle gets no --no-lock" called '--no-lock'
assert "packages reported installed" has "Brewfile packages installed"
assert "App Store apps are counted" has "1 App Store apps installed"
assert "final banner says complete" has "Mac Setup Complete!"
assert "the .zshrc warning is printed" has "is now a file in this Git clone"
assert "empty manual app list is fine" has "All manual apps present"
refute "no shell errors in real run" grep -qE 'unbound variable|command not found|bad substitution' "$OUT"
assert "LaunchAgent listens on this Mac only" grep -qF '<string>127.0.0.1:11434</string>' "$HR/$PLIST"
refute "LaunchAgent is not open to the network" grep -qF '0.0.0.0' "$HR/$PLIST"
assert "Keep current config keeps the name" grep -qx "Sample Person" "$HR/.stubgit/user.name"
assert "old .zshrc kept as .bak" grep -qx old "$HR/.zshrc.bak"
assert "all tools found" has "29 passed, 0 failed"
assert "iCloud mirror written" test -f "$HR/Library/Mobile Documents/com~apple~CloudDocs/@ BACKUPS & CONFIGURATIONS/mac-setup-mirror/zshrc"
refute "no placeholder in the iCloud note" grep -rq YOUR_USERNAME "$HR/Library/Mobile Documents"
assert "temporary files removed" test -z "$(ls -A "$T/tmp")"

section "setup.sh, second run"
printf '%s\n' '<string>0.0.0.0:11434</string>' > "$HR/$PLIST"
run_in "$HR" "$T/stubs" '\n' "$REPO/setup.sh" --skip-restore
assert "second run exits 0" test "$RC" = 0
assert "an old open LaunchAgent is pointed out" has "other devices on your network"

section "setup.sh, run again over my own changes"
assert "macOS settings saved before the first write" bash -c "ls '$HR'/before-setup-*/com.apple.dock.plist"
assert "settings are exported once across two runs" test "$(ls -d "$HR"/before-setup-* | wc -l | tr -d ' ')" = 1
echo nano > "$HR/.stubgit/core.editor"
echo "newer work" > "$HR/.claude/projects/p/memory/note.md"
mkdir -p "$HR/dotfiles"
echo mine > "$HR/dotfiles/ghostty"
rm "$HR/.zshrc" "$HR/.config/ghostty/config"
echo "rewritten by an installer" > "$HR/.zshrc"
ln -s "$HR/dotfiles/ghostty" "$HR/.config/ghostty/config"
run_in "$HR" "$T/stubs" '\n' "$REPO/setup.sh"
assert "third run exits 0" test "$RC" = 0
assert "the first .bak survives" grep -qx old "$HR/.zshrc.bak"
assert "the later file gets a dated .bak" bash -c "grep -qx 'rewritten by an installer' '$HR'/.zshrc.bak.*"
assert "the old link target is printed" has "was a link to $HR/dotfiles/ghostty"
assert "the old link target is noted" grep -qF "$HR/dotfiles/ghostty" "$HR/.config/ghostty/config.link.txt"
assert "my editor setting is kept" grep -qx nano "$HR/.stubgit/core.editor"
assert "my newer memory note is kept" grep -qx "newer work" "$HR/.claude/projects/p/memory/note.md"
assert "the kept note is counted" has "1 kept"
rm "$HR/.claude/projects/p/memory/note.md"
run_in "$HR" "$T/stubs" '\n' "$REPO/setup.sh"
assert "a missing memory note is restored" grep -qx note "$HR/.claude/projects/p/memory/note.md"
HX="$(new_home)"
set_identity "$HX"
STUB_DEFAULTS_RC=1 run_in "$HX" "$T/stubs" '\n' "$REPO/setup.sh" --skip-restore
refute "failed export: no setting is written" called '^defaults write'
assert "failed export is a failed step" test "$RC" != 0

section "setup.sh, choices"
HL="$(new_home)"
set_identity "$HL"
run_in "$HL" "$T/stubs" 'n\nNew Name\nnew@example.com\n' "$REPO/setup.sh" --skip-restore --ollama-lan
assert "--ollama-lan run exits 0" test "$RC" = 0
assert "--ollama-lan opens Ollama" grep -qF '<string>0.0.0.0:11434</string>' "$HL/$PLIST"
assert "--ollama-lan warns in a real run" has "other devices on your network"
assert "answering n replaces the name" grep -qx "New Name" "$HL/.stubgit/user.name"
HN="$(new_home)"
rm "$HN/.ssh/id_ed25519" "$HN/.ssh/id_ed25519.pub"
run_in "$HN" "$T/stubs" '' "$REPO/setup.sh" --skip-restore
assert "no Git identity and no input still reaches phase 18" has "[Phase 18/18]"
assert "a missing identity is reported as a failed step" test "$RC" != 0

HI="$(new_home)"
set_identity "$HI"
rm -rf "$HI/Library/Mobile Documents"
for flags in --dry-run --skip-restore; do
    run_in "$HI" "$T/stubs" '\n' "$REPO/setup.sh" "$flags"
    assert "no iCloud folder: exit 0 ($flags)" test "$RC" = 0
    assert "no iCloud folder: said to be skipped ($flags)" has "No iCloud backup folder"
    refute "no iCloud folder: no sync claimed ($flags)" has "Would sync configs"
done

section "setup.sh, manual app list"
R3="$(new_repo)"
sed -i.orig 's/^MANUAL_APPS=($/MANUAL_APPS=( "No Such App"/' "$R3/setup.sh"
H3="$(new_home)"
set_identity "$H3"
run_in "$H3" "$T/stubs" '\n' "$R3/setup.sh" --skip-restore
assert "a listed app that is missing is shown" has "1 apps require manual installation"
assert "run goes on after it" has "[Phase 18/18]"

section "setup.sh, failures"
expect_failure() {
    assert "$1: exit is not 0" test "$RC" != 0
    refute "$1: no Complete banner" has "Mac Setup Complete!"
    assert "$1: run still reaches phase 18" has "[Phase 18/18]"
}
HF="$(new_home)"
set_identity "$HF"
STUB_BUNDLE_RC=1 run_in "$HF" "$T/stubs" '\n' "$REPO/setup.sh" --skip-restore
refute "failed brew bundle is not reported as installed" has "Brewfile packages installed"
expect_failure "brew bundle fails"
STUB_PULL_RC=1 run_in "$HF" "$T/stubs" '\n' "$REPO/setup.sh" --skip-restore
refute "failed model pull is not reported as pulled" has "Ollama models pulled"
expect_failure "model pull fails"
HF="$(new_home)"
set_identity "$HF"
STUB_LAUNCHCTL_RC=1 run_in "$HF" "$T/stubs" '\n' "$REPO/setup.sh" --skip-restore
refute "failed launchctl is not reported as loaded" has "installed and loaded"
expect_failure "launchctl fails"
STUB_EXT_RC=1 run_in "$(new_home)" "$T/stubs" '\n\n' "$REPO/setup.sh"
refute "failed extensions are not reported as restored" has "Editor settings restored"

HT="$(new_home)"
set_identity "$HT"
run_in "$HT" "$(stubs_without jq)" '\n' "$REPO/setup.sh" --skip-restore
assert "the missing tool is counted" has "28 passed, 1 failed"
assert "the missing tool is a failed step" has "- 1 tools not found in PATH"
expect_failure "a tool is missing"
run_in "$HT" "$(stubs_without mas)" '\n' "$REPO/setup.sh" --skip-restore
assert "missing mas is a failed step" has "- mas CLI not installed"
expect_failure "mas is missing"
R7="$(new_repo)"
chmod -x "$R7/scripts/pull_models.sh"
H7="$(new_home)"
set_identity "$H7"
run_in "$H7" "$T/stubs" '\n' "$R7/setup.sh" --skip-restore
expect_failure "a helper script cannot be run"

section "git_config.sh, real git with an included file"
if [[ -n "$GIT_REAL" ]] && "$GIT_REAL" --version >/dev/null 2>&1; then
    S="$(stubs_without git)"
    ln -s "$GIT_REAL" "$S/git"
    HG="$(new_home)"
    printf '[include]\n\tpath = ~/.gitconfig.local\n' > "$HG/.gitconfig"
    printf '[user]\n\tname = Included Name\n\temail = inc@example.com\n[core]\n\teditor = vim\n[pull]\n\trebase = false\n' \
        > "$HG/.gitconfig.local"
    run_in "$HG" "$S" '\n' "$REPO/scripts/git_config.sh"
    assert "included identity is seen" has "Git already configured as: Included Name"
    assert "included editor is kept" test "$(HOME="$HG" "$GIT_REAL" config --global --includes core.editor)" = vim
    assert "included pull.rebase is kept" test "$(HOME="$HG" "$GIT_REAL" config --global --includes pull.rebase)" = false
else
    echo "  git not installed, skipped"
fi

section "setup.sh, nothing installed yet"
S="$(stubs_without brew bun claude uv ollama)"
if grep -q 'BREW_BIN' "$REPO/setup.sh"; then
    mkdir -p "$T/newbrew"
    ln -s "$T/stub" "$T/newbrew/brew"
    HB="$(new_home)"
    set_identity "$HB"
    BREW_BIN="$T/newbrew/brew" run_in "$HB" "$S" '\n' "$REPO/setup.sh" --skip-restore
    assert "installs Homebrew" has "Homebrew installed"
    assert "installs Claude Code" called '^npm install -g @anthropic-ai/claude-code'
    assert "installs uv and Bun" called 'curl .*bun\.sh'
    assert "reaches phase 18" has "[Phase 18/18]"
    STUB_CURL_RC=1 run_in "$(new_home)" "$S" '' "$REPO/setup.sh" --skip-restore
    assert "failed Homebrew download stops the run" test "$RC" != 0
    refute "failed Homebrew download is not reported as installed" has "Homebrew installed"
else
    bad "setup.sh has no BREW_BIN, so a run without Homebrew cannot be tested safely"
fi

# --- restore.sh --------------------------------------------------------------

section "restore.sh"
printf '%s\n' "second|https://github.com/example/second.git|main" \
    "third|https://github.com/example/third.git|main" >> "$BK/project-data/git_repos.txt"
"$PYTHON" -I - "$BK" <<'PY'
import hashlib, json, os, sys
b = sys.argv[1]
m = json.load(open(os.path.join(b, "manifest.json")))
data = open(os.path.join(b, "project-data/git_repos.txt"), "rb").read()
m["files"]["project-data/git_repos.txt"] = {"size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
json.dump(m, open(os.path.join(b, "manifest.json"), "w"))
PY
rm "$H/Desktop/DEV/sample repo/.env"
run_in "$H" "$T/stubs" 'y\ny\ny\ny\ny\n' "$REPO/restore.sh" "$BK"
assert "restore exits 0" test "$RC" = 0
assert "an existing repo does not stop the restore" has "Restore Complete!"
assert "every listed repo is cloned" test -d "$H/Desktop/DEV/second/.git" -a -d "$H/Desktop/DEV/third/.git"
assert ".env restored" grep -qx "SAMPLE=1" "$H/Desktop/DEV/sample repo/.env"
assert "no plain temporary archive after restore" test -z "$(ls -A "$T/tmp")"
assert "current ~/.ssh is copied before unpacking" bash -c "grep -qx key '$H'/.ssh.before-restore-*/id_ed25519"
assert "the copy is mode 700" test "$(stat -f %Lp "$H"/.ssh.before-restore-*)" = 700
echo "SAMPLE=newer" > "$H/Desktop/DEV/sample repo/.env"
run_in "$H" "$T/stubs" 'y\ny\n' "$REPO/restore.sh" "$BK"
assert "an existing .env is kept" grep -qx "SAMPLE=newer" "$H/Desktop/DEV/sample repo/.env"
assert "the kept .env is listed" has "Kept the file already there: ~/Desktop/DEV/sample repo/.env"
HB2="$(new_home)"
rm "$HB2/Desktop/DEV/sample repo/.env"
run_in "$HB2" "$T/stubs" 'y\ny\ny\ny\ny\ny\n' "$REPO/restore.sh" "$BK"
assert ".env lands in another account's home" grep -qx "SAMPLE=1" "$HB2/Desktop/DEV/sample repo/.env"
# a backup made before this change holds the old account's whole path
OLD="$(new_repo)/oldbackup"
mkdir -p "$OLD/secrets" "$T/oldfs/Users/before/Desktop/DEV/app"
echo "OLD=1" > "$T/oldfs/Users/before/Desktop/DEV/app/.env"
(cd "$T/oldfs" && tar czf "$OLD/secrets/env_files.tar.gz.enc" Users/before/Desktop/DEV/app/.env)
run_in "$HB2" "$T/stubs" '' "$REPO/restore.sh" "$OLD"
assert "old-format backup restores into this home" grep -qx "OLD=1" "$HB2/Desktop/DEV/app/.env"
assert "no unpacked copy left behind" test -z "$(ls -A "$T/tmp")"
STUB_OPENSSL_RC=1 run_in "$H" "$T/stubs" 'y\n' "$REPO/restore.sh" "$BK"
assert "wrong passphrase gives a non-zero exit" test "$RC" != 0
refute "wrong passphrase gives no Complete banner" has "Restore Complete!"
echo changed >> "$BK/claude/settings.json"
run_in "$H" "$T/stubs" 'n\n' "$REPO/restore.sh" "$BK"
assert "a changed file stops the restore" test "$RC" != 0
run_in "$H" "$T/stubs" 'y\n' "$REPO/restore.sh" "$BK"
assert "answering y continues past the check" has "6. Restoring Secrets"

# --- Other scripts -----------------------------------------------------------

section "audit.sh"
# audit.sh writes through "tee", which can still be writing when the script has ended
wait_report() {
    local _
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        has "Report saved to" && return
        /bin/sleep 0.5
    done
}
HA="$(new_home)"
for variant in with-brew bare; do
    if [[ $variant == bare ]]; then S="$(stubs_without brew mas)"; else S="$T/stubs"; fi
    R4="$(new_repo)"
    run_in "$HA" "$S" '' "$R4/audit.sh"
    wait_report
    assert "audit exits 0 ($variant)" test "$RC" = 0
    assert "audit reaches the summary ($variant)" has "Report saved to"
done
R4="$(new_repo)"
grep -v '^mas ' "$R4/Brewfile" > "$R4/Brewfile.new" && mv "$R4/Brewfile.new" "$R4/Brewfile"
run_in "$HA" "$T/stubs" '' "$R4/audit.sh"
wait_report
assert "audit works with no App Store lines" has "Report saved to"

section "tests/verify.sh"
run_in "$HR" "$T/stubs" '' "$REPO/tests/verify.sh"
assert "verify reaches its summary" has "passed"

section "bootstrap.sh"
HS="$(new_home)"
before_home="$(tree_state "$HS")"
run_in "$HS" "$T/stubs" '' "$REPO/bootstrap.sh" --dry-run
assert "bootstrap dry run exits 0" test "$RC" = 0
assert "bootstrap dry run changes nothing" test "$before_home" = "$(tree_state "$HS")"
refute "bootstrap dry run calls nothing" test -s "$LOG"
for flags in --help -h "--skip-restore --help" "--dry-run --help"; do
    # shellcheck disable=SC2086
    run_in "$HS" "$T/stubs" '' "$REPO/bootstrap.sh" $flags
    assert "bootstrap $flags prints usage" has "Usage: bootstrap.sh"
    refute "bootstrap $flags calls nothing" test -s "$LOG"
    assert "bootstrap $flags changes nothing" test "$before_home" = "$(tree_state "$HS")"
done
run_in "$HS" "$T/stubs" '' "$REPO/bootstrap.sh" --dryrun
assert "bootstrap refuses an unknown option" test "$RC" = 2
run_in "$HS" "$T/stubs" '' "$REPO/bootstrap.sh" --skip-restore
assert "bootstrap exits 0" test "$RC" = 0
assert "bootstrap clones the public repo" called '^git clone https://github.com/parsamivehchi/mac-dev-setup.git '
assert "bootstrap passes options to setup" has "fake setup ran: --skip-restore"

section "gitignore helpers"
mkdir -p "$T/proj/.git"
run_in "$HS" "$T/stubs" '' "$REPO/scripts/install-gitignore-xattr.sh" "$T/proj"
assert "helper exits 0" test "$RC" = 0
assert "helper writes .gitignore" test -f "$T/proj/.gitignore"

echo ""
echo "$PASS passed, $FAILED failed"
[[ "$FAILED" == 0 ]]
