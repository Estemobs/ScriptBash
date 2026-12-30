#!/bin/bash

# Sauvegarde chiffrée : listes de paquets, réglages et fichiers personnels.
# Restauration : voir README.md.
set -Eeuo pipefail
umask 077  # The working folder holds private keys in clear text

# Dossiers et fichiers cachés de chaque utilisateur à sauvegarder ; les autres sont ignorés
HIDDEN=(
    .config .ssh .gnupg .themes .icons .local/bin .local/share
    .bashrc .bash_aliases .bash_profile .profile .zshrc .gitconfig
)
# Ignorés partout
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
    echo "ERREUR ligne $1 : sauvegarde interrompue, elle n'est PAS terminée." >&2
    rm -f "$ARCHIVE"  # Incomplete or unreadable
    [ ! -d "$BACKUP_DIR" ] || echo "Dossier de travail conservé, non chiffré : $BACKUP_DIR" >&2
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
        log "$tool non installé, étape ignorée."
    elif as_user bash -lc '"$@"' _ "$@" > "$BACKUP_DIR/$file"; then
        log "$file enregistré."
    else
        # An empty file would erase the current settings when restored
        [ -s "$BACKUP_DIR/$file" ] || rm -f "$BACKUP_DIR/$file"
        log "ATTENTION : $file absent ou incomplet ($tool a échoué ou n'a rien à enregistrer)."
    fi
}

for tool in rsync gpg tar; do
    command -v "$tool" > /dev/null || { echo "$tool est nécessaire." >&2; exit 1; }
done

# Demander à l'utilisateur s'il veut vider les corbeilles
read -r -p "Voulez-vous vider toutes les corbeilles avant de commencer la sauvegarde ? (oui/non) " empty_trash
read -r -s -p "Phrase de passe de l'archive (indispensable pour restaurer) : " passphrase; echo
read -r -s -p "Confirmer la phrase de passe : " confirmation; echo
if [ -z "$passphrase" ] || [ "$passphrase" != "$confirmation" ]; then
    echo "Phrase de passe vide ou différente, rien n'a été fait." >&2
    exit 1
fi

mkdir "$BACKUP_DIR"

if [[ "$empty_trash" == "oui" ]]; then
    log "Vidage des corbeilles..."
    rm -rf "$USER_HOME"/.local/share/Trash/*
    sudo sh -c 'rm -rf /root/.local/share/Trash/*'
fi

log "Sauvegarde des listes de paquets et des réglages..."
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

log "Sauvegarde des fichiers personnels..."
filters=()
for name in "${EXCLUDED[@]}"; do filters+=("--exclude=$name"); done
for name in "${HIDDEN[@]}"; do filters+=("--include=/*/$name"); done
# Open .local only to reach the subfolders listed above
filters+=(--include=/*/.local/ '--exclude=/*/.local/*' '--exclude=/*/.*')
code=0
rsync -a --no-D "${filters[@]}" /home/* "$BACKUP_DIR/home/" || code=$?
# 24: files deleted during the copy, harmless
if [ "$code" -ne 0 ] && [ "$code" -ne 24 ]; then
    log "La copie des fichiers personnels a échoué (rsync, code $code)."
    on_error "$LINENO"
fi

log "Création de l'archive chiffrée..."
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
    echo "ATTENTION : copie non chiffrée à supprimer à la main : $BACKUP_DIR" >&2
fi
echo "Sauvegarde terminée et vérifiée : $ARCHIVE"
