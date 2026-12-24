#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Bootstrap — One-liner entry point for fresh Mac setup
#
# Usage (public repo):
#   curl -fsSL https://raw.githubusercontent.com/parsamivehchi/mac-dev-setup/main/bootstrap.sh | bash
#
# Usage (private repo):
#   1. Install Xcode CLI tools: xcode-select --install
#   2. Install Homebrew: /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
#   3. eval "$(/opt/homebrew/bin/brew shellenv)"
#   4. brew install gh git
#   5. gh auth login
#   6. gh repo clone parsamivehchi/mac-dev-setup ~/mac-dev-setup
#   7. cd ~/mac-dev-setup && ./setup.sh
# ============================================================================

# A fork sets REPO_SLUG=owner/name (or edits this line)
REPO_SLUG="${REPO_SLUG:-parsamivehchi/mac-dev-setup}"
REPO_URL="https://github.com/${REPO_SLUG}.git"
BREW_BIN="${BREW_BIN:-/opt/homebrew/bin/brew}"
INSTALL_DIR="$HOME/mac-dev-setup"

# Help must never start an install, wherever it stands among the options
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            echo "Usage: bootstrap.sh [--dry-run] [--skip-restore] [--ollama-lan]"
            echo "Installs the command line tools, Homebrew and Git if missing, clones"
            echo "$REPO_URL to $INSTALL_DIR and runs setup.sh with the same options."
            exit 0
            ;;
    esac
done

# A dry run must not install or clone anything, so it stops here unless the repo
# is already on this Mac (then setup.sh does its own dry run)
for arg in "$@"; do
    case "$arg" in
        --dry-run)
            if [[ -f "$INSTALL_DIR/setup.sh" ]]; then
                exec bash "$INSTALL_DIR/setup.sh" "$@"
            fi
            echo "Dry run: would install the command line tools, Homebrew and Git if missing,"
            echo "clone $REPO_URL to $INSTALL_DIR and run setup.sh."
            exit 0
            ;;
        --skip-restore|--ollama-lan) ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

echo ""
echo "================================================"
echo "  Mac Development Environment Bootstrap"
echo "================================================"
echo ""

# --- Step 1: Xcode CLI Tools ------------------------------------------------
echo "[1/4] Checking Xcode CLI tools..."
if xcode-select -p &>/dev/null; then
    echo "  Already installed."
else
    echo "  Installing Xcode CLI tools (a dialog may appear)..."
    xcode-select --install 2>/dev/null || true
    echo "  Waiting for installation to complete..."
    until xcode-select -p &>/dev/null; do
        sleep 5
    done
    echo "  Installed."
fi

# --- Step 2: Homebrew --------------------------------------------------------
echo "[2/4] Checking Homebrew..."
if command -v brew &>/dev/null; then
    echo "  Already installed."
else
    echo "  Installing Homebrew..."
    # Assigned first: a failed download stops here instead of running nothing
    installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # "curl | bash" uses stdin for this script, so questions are read from the terminal
    if [[ ! -t 0 ]] && (: </dev/tty) 2>/dev/null; then
        /bin/bash -c "$installer" </dev/tty
    else
        /bin/bash -c "$installer"
    fi
    if [[ -x "$BREW_BIN" ]]; then
        eval "$("$BREW_BIN" shellenv)"
    fi
    if ! command -v brew &>/dev/null; then
        echo "  Homebrew was not installed." >&2
        exit 1
    fi
    echo "  Installed."
fi

# --- Step 3: Git (via Homebrew) ----------------------------------------------
echo "[3/4] Checking Git..."
if command -v git &>/dev/null; then
    echo "  Already installed."
else
    echo "  Installing Git via Homebrew..."
    brew install git
    echo "  Installed."
fi

# --- Step 4: Clone & Run ----------------------------------------------------
echo "[4/4] Cloning setup repo..."
if [[ -d "$INSTALL_DIR/.git" ]]; then
    echo "  Repo already exists at $INSTALL_DIR"
    echo "  Pulling latest changes..."
    git -C "$INSTALL_DIR" pull --ff-only 2>/dev/null || echo "  (pull skipped — may need auth)"
else
    mkdir -p "$(dirname "$INSTALL_DIR")"
    if git clone "$REPO_URL" "$INSTALL_DIR" 2>/dev/null; then
        echo "  Cloned to $INSTALL_DIR"
    else
        echo ""
        echo "  Clone failed — repo may be private."
        echo "  Run these commands manually:"
        echo ""
        echo "    brew install gh"
        echo "    gh auth login"
        echo "    gh repo clone $REPO_SLUG $INSTALL_DIR"
        echo "    cd $INSTALL_DIR && ./setup.sh"
        echo ""
        exit 1
    fi
fi

echo ""
echo "Starting setup..."
echo ""
cd "$INSTALL_DIR"
chmod +x setup.sh
if [[ ! -t 0 ]] && (: </dev/tty) 2>/dev/null; then
    exec ./setup.sh "$@" </dev/tty
fi
exec ./setup.sh "$@"
