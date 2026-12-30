#!/bin/bash

# Show the average resource usage
usage_report() {
    echo "Resource usage report:"
    if command -v mpstat &> /dev/null; then
        echo "CPU: $(LC_ALL=C mpstat | awk '$NF ~ /^[0-9.]+$/ { print 100 - $NF }')%"
    else
        echo "CPU: mpstat is not available"
    fi
    echo "Memory: $(LC_ALL=C free | awk '/^Mem:/ { print $3/$2 * 100 }')%"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    usage_report
else
    # Loaded with "source" (in ~/.bashrc for example): report at the end of the session
    trap usage_report EXIT
fi
