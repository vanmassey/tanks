#!/bin/sh
#
# Copyright (c) 2026, Siphu contributors
# SPDX-License-Identifier: BSD-3-Clause
#
# Collect a read-only hardware and system inventory for Siphu driver work.
# Usage: ./hardware-inventory.sh OUTPUT_DIRECTORY

set -u

if [ "$#" -ne 1 ]; then
    echo "usage: $0 OUTPUT_DIRECTORY" >&2
    exit 2
fi

OUT=$1
if ! mkdir -p "$OUT"; then
    echo "cannot create output directory: $OUT" >&2
    exit 1
fi

capture()
{
    name=$1
    shift
    file="$OUT/$name.txt"

    if command -v "$1" >/dev/null 2>&1; then
        if "$@" >"$file" 2>&1; then
            :
        else
            status=$?
            printf '\ncommand exited with status %s\n' "$status" >>"$file"
        fi
    else
        printf 'not available on this system: %s\n' "$1" >"$file"
    fi
}

{
    echo "Siphu hardware inventory"
    echo "UTC: $(date -u 2>/dev/null || date)"
    echo "Hostname: $(uname -n 2>/dev/null || echo unknown)"
    echo "Kernel: $(uname -a 2>/dev/null || echo unknown)"
} >"$OUT/summary.txt"

capture isainfo isainfo -kv
capture prtconf-verbose prtconf -pv
capture prtconf-drivers prtconf -D
capture network-physical dladm show-phys -m
capture network-links dladm show-link
capture usb-devices cfgadm -al
capture storage-zpool zpool status
capture storage-zfs zfs list
capture services svcs -a

echo "Inventory written to: $OUT"
echo "Review the files before sharing them; hardware and configuration details may be sensitive."
