#!/bin/bash

# Detect the local IP address and the network
local_ip=$(hostname -I | awk '{print $1}')
if [[ -z "$local_ip" ]]; then
    echo "Could not detect the local IP address."
    exit 1
fi

# Extract the network prefix from the local IP address
network_prefix=$(echo "$local_ip" | cut -d '.' -f 1-3)

# Build the local network to scan (e.g. 192.168.1.0/24)
network="${network_prefix}.0/24"

# Show the detected network
echo "Scanning the local network: $network..."

# Run an Nmap scan to find the active hosts and their details
scan_results=$(nmap -sP --open --max-retries 2 --host-timeout 60s "$network")

# Prepare a temporary table for the results
output_file=$(mktemp)

# Add the table header
printf "Host name\tIP address\tMAC address\tVendor\n" >> "$output_file"


# Extract the needed information from the results
echo "$scan_results" | grep -E "Nmap scan report for|MAC Address" | while read -r line; do
    if [[ "$line" =~ Nmap\ scan\ report\ for\ (.*) ]]; then
        host="${BASH_REMATCH[1]}"  # "name (address)", or the address alone
        name="${host%% *}"
        ip="${host##*[( ]}"
        ip="${ip%)}"
    fi
    if [[ "$line" =~ MAC\ Address:\ ([0-9A-Fa-f:]+)\ \((.*)\) ]]; then
        mac="${BASH_REMATCH[1]}"
        manufacturer="${BASH_REMATCH[2]}"
        printf "%s\t%s\t%s\t%s\n" "$name" "$ip" "$mac" "$manufacturer" >> "$output_file"
    fi
done

# Show the final table, aligned
column -t -s $'\t' "$output_file"
rm "$output_file"  # Delete the temporary file

echo "Scan finished."
