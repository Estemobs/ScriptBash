#!/bin/bash

# Set the thresholds
SEUIL_DISQUE=${SEUIL_DISQUE:-90}

# Check the disk usage
UTILISATION_DISQUE=$(df / | grep / | awk '{ print $5 }' | sed 's/%//g')
if [ "$UTILISATION_DISQUE" -gt "$SEUIL_DISQUE" ]; then
    echo "Warning: high disk usage ($UTILISATION_DISQUE%)"
fi

# Follow the system logs live and filter the errors (blocking loop)
if [ -f /var/log/syslog ]; then
    tail -f /var/log/syslog | while read -r LOGLINE
    do
        if [[ "${LOGLINE,,}" == *"error"* ]]; then
            echo "Error detected: ${LOGLINE}"
        fi
    done
else
    echo "Fichier de log /var/log/syslog introuvable."
fi
