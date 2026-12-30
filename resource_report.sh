#!/bin/bash

# Fonction pour obtenir l'utilisation moyenne des ressources
rapport_utilisation() {
    echo "Rapport d'utilisation des ressources:"
    if command -v mpstat &> /dev/null; then
        echo "CPU: $(LC_ALL=C mpstat | awk '$NF ~ /^[0-9.]+$/ { print 100 - $NF }')%"
    else
        echo "CPU: mpstat non disponible"
    fi
    echo "Mémoire: $(LC_ALL=C free | awk '/^Mem:/ { print $3/$2 * 100 }')%"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    rapport_utilisation
else
    # Chargé avec « source » (dans ~/.bashrc par exemple) : rapport à la fin de la session
    trap rapport_utilisation EXIT
fi
