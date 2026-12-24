# Move a Mac

## On the old Mac

```bash
cd ~/mac-dev-setup
./audit.sh     # compare this Mac with the Brewfile and write a report
./backup.sh    # export configs and data, encrypt secrets (asks for a passphrase)
git diff       # read this before committing
```

`backup.sh` also copies your Claude Code settings and plugin list, and your VS Code and Cursor settings and extension lists, into `config/`. In a public fork, check those files for tokens, names and paths before you commit and push.

It collects files named `.env` under `~/Desktop/DEV`, asks before taking SSH keys, and lists the Git repositories in `~/Desktop/DEV`. Both secret archives are encrypted with AES-256.

Move the `backups/` folder to the new Mac by AirDrop or a drive. It is ignored by Git. Keep it out of any repository.

## On the new Mac

```bash
git clone <your repo> ~/mac-dev-setup
cd ~/mac-dev-setup                   # copy the backups/ folder here
./setup.sh --dry-run
./setup.sh
./restore.sh backups/<timestamp>
./tests/verify.sh
```

`restore.sh` checks the SHA-256 manifest first. **It writes `.env` files back to their original paths and overwrites what is there.** It asks before touching a `~/.ssh` that already has files. If a step fails, it says so at the end and exits with an error.

Then walk through [the manual checklist](../tests/checklist.md). Export Raycast, Rectangle and Stats settings from each app; the scripts cannot do all of that.
