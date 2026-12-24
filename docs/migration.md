# Move a Mac

## On the old Mac

```bash
cd ~/mac-dev-setup
./audit.sh     # compare this Mac with the Brewfile and write a report
./backup.sh    # export configs and data, encrypt secrets (asks for a passphrase)
git diff       # read this before committing
```

`backup.sh` writes to `backups/` only. With `--export-config` it also copies your Claude Code settings and plugin list, and your VS Code and Cursor settings, keybindings and extension lists, into `config/`, in clear. Git tracks that folder. Read those files for tokens, names and paths before you commit, and never push them to a public fork unchecked.

It collects files named `.env` or `.env.*` under `~/Desktop/DEV`, asks before taking SSH keys, and lists the Git repositories directly inside `~/Desktop/DEV`. Projects kept anywhere else are not looked at: copy their `.env` files and unpushed work yourself. `backup.sh` warns when it finds no folder, repository or `.env` file. Both secret archives are encrypted with AES-256. A user name or token inside a repository address is left out of the list, so private repositories ask you to sign in on the new Mac.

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

`restore.sh` checks the SHA-256 manifest first. `.env` files go back to the same place under your home folder, even under another account name. A file already there is kept and listed. It asks before touching a `~/.ssh` that already has files, and copies that folder to `~/.ssh.before-restore-*` first. If a step fails, it says so at the end and exits with an error.

Setup makes a new SSH key, and its phase 15 clones the listed repositories before you can have added that key to GitHub, so SSH addresses fail there. To avoid this, run `./setup.sh --skip-restore`, add the key, check it with `ssh -T git@github.com`, then run `./restore.sh backups/<timestamp>`.

Then walk through [the manual checklist](../tests/checklist.md). Export Raycast, Rectangle and Stats settings from each app; the scripts cannot do all of that.
