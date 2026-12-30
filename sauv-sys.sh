#!/bin/bash

# Encrypted backup: package lists, settings and personal files.
# Restore: see README.md.
set -Eeuo pipefail
umask 077  # The working folder holds private keys in clear text

# Hidden folders and files of each user to save; the others are skipped
HIDDEN=(
    .config .ssh .gnupg .themes .icons .local/bin .local/share
    .bashrc .bash_aliases .bash_profile .profile .zshrc .gitconfig
)
# Skipped everywhere
EXCLUDED=(ScriptBash '/*/backup_[0-9][0-9][0-9][0-9]-*' Games Cache 'Code Cache' GPUCache CacheStorage .venv
    '/*/.local/share/Trash' 'steamapps/common')  # Installed Steam games can be downloaded again

REAL_USER=${SUDO_USER:-$(id -un)}
USER_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
BACKUP_DIR="$USER_HOME/backup_$(date +%Y-%m-%d_%H-%M-%S)"
ARCHIVE="$BACKUP_DIR.tar.gz.gpg"
LOG_FILE="$BACKUP_DIR/backup.log"

# Log function to capture the output
log() {
    echo "$(date) - $1" | tee -a "$LOG_FILE"
}

# Stop on the first error and keep the working folder
on_error() {
    echo "ERROR on line $1: backup interrupted, it is NOT finished." >&2
    rm -f "$ARCHIVE"  # Incomplete or unreadable
    [ ! -d "$BACKUP_DIR" ] || echo "Working folder kept, not encrypted: $BACKUP_DIR" >&2
    exit 1
}
trap 'on_error $LINENO' ERR

# Run a command as the user, even when the script runs with sudo
as_user() {
    if [ "$(id -un)" = "$REAL_USER" ]; then "$@"; else sudo -H -u "$REAL_USER" "$@"; fi
}

# save_list FILE COMMAND... : save the output of an optional tool
save_list() {
    local file=$1 tool=$2
    shift
    # Login shell: with sudo, tools installed in ~/.local/bin are not in PATH
    if ! as_user bash -lc 'command -v "$1"' _ "$tool" > /dev/null; then
        log "$tool is not installed, step skipped."
    elif as_user bash -lc '"$@"' _ "$@" > "$BACKUP_DIR/$file"; then
        log "$file saved."
    else
        # An empty file would erase the current settings when restored
        [ -s "$BACKUP_DIR/$file" ] || rm -f "$BACKUP_DIR/$file"
        log "WARNING: $file missing or incomplete ($tool failed or has nothing to save)."
    fi
}

for tool in rsync gpg tar; do
    command -v "$tool" > /dev/null || { echo "$tool is required." >&2; exit 1; }
done

# Ask the user whether to empty the trash folders
read -r -p "Empty all trash folders before starting the backup? (yes/no) " empty_trash
read -r -s -p "Archive passphrase (required to restore): " passphrase; echo
read -r -s -p "Confirm the passphrase: " confirmation; echo
if [ -z "$passphrase" ] || [ "$passphrase" != "$confirmation" ]; then
    echo "Passphrase empty or different, nothing was done." >&2
    exit 1
fi

mkdir "$BACKUP_DIR"

if [[ "$empty_trash" == "yes" || "$empty_trash" == "oui" ]]; then
    log "Emptying the trash folders..."
    rm -rf "$USER_HOME"/.local/share/Trash/*
    sudo sh -c 'rm -rf /root/.local/share/Trash/*'
fi

log "Saving the package lists and settings..."
save_list apt-packages.txt apt-mark showmanual
save_list flatpak-apps.txt flatpak list --app --columns=application
save_list snap-packages.txt snap list
save_list pip-packages.txt pip freeze
save_list npm-packages.txt npm list -g --depth=0
save_list gnome-settings.dconf dconf dump /org/gnome/
save_list crontab.txt crontab -l
# "|| true": crontab fails when root has no crontab
sudo crontab -l 2> /dev/null | cat > "$BACKUP_DIR/sudo-crontab.txt" || true
sudo cat /root/.bashrc 2> /dev/null | cat > "$BACKUP_DIR/root.bashrc" || true

log "Saving the personal files..."
filters=()
for name in "${EXCLUDED[@]}"; do filters+=("--exclude=$name"); done
for name in "${HIDDEN[@]}"; do filters+=("--include=/*/$name"); done
# Open .local only to reach the subfolders listed above
filters+=(--include=/*/.local/ '--exclude=/*/.local/*' '--exclude=/*/.*')
code=0
rsync -a --no-D "${filters[@]}" /home/* "$BACKUP_DIR/home/" || code=$?
# 24: files deleted during the copy, harmless
if [ "$code" -ne 0 ] && [ "$code" -ne 24 ]; then
    log "Copying the personal files failed (rsync, code $code)."
    on_error "$LINENO"
fi

log "Creating the encrypted archive..."
tar -C "$USER_HOME" -cz "$(basename "$BACKUP_DIR")" |
    gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 \
        --symmetric --cipher-algo AES256 --output "$ARCHIVE" 3< <(printf '%s' "$passphrase")

# Read the whole archive back before deleting anything
gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 \
    --decrypt "$ARCHIVE" 3< <(printf '%s' "$passphrase") | tar -tz > /dev/null

# From here the archive is good: a cleanup problem must not delete it
trap - ERR
set +e
[ "$(id -un)" = "$REAL_USER" ] || chown "$REAL_USER:" "$ARCHIVE"
chmod -R u+rwX "$BACKUP_DIR"  # Copied read-only folders cannot be deleted otherwise
if ! rm -rf "$BACKUP_DIR"; then
    echo "WARNING: unencrypted copy to delete by hand: $BACKUP_DIR" >&2
fi
echo "Backup finished and checked: $ARCHIVE"
