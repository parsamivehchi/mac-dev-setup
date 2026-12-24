# Contributing

Small pull requests are the easiest to review.

1. Run `./tests/test-scripts.sh` and `./setup.sh --dry-run`. The test uses stand-in commands and a temporary home folder, and runs shellcheck if you have it.
2. Test with the system Bash (`/bin/bash`): a new Mac has no newer one.
3. A second run must not lose anything: keep the user's files, Git settings and memory notes. (It does write the macOS settings again and may upgrade packages.)
4. A new change to the Mac goes into [What changes](docs/what-changes.md) and [Go back](docs/undo.md).
5. No tokens, names, email addresses or home folder paths in committed files. Never commit `backups/`.

Reporting a problem: give the macOS version, the Homebrew version and the phase number. Remove your name and email from any output you paste.
