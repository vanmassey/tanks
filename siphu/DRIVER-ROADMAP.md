# Siphu hardware and driver roadmap

## Rule: audit before writing

Siphu will not add duplicate drivers or placeholder kernel modules. A driver must target a documented device or protocol, use the relevant illumos driver framework, have a test plan, and be reviewed for lifecycle, DMA, interrupts, locking, suspend/resume, error handling, and detach behaviour.

A driver is not considered supported merely because it compiles or attaches. Support requires successful functional tests on identified hardware or a reproducible virtual device.

## Existing illumos facilities to reuse

The current illumos base already contains substantial hardware support. Siphu should build on it rather than create parallel implementations.

### VirtIO

The source tree contains a shared VirtIO framework and guest-side client drivers for VirtIO block storage (`vioblk`), networking (`vioif`), random data (`viorand`), SCSI (`vioscsi`) and 9P (`vio9p`). The framework manages device initialisation, feature negotiation, virtqueues, descriptor chains, DMA and interrupts. New VirtIO clients must use this framework rather than implement a second transport layer.

The existing `viorand` provider is being audited; Siphu will not create a duplicate RNG driver. The proposed short-completion chain-reset change is documented in `drivers/viorand/` and remains uncompiled and untested.

### Storage

The base includes drivers and frameworks for NVMe, AHCI/SATA, SCSI and virtualised storage. Hardware-specific limitations must be checked against the actual controller and current driver documentation.

### Networking

The base includes several Ethernet drivers, including e1000g, igb, ixgbe, igc and i40e, alongside other vendor and virtual-machine drivers. Siphu must identify PCI vendor/device IDs before declaring a network device unsupported.

### USB

The USB architecture includes xHCI and older host-controller drivers, plus USB class and device drivers. New USB work should use USBA rather than bypass the USB framework.

## Candidate additions to investigate

These are investigation targets, not claims that no implementation exists anywhere in the wider illumos ecosystem. Check the current source tree, distribution patches, and upstream projects before implementation.

1. VirtIO console: investigate a guest-side driver for console port 0 first, then consider multiport/control queues. The current illumos source audit found a bhyve-side VirtIO console device implementation, but did not find a corresponding guest-side kernel client in the inspected module lists. These are different roles.
2. VirtIO balloon: coordinate guest memory reclamation and inflation/deflation safely with the VM host.
3. VirtIO GPU: investigate a basic display/scanout path first. A full accelerated graphics stack is a much larger project and must not be represented as a small driver task.
4. Laptop wireless: inventory actual PCI/USB IDs and firmware requirements, then assess whether an existing illumos driver can be extended or a driver can be ported.
5. Modern graphics: document supported display adapters and the current console/framebuffer path before attempting acceleration.
6. Audio: inventory the existing audio framework and supported codecs before proposing a new controller driver.

## Why QEMU and VirtIO

QEMU gives Siphu a repeatable development machine whose device model can be configured explicitly. VirtIO is useful because it is a documented virtual-device interface with an existing illumos transport framework and several working guest drivers. This lets us validate boot, storage, networking and driver changes without depending on a particular physical laptop.

VirtIO is not Siphu's identity or its only hardware target. It is a convenient first test platform. Physical hardware support remains a separate milestone.

The Siphu QEMU launcher in `tools/qemu/run-virtio-rng.sh` attaches VirtIO block, network and RNG devices. It is a test harness only; it does not imply that a guest-side VirtIO RNG driver is newly implemented by Siphu.

The initial test profile should record machine type and firmware, CPU model and count, RAM, storage controller and disk format, network adapter, display adapter, serial console configuration, exact QEMU command line and guest image revision.

Start with devices already supported by illumos: VirtIO block and network, plus VirtIO SCSI where appropriate. Do not claim these as new Siphu drivers. A candidate driver must have a specification reference, design note, build integration plan, functional test and failure-mode test before it is called complete.

## Hardware inventory procedure

Run `tools/hardware-inventory.sh` on a target illumos system. It collects read-only system, PCI/device binding, network, USB, storage and service information. Review its output before sharing it.

For each physical test machine, collect `prtconf -pv`, `prtconf -D`, `dladm show-phys -m`, USB controller/device information, storage controller details, graphics adapter identifiers and the exact illumos build. Record vendor ID, device ID, subsystem IDs, revision, driver binding, firmware dependency and observed functionality. Do not infer support from a marketing name alone.

## Driver acceptance checklist

- [ ] Device and revision are identified by stable hardware IDs.
- [ ] Existing illumos and distribution drivers have been checked.
- [ ] Relevant specification and errata are cited.
- [ ] DDI/DKI and subsystem framework usage is documented.
- [ ] Attach, detach, reset and error paths are designed.
- [ ] DMA constraints and synchronisation are correct.
- [ ] Interrupt allocation and teardown are correct.
- [ ] Lock ordering and interrupt-context rules are documented.
- [ ] Resource limits and malformed device responses are handled.
- [ ] Build integration and packaging are tested.
- [ ] Functional and failure tests are reproducible.
- [ ] Licence provenance is recorded.
- [ ] Code review is completed before claiming support.

## Milestones

### H0 — Baseline inventory and test tooling

The read-only hardware inventory script and QEMU device launcher have been added. Next, boot an illumos guest and record actual device bindings. The scripts have not yet been run against a Siphu guest.

### H1 — Review existing VirtIO random provider

The source audit found that illumos already ships the `viorand` KCF provider. A narrow chain-reset fix is proposed for short-completion resubmission. Its audit and regression plan are in `drivers/viorand/`. Compilation and functional testing remain outstanding; this is not verified.

### H2 — Guest console

Design a guest-side VirtIO console client, initially supporting one console port and a serial/TTY integration path. The design and test plan are in `drivers/vioconsole/`. Multiport support is a later extension, not part of the first implementation.

### H3 — Physical hardware

Collect PCI/USB inventories from target laptops and desktops. Prioritise devices with published specifications and maintainable firmware arrangements.

### H4 — Release support

Publish a hardware compatibility list that distinguishes tested, partially tested, untested and unsupported devices.
