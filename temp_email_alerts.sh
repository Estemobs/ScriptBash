#!/bin/bash

# Temperature thresholds (in degrees Celsius)
SEUIL_CPU=${SEUIL_CPU:-70}
SEUIL_GPU=${SEUIL_GPU:-70}
EMAIL=${EMAIL:-"votre.email@exemple.com"}

# Get the CPU temperature
TEMP_CPU=$(sensors 2>/dev/null | grep 'Core 0' | awk '{print $3}' | sed 's/+//g' | sed 's/°C//g' | head -1)

# Get the GPU temperature
TEMP_GPU=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -1)

# "[ -gt ]" only accepts integers, and sensors prints decimals (45.0)
TEMP_CPU=${TEMP_CPU%%.*}
[[ "$TEMP_CPU" =~ ^[0-9]+$ ]] || TEMP_CPU=""
[[ "$TEMP_GPU" =~ ^[0-9]+$ ]] || TEMP_GPU=""

# Check whether the temperatures exceed the thresholds
if [ -n "$TEMP_CPU" ] && [ "$TEMP_CPU" -gt "$SEUIL_CPU" ]; then
    echo "Warning: high CPU temperature ($TEMP_CPU°C)"
    echo "High CPU temperature alert: $TEMP_CPU°C" | mail -s "System alert" "$EMAIL"
fi

if [ -n "$TEMP_GPU" ] && [ "$TEMP_GPU" -gt "$SEUIL_GPU" ]; then
    echo "Warning: high GPU temperature ($TEMP_GPU°C)"
    echo "High GPU temperature alert: $TEMP_GPU°C" | mail -s "System alert" "$EMAIL"
fi

# Follow the system logs live and send an email alert when an error is found (blocking loop)
if [ -f /var/log/syslog ]; then
    tail -f /var/log/syslog | while read -r LOGLINE
    do
        if [[ "${LOGLINE,,}" == *"error"* ]]; then
            echo "Critical error detected: ${LOGLINE}" | mail -s "System alert" "$EMAIL"
        fi
    done
else
    echo "Fichier de log /var/log/syslog introuvable."
fi
