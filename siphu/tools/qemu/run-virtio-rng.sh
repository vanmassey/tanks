#!/bin/sh
#
# Copyright (c) 2026, Siphu contributors
# SPDX-License-Identifier: BSD-3-Clause
#
# Launch a Siphu/illumos test image with QEMU VirtIO devices.
# Usage: ./run-virtio-rng.sh /path/to/disk-image [raw|qcow2]

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "usage: $0 DISK_IMAGE [raw|qcow2]" >&2
    exit 2
fi

IMAGE=$1
FORMAT=${2:-raw}
QEMU=${QEMU:-qemu-system-x86_64}

if [ ! -f "$IMAGE" ]; then
    echo "disk image not found: $IMAGE" >&2
    exit 1
fi

case "$FORMAT" in
    raw|qcow2) ;;
    *)
        echo "unsupported image format: $FORMAT (use raw or qcow2)" >&2
        exit 2
        ;;
esac

if ! command -v "$QEMU" >/dev/null 2>&1; then
    echo "QEMU executable not found: $QEMU" >&2
    exit 1
fi

exec "$QEMU" \
    -machine q35 \
    -accel tcg \
    -cpu max \
    -smp 2 \
    -m 4096 \
    -drive "file=$IMAGE,if=none,id=siphu-disk,format=$FORMAT" \
    -device virtio-blk-pci,drive=siphu-disk \
    -netdev user,id=siphu-net \
    -device virtio-net-pci,netdev=siphu-net \
    -object rng-random,filename=/dev/urandom,id=siphu-rng \
    -device virtio-rng-pci,rng=siphu-rng,max-bytes=1024,period=1000 \
    -serial stdio \
    -display none
