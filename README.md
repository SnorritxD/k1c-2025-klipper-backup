 <div align="center">

# 🖨️ Creality K1C (2025) Klipper GitHub Backup

**Back up your Klipper configuration to your own GitHub repository.**

One-click backups from Fluidd or Mainsail · Git version history · Creality OS support

![Platform](https://img.shields.io/badge/Platform-Creality%20K1C%202025-blue)
![Firmware](https://img.shields.io/badge/Firmware-Klipper-orange)
![Backup](https://img.shields.io/badge/Backup-GitHub-black?logo=github)
![Shell](https://img.shields.io/badge/Shell-BusyBox%20compatible-lightgrey)

</div>

---

## ✨ Features

* ☁️ **GitHub backups:** Push eligible Klipper configuration files to your own GitHub repository.
* 🕒 **Version history:** Record configuration changes in Git commits with timestamps.
* 🖲️ **One-click backup:** Run the `BACKUP_GITHUB` macro from Fluidd or Mainsail.
* 🔧 **Entware integration:** Attempts to install Git through `opkg` if Git is not available.
* 📁 **Persistent storage:** Uses `/usr/data/printer_data/config` for the Git repository and backup script.
* 🧹 **File exclusions:** Creates a `.gitignore` for selected logs, database files, backup files, and other generated files.
* ⚙️ **Interactive setup:** Prompts for your GitHub username, email, repository name, and Personal Access Token.

## 🎯 Compatibility and prerequisites

Designed for a rooted **Creality K1C (2025 model)** running Creality OS and Klipper, with configuration files stored at:

`/usr/data/printer_data/config`

Before installation, make sure you have:

1. **Root SSH access** to your printer.
2. **Entware support** if Git needs to be installed through `opkg`.
3. **The `gcode_shell_command` extension** installed and configured so Klipper can execute the backup script through the macro.
4. **A GitHub repository** for your backups. An empty repository is strongly recommended.
5. **A GitHub Personal Access Token (PAT)** with the permissions required to push to your repository.

The installer does not install `gcode_shell_command` for you.

## 🚀 Quick installation

Connect to your printer over SSH as `root` and run the following commands:

```sh
cd /usr/data/printer_data/config
wget --no-check-certificate https://raw.githubusercontent.com/SnorritxD/k1c-2025-klipper-backup/main/install.sh -O /tmp/install.sh

sed -i 's/\r$//' /tmp/install.sh

sh /tmp/install.sh
rm /tmp/install.sh
```

The installer prompts you for:

* GitHub username
* GitHub email address
* Repository name
* Personal Access Token (PAT)

The PAT is entered without displaying its characters; an asterisk (`*`) is shown for each character typed. The installer requires an interactive terminal for this step.

It then configures Git, creates `git_backup.sh`, writes `.gitignore`, attempts to add the macro to `printer.cfg`, and attempts an initial push to GitHub.

> **Important:** The initial push uses a normal `git push -u origin main`; it does not force-push or overwrite remote history. If the remote `main` branch already contains commits that are not in the local repository, Git may reject the push as a non-fast-forward update. An empty repository is strongly recommended.

## ⚙️ How it works

The installer configures the following files under `/usr/data/printer_data/config`:

| File            | Purpose                                                                                                         |
| --------------- | --------------------------------------------------------------------------------------------------------------- |
| `.gitignore`    | Excludes selected file patterns from Git staging.                                                               |
| `git_backup.sh` | Stages eligible changes, attempts a timestamped commit, and pushes `main` to GitHub.                            |
| `printer.cfg`   | Receives the `BACKUP_GITHUB` macro if the installer finds the file and does not find the macro already present. |
| `.git/`         | Stores the local Git repository, history, settings, and remote configuration.                                   |

The installer initializes a Git repository if `.git/` does not already exist. If a repository is already present, it reuses that local repository, removes any existing `origin` remote, and configures the remote selected during setup. It does not merge unrelated local and remote histories.

## 🧹 Files excluded from Git

The installer creates this `.gitignore`:

```gitignore
.git/
*.bkp
*.log
database.sqlite*
.DS_Store
printer-*.cfg
```

These patterns exclude matching files from ordinary Git staging when they are not already tracked. They do not automatically remove files that Git is already tracking.

## 🖲️ Usage

### Manual backup from Fluidd or Mainsail

1. Open Fluidd or Mainsail.
2. Find the `BACKUP_GITHUB` macro in the macro panel.
3. Run the macro.
4. Check the console output and your GitHub repository to confirm the result.

You can also enter this command in the Klipper console:

```text
BACKUP_GITHUB
```

The macro invokes:

`/usr/data/printer_data/config/git_backup.sh`

The backup script stages eligible changes, attempts to create a commit with a timestamp, and pushes the `main` branch to GitHub. A failed push results in an error message. If there are no new changes, Git may report that there is nothing to commit; the script still attempts the push.

## ⏱️ Optional: Back up after every print

You can add `BACKUP_GITHUB` to your existing `PRINT_END` macro.

For example, add the command at an appropriate point in your existing macro:

```ini
# Add this command inside your existing PRINT_END gcode:
BACKUP_GITHUB
```

Do not create a second `[gcode_macro PRINT_END]` section if one already exists. Make a local copy of your configuration before editing it.

## 🔄 Optional: Back up after Klipper starts

If you want to trigger a backup after Klipper starts, you can add this optional delayed G-code configuration:

```ini
[delayed_gcode backup_on_startup]
initial_duration: 10.0
gcode:
    BACKUP_GITHUB
```

This is an optional manual configuration, not something the installer adds automatically. It triggers after Klipper initializes the delayed G-code, not necessarily immediately after the printer receives power. Network availability and GitHub connectivity can affect whether the backup succeeds.

## 🔐 Security

**Protect your GitHub Personal Access Token.**

The installer stores the supplied GitHub credentials using Git's `credential-store` helper in:

`/usr/data/.git-credentials`

The file is assigned permission mode `600`, so access is restricted to its owner under normal Unix file-permission rules. **The credential-store file is plaintext; the token is not encrypted.** The Git remote itself uses a token-free HTTPS URL:

`https://github.com/USERNAME/REPOSITORY.git`

The token is therefore not embedded in the repository's `.git/config` remote URL.

* Use a dedicated token with only the permissions required for the backup repository.
* Never share your token in screenshots, logs, or public documentation.
* Restrict root and physical access to the printer and its configuration directory.
* Revoke and replace the token if it is exposed.
* Remember that deleting the local Git repository does not delete the credential file in `/usr/data`.

## ⚠️ Important limitations

* The installer requires `/usr/data/printer_data/config` to exist.
* Git installation through Entware is attempted only when Git is missing.
* The installer does not install the `gcode_shell_command` extension.
* If `printer.cfg` is missing, the macro must be configured manually.
* If `BACKUP_GITHUB` is already present, the installer does not add another copy.
* Existing Git repositories are reused; the installer does not automatically merge their history with the remote.
* The initial push is a normal, non-forced push. It can fail if the remote `main` branch contains unrelated or newer commits.
* The backup script stages eligible files in the configuration directory; it does not create a separate archive of the entire printer.
* A successful push does not independently verify that every desired file was backed up.

## 🧹 Clean up or reinstall

If you need to remove the local Git setup before reinstalling, the following commands remove the local repository metadata, backup script, and `.gitignore`:

```sh
cd /usr/data/printer_data/config
rm -rf .git git_backup.sh .gitignore
```

**Warning:** removing `.git` deletes the local Git history and remote configuration. It does not remove the macro from `printer.cfg`, delete your remote GitHub repository, or remove the saved credentials in `/usr/data/.git-credentials`. Back up any important local data before running these commands.

After cleanup, rerunning the installer initializes a new local Git repository and attempts a normal initial push. It will not force-overwrite the remote branch. If the remote `main` branch already contains commits that are not part of the new local history, the push can be rejected. Use an empty repository or resolve the histories separately before retrying.

## ⚖️ Disclaimer

This project is provided **"as is"**, without warranty of any kind, express or implied. Use it at your own risk. The author and contributors are not responsible for data loss, failed backups, exposed credentials, printer issues, or other damage resulting from use of this installer.

---

<div align="center">

**Made for the Creality K1C community** 🧡

</div>

## Source and licensing

This is a K1C (2025)-specific backup installer and helper maintained in this repository. It configures Git-based backups of the printer's Klipper configuration to a GitHub repository chosen by the user.

Original installer, helper-script and documentation files authored for this repository are licensed under the MIT License; see [LICENSE](LICENSE). This license applies only to original files in this repository. Git, Klipper, Creality firmware and GitHub are separate third-party projects or services; their names and use here do not imply endorsement or ownership.

