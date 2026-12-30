#!/bin/bash

# Check for hardware driver updates
if command -v ubuntu-drivers &> /dev/null; then
    if ubuntu-drivers devices | grep -q recommended; then
        echo "Hardware driver updates are available"
    else
        echo "No recommended driver update found."
    fi
else
    echo "ubuntu-drivers is not available on this system."
fi
