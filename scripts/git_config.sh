#!/usr/bin/env bash
set -euo pipefail

# Configure Git identity and generate SSH key if missing.

echo ""

INCOMPLETE=0

# --- Git identity -----------------------------------------------------------

current_name="$(git config --global --includes user.name 2>/dev/null || echo "")"
current_email="$(git config --global --includes user.email 2>/dev/null || echo "")"

if [[ -n "$current_name" && -n "$current_email" ]]; then
    echo "  Git already configured as: ${current_name} <${current_email}>"
    read -rp "  Keep current config? [Y/n] " keep || keep=""
    case "$keep" in
        [Nn]|[Nn][Oo])
            current_name=""
            current_email=""
            ;;
    esac
fi

if [[ -z "$current_name" ]]; then
    read -rp "  Your full name: " input_name || input_name=""
    if [[ -n "$input_name" ]]; then
        git config --global user.name "$input_name"
        echo -e "  \033[1;32m✓\033[0m user.name set to: ${input_name}"
    else
        echo -e "  \033[1;33m!\033[0m user.name left as it was (nothing entered)"
        INCOMPLETE=1
    fi
fi

if [[ -z "$current_email" ]]; then
    read -rp "  Your email (for Git commits): " input_email || input_email=""
    if [[ -n "$input_email" ]]; then
        git config --global user.email "$input_email"
        echo -e "  \033[1;32m✓\033[0m user.email set to: ${input_email}"
    else
        echo -e "  \033[1;33m!\033[0m user.email left as it was (nothing entered)"
        INCOMPLETE=1
    fi
fi

# --- Git defaults ------------------------------------------------------------

# Only where you have no value of your own
set_default() {
    local current
    if current="$(git config --global --includes "$1" 2>/dev/null)"; then
        echo -e "  \033[1;33m→\033[0m $1 is already '${current}', left as it is"
    else
        git config --global "$1" "$2"
        echo -e "  \033[1;32m✓\033[0m $1 set to '$2'"
    fi
}

set_default init.defaultBranch main
set_default pull.rebase true
set_default core.editor "code --wait"
set_default push.autoSetupRemote true

# --- SSH key -----------------------------------------------------------------

SSH_KEY="${HOME}/.ssh/id_ed25519"

if [[ -f "$SSH_KEY" ]]; then
    echo -e "  \033[1;33m→\033[0m SSH key already exists at ${SSH_KEY} (skipping)"
else
    echo "  Generating ed25519 SSH key..."
    mkdir -p "${HOME}/.ssh"
    chmod 700 "${HOME}/.ssh"

    email="$(git config --global --includes user.email 2>/dev/null || echo "")"
    ssh-keygen -t ed25519 -C "$email" -f "$SSH_KEY" -N ""

    # Start ssh-agent and add key
    eval "$(ssh-agent -s)" &>/dev/null
    ssh-add "$SSH_KEY" 2>/dev/null || echo "  Key not added to the SSH agent. Run: ssh-add $SSH_KEY"

    echo -e "  \033[1;32m✓\033[0m SSH key generated"
fi

# --- Print public key --------------------------------------------------------

echo ""
echo "  Your SSH public key:"
echo "  ─────────────────────────────────────────────"
cat "${SSH_KEY}.pub" 2>/dev/null || { echo "  No ${SSH_KEY}.pub file"; INCOMPLETE=1; }
echo "  ─────────────────────────────────────────────"
echo ""
echo "  Add it to GitHub: https://github.com/settings/ssh/new"
echo "  Then test with:   ssh -T git@github.com"
echo ""
exit "$INCOMPLETE"
