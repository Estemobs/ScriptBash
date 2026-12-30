#!/bin/bash

# Démonte toutes les partitions des disques USB (jamais les disques internes)
status=0
found=0

while read -r disk transport; do
    [ "$transport" = "usb" ] || continue
    mounted=0
    failed=0
    while read -r device; do
        findmnt --source "$device" > /dev/null || continue
        mounted=1
        umount --all-targets "$device" || failed=1
    done < <(lsblk --noheadings --raw --paths --output NAME "$disk")
    [ "$mounted" -eq 1 ] || continue
    found=1
    if [ "$failed" -eq 0 ]; then
        echo "Disque $disk démonté, il peut être débranché"
    else
        echo "ATTENTION : $disk est encore utilisé, ne pas le débrancher" >&2
        status=1
    fi
done < <(lsblk --nodeps --noheadings --raw --paths --output NAME,TRAN)

[ "$found" -eq 1 ] || echo "Aucun périphérique USB monté."
exit "$status"
