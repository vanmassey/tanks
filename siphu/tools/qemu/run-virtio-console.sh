#!/bin/sh
#
# Copyright (c) 2026, Siphu contributors
# SPDX-License-Identifier: BSD-3-Clause
#
# Launch an illumos/Siphu guest with a VirtIO console port exposed as a
# host-side UNIX socket.
# Usage: ./run-virtio-console.sh DISK_IMAGE [raw|qcow2] [SOCKET_PATH]

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 3 ]; then
    echo "usage: $0 DISK_IMAGE [raw|qcow2] [SOCKET_PATH]" >&2
    exit 2
fi

IMAGE=$1
FORMAT=${2:-raw}
SOCKET=${3:-"${TMPDIR:-/tmp}/siphu-console-$$.sock"}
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

if [ -e "$SOCKET" ]; then
    echo "socket path already exists: $SOCKET" >&2
    exit 1
fi

echo "VirtIO console socket: $SOCKET"
echo "Connect with: socat -,raw,echo=0 UNIX-CONNECT:$SOCKET"
echo "The guest needs a working VirtIO console driver; this launcher does not provide one."

cleanup()
{
    rm -f "$SOCKET"
}

trap cleanup EXIT HUP INT TERM

"$QEMU" \
    -machine q35 \
    -accel tcg \
    -cpu max \
    -smp 2 \
    -m 4096 \
    -drive "file=$IMAGE,if=none,id=siphu-disk,format=$FORMAT" \
    -device virtio-blk-pci,drive=siphu-disk \
    -chardev "socket,id=siphu-console,path=$SOCKET,server=on,wait=off" \
    -device virtio-serial-pci,id=siphu-serial \
    -device virtconsole,chardev=siphu-console,name=org.siphu.console.0 \
    -serial stdio \
    -display none
