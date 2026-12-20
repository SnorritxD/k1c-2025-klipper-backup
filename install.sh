#!/bin/sh

CONFIG_DIR="/usr/data/printer_data/config"

if [ ! -d "$CONFIG_DIR" ]; then
    echo "Error: Configuration directory $CONFIG_DIR not found!"
    exit 1
fi

cd "$CONFIG_DIR" || exit 1

export PATH="/opt/bin:/opt/sbin:/usr/bin:/bin:$PATH"
export HOME=/usr/data

echo "=========================================="
echo " Creality K1C (2025 Model) GitHub Backup Installer"
echo "=========================================="
echo ""

if ! command -v git >/dev/null 2>&1; then
    echo "[!] Git not found. Installing via opkg..."
    opkg update
    opkg install git git-http
    if ! command -v git >/dev/null 2>&1; then
        echo "Error: Failed to install Git. Please ensure Entware is enabled."
        exit 1
    fi
fi

printf "GitHub Username: "
IFS= read -r GH_USER

printf "GitHub Email Address: "
IFS= read -r GH_EMAIL

printf "GitHub Repository Name: "
IFS= read -r GH_REPO

printf "GitHub Personal Access Token (input hidden, * shown): "

if [ ! -t 0 ] || [ ! -t 1 ]; then
    echo "Error: Interactive terminal required."
    exit 1
fi

OLD_STTY=$(stty -g) || exit 1

restore_terminal() {
    stty "$OLD_STTY" 2>/dev/null || true
}

if ! stty -echo -icanon min 1 time 0; then
    echo "Error: Cannot configure terminal."
    exit 1
fi

GH_TOKEN=""
READ_STATUS=0

trap 'restore_terminal' 0
trap 'exit 1' HUP INT TERM

while :
do
    BYTE=$(dd bs=1 count=1 2>/dev/null </dev/tty | od -An -tu1 | tr -d ' ')

    [ -n "$BYTE" ] || {
        READ_STATUS=1
        break
    }

    case "$BYTE" in
        10|13)
            break
            ;;
        8|127)
            if [ -n "$GH_TOKEN" ]; then
                GH_TOKEN=${GH_TOKEN%?}
                printf '\b \b'
            fi
            ;;
        *)
            GH_TOKEN="${GH_TOKEN}$(printf '%b' "\\$(printf '%03o' "$BYTE")")"
            printf '*'
            ;;
    esac
done

restore_terminal
trap - 0 HUP INT TERM
printf '\n'

if [ "$READ_STATUS" -ne 0 ]; then
    echo "Error: Failed to read the PAT."
    exit 1
fi

if [ -z "$GH_USER" ] || [ -z "$GH_EMAIL" ] || [ -z "$GH_REPO" ] || [ -z "$GH_TOKEN" ]; then
    echo "Error: All fields are required."
    exit 1
fi

echo ""
echo "[1/5] Creating .gitignore..."
cat << 'EOF' > .gitignore
.git/
*.bkp
*.log
database.sqlite*
.DS_Store
printer-*.cfg
EOF

echo "[2/5] Creating backup script..."
cat << 'EOF' > git_backup.sh
#!/bin/sh
export PATH=/opt/bin:/opt/sbin:/usr/bin:/bin:$PATH
export HOME=/usr/data

cd /usr/data/printer_data/config || exit 1

git -c safe.directory=/usr/data/printer_data/config add .
git -c safe.directory=/usr/data/printer_data/config commit -m "Klipper backup $(date +'%Y-%m-%d %H:%M:%S')"

if git -c safe.directory=/usr/data/printer_data/config push origin main; then
    echo "Backup successfully pushed to GitHub!"
else
    echo "No changes to push or an error occurred while pushing."
    exit 1
fi
EOF

chmod +x git_backup.sh
sed -i 's/\r$//' git_backup.sh

echo "[3/5] Adding Klipper macro to printer.cfg..."
if [ -f "printer.cfg" ]; then
    if ! grep -q "BACKUP_GITHUB" printer.cfg; then
        MACRO_BLOCK='[gcode_macro BACKUP_GITHUB]
description: Backs up Klipper configuration to GitHub (Creality K1C 2025 Model)
gcode:
    RUN_SHELL_COMMAND CMD=git_backup_script

[gcode_shell_command git_backup_script]
command: sh /usr/data/printer_data/config/git_backup.sh
timeout: 30.0
verbose: True
'
        # Safely place the macro above the SAVE_CONFIG block using awk
        if grep -q "SAVE_CONFIG" printer.cfg; then
            awk -v block="$MACRO_BLOCK" '
                /#\*# <---------------------- SAVE_CONFIG ---------------------->/ { print block }
                { print }
            ' printer.cfg > printer.cfg.tmp && mv printer.cfg.tmp printer.cfg
            echo "Macro successfully inserted above SAVE_CONFIG in printer.cfg."
        else
            printf "\n%s\n" "$MACRO_BLOCK" >> printer.cfg
            echo "Macro successfully added to the end of printer.cfg."
        fi
    else
        echo "Macro is already present in printer.cfg."
    fi
else
    echo "Warning: printer.cfg not found. Please add the macro manually."
fi

echo "[4/5] Configuring Git repository..."

# Trust only the printer configuration directory.
git config --global --unset-all safe.directory '^\*$' 2>/dev/null || true
git config --global --add safe.directory /usr/data/printer_data/config

if [ ! -d ".git" ]; then
    git init
fi

git config user.name "$GH_USER"
git config user.email "$GH_EMAIL"

# Store GitHub credentials outside the repository.
if ! git credential-store --file="$HOME/.git-credentials" store <<EOF
protocol=https
host=github.com
username=$GH_USER
password=$GH_TOKEN

EOF
then
    echo "Error: Failed to store GitHub credentials."
    exit 1
fi

chmod 600 "$HOME/.git-credentials"
git config --global credential.helper "store --file=$HOME/.git-credentials"
unset GH_TOKEN

# Configure a token-free remote URL.
git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/${GH_USER}/${GH_REPO}.git"
git branch -M main

echo "[5/5] Running initial backup..."
git -c safe.directory=/usr/data/printer_data/config add .
git -c safe.directory=/usr/data/printer_data/config commit -m "Initial Creality K1C (2025 Model) auto-backup"

# Push without overwriting existing remote history.
if ! git -c safe.directory=/usr/data/printer_data/config push -u origin main; then
    echo "Error: Initial push failed. Check the GitHub repository and credentials."
    exit 1
fi

echo ""
echo "=========================================="
echo " Installation completed successfully!"
echo " Creality K1C (2025 Model) backup active."
echo " Note: Moonraker update manager was skipped"
echo " to prevent file-locking issues in Fluidd."
echo " Restart Klipper to activate the macro."
echo "=========================================="
