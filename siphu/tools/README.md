# Siphu development tools

## Hardware inventory

Run `hardware-inventory.sh OUTPUT_DIRECTORY` on an illumos system to collect
read-only device, driver-binding, network, USB, storage and service inventory.
Review the output before sharing it; it may disclose machine and configuration
details.

## QEMU VirtIO RNG test guest

Run `qemu/run-virtio-rng.sh DISK_IMAGE [raw|qcow2]` on a host with QEMU
installed. The launcher uses TCG for portability and attaches VirtIO block,
network and RNG devices. It uses the host's `/dev/urandom` as the QEMU RNG
backend.

This script only presents a virtual RNG device. It does not prove that a guest
driver exists, binds, or safely contributes entropy. The guest must already
contain a compatible illumos image. Use the separate viorng test plan to
record actual driver behaviour.
