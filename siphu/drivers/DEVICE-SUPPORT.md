# Siphu device-support inventory

This inventory is based on illumos-gate source inspection. It is a source-tree inventory, not a claim that every listed device works on every machine.

## Existing VirtIO guest-side modules

| Module | Purpose | Siphu decision |
|---|---|---|
| virtio | Shared transport/framework | Reuse; do not fork |
| vioblk | VirtIO block storage | Reuse and test |
| vioif | VirtIO network interface | Reuse and test |
| viorand | VirtIO random provider for KCF | Audit and improve; proposed short-chain fix remains untested |
| vioscsi | VirtIO SCSI | Reuse and test |
| vio9p | VirtIO 9P transport | Reuse and test |

The corresponding object lists are defined in `usr/src/uts/common/Makefile.files`; Intel module registration is in `usr/src/uts/intel/Makefile.intel`.

## VirtIO console: an important distinction

The illumos source tree contains `usr/src/cmd/bhyve/common/pci_virtio_console.c`. This is a host-side virtual device implementation used by bhyve. It is not a guest-side kernel driver that lets an illumos guest consume a VirtIO console device.

The inspected guest-side VirtIO module lists did not show a console client. Siphu's proposed work is therefore a guest-side client, not a replacement for bhyve's device emulation. The first target should be one console port; multiport control messages can follow after the basic data path is stable.

The shared guest transport API is documented in `usr/src/uts/common/io/virtio/virtio.h`. Its client lifecycle, queue setup, descriptor chains, DMA synchronisation and interrupt constraints must be followed. The API documentation describes the interface as uncommitted, so the proposed driver must be treated as coupled to the target illumos source revision.

## Other candidate guest-side drivers

These candidates were not found in the inspected VirtIO guest module registration/object lists. This is a scoped source audit, not proof that no external distribution or experimental branch has an implementation.

| Candidate | Function | Priority | Reason |
|---|---|---:|---|
| VirtIO balloon | Dynamic guest memory reclamation | Medium | Requires careful VM memory coordination |
| VirtIO GPU | Virtual display/scanout and possibly acceleration | Low initially | A complete graphics stack is substantially larger than a basic device driver |

## Physical hardware work

Do not start by writing a generic "Intel Wi-Fi driver" or "Realtek driver". First run `tools/hardware-inventory.sh` on actual target machines and record PCI/USB vendor, device and subsystem IDs. Compare those IDs against existing driver aliases and firmware requirements.

Prioritise a specific device family with public documentation and a test machine. Keep firmware provenance separate from driver licensing.

## Proposed order

1. Finish review and test of the existing viorand short-completion fix.
2. Establish a serial-console QEMU boot baseline using currently supported devices.
3. Design and implement a guest-side VirtIO console client.
4. Investigate VirtIO balloon after reviewing illumos VM memory interfaces.
5. Defer VirtIO GPU until the display and desktop architecture is defined.
6. Inventory physical network, storage, audio and graphics devices before proposing hardware-specific drivers.
