# Siphu device-support inventory

This inventory is based on the illumos-gate Intel module registration and
common object lists inspected for this branch. It is a source-tree inventory,
not a claim that every listed device works on every machine.

## Existing VirtIO guest-side modules

| Module | Purpose | Siphu decision |
|---|---|---|
| virtio | Shared transport/framework | Reuse; do not fork |
| vioblk | VirtIO block storage | Reuse and test |
| vioif | VirtIO network interface | Reuse and test |
| viorand | VirtIO random provider for KCF | Audit and improve; short-chain fix in this branch |
| vioscsi | VirtIO SCSI | Reuse and test |
| vio9p | VirtIO 9P transport | Reuse and test |

The corresponding object lists are defined in
`usr/src/uts/common/Makefile.files`; Intel module registration is in
`usr/src/uts/intel/Makefile.intel`.

## Candidate guest-side drivers not found in the inspected module lists

The following names and functions were not found in the inspected VirtIO
module registration/object lists. This is a scoped source audit, not proof
that no external distribution or experimental branch has an implementation.

| Candidate | Function | Priority | Reason |
|---|---|---:|---|
| VirtIO console | Guest console and multiport channels | High | Useful for headless QEMU guests and guest/host communication |
| VirtIO balloon | Dynamic guest memory reclamation | Medium | Useful for virtualised server workloads; requires careful VM memory coordination |
| VirtIO GPU | Virtual display/scanout and possibly acceleration | Low initially | A complete graphics stack is substantially larger than a basic device driver |

Before implementation, search the full target branch and supported upstream
distributions again, then review the relevant VirtIO specification sections.

## Physical hardware work

Do not start by writing a generic "Intel Wi-Fi driver" or "Realtek driver".
First run `tools/hardware-inventory.sh` on actual target machines and record
the PCI/USB vendor, device and subsystem IDs. Compare those IDs against the
existing driver aliases and firmware requirements.

Prioritise a specific device family with public documentation and a test
machine. Keep firmware provenance separate from driver licensing.

## Proposed order

1. Finish review and test of the existing viorand short-completion fix.
2. Establish a serial-console QEMU boot baseline.
3. Investigate a VirtIO console guest driver.
4. Investigate VirtIO balloon after reviewing illumos VM memory interfaces.
5. Defer VirtIO GPU until the display and desktop architecture is defined.
6. Inventory physical network, storage, audio and graphics devices before
   proposing hardware-specific drivers.
