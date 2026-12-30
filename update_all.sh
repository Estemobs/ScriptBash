#!/bin/bash

# Enable strict error handling
set -e  # Stop as soon as a command fails

# cron gives a short PATH, and dpkg needs the sbin folders
export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

# Log file path
LOG_FILE="/var/log/update_all.log"

# Log function to capture the output
log() {
    echo "$(date) - $1" | tee -a $LOG_FILE
}

log "Starting the update of all packages..."

# Update the APT packages (Debian packages)
log "Updating the APT packages..."
# One command per line: "set -e" ignores a failure in the middle of "a && b"
apt update
apt full-upgrade -y
apt autoremove -y  # Remove unneeded packages
log "APT packages updated."

# Update the Snap packages
if command -v snap &> /dev/null; then
    log "Updating the Snap packages..."
    snap refresh
    log "Snap packages updated."
else
    log "Snap is not installed, step skipped."
fi

# Update the Flatpak packages
if command -v flatpak &> /dev/null; then
    log "Updating the Flatpak packages..."
    flatpak update -y
    log "Flatpak packages updated."
else
    log "Flatpak is not installed, step skipped."
fi

# Update the AppImage packages
log "Updating the AppImages..."
# If appimageupdate is installed, use it to update the AppImages.
# Otherwise they must be updated by hand.
if command -v appimageupdate &> /dev/null; then
    if [ -d "$HOME/AppImages" ]; then
        for appimage in "$HOME"/AppImages/*.AppImage; do
            if [ -f "$appimage" ]; then
                log "Updating the AppImage: $appimage"
                appimageupdate "$appimage"  # Utilisation de appimageupdate
            fi
        done
    else
        log "No AppImage to update in $HOME/AppImages."
    fi
else
    log "appimageupdate not found, the AppImages must be updated by hand."
fi

# Update the software installed from .tar.gz
log "Checking the software installed from .tar.gz..."
if [ -d "$HOME/logiciel_compilé" ]; then
    log "Updating the software compiled from .tar.gz..."
    cd "$HOME/logiciel_compilé" && ./configure && make && make install
else
    log "No compiled software found in the configured folder."
fi

log "All packages are up to date."
