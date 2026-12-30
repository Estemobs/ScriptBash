#!/bin/bash

# Check the active SSH connections
# Connections to the local SSH server; "who" would also count local terminals
SSH_PORT=${SSH_PORT:-22}
SSHSessions=$(ss --no-header --tcp --numeric state established "sport = :$SSH_PORT" | wc -l)

if [ "$SSHSessions" -gt 0 ]; then
    echo "Warning: $SSHSessions active SSH connections"
else
    echo "No active SSH connection."
fi
