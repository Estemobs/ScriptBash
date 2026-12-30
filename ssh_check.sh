#!/bin/bash

# Vérification des connexions SSH actives
# Connections to the local SSH server; "who" would also count local terminals
SSH_PORT=${SSH_PORT:-22}
SSHSessions=$(ss --no-header --tcp --numeric state established "sport = :$SSH_PORT" | wc -l)

if [ "$SSHSessions" -gt 0 ]; then
    echo "Attention: $SSHSessions connexions SSH actives"
else
    echo "Aucune connexion SSH active."
fi
