# Siphu hardware and driver roadmap

## Rule: audit before writing

Siphu will not add duplicate drivers or placeholder kernel modules. A driver
must target a documented device or protocol, use the relevant illumos driver
framework, have a test plan, and be reviewed for lifecycle, DMA, interrupts,
locking, suspend/resume, error handling, and detach behaviour.

A driver is not considered supported merely because it compiles or attaches.
Support requires successful functional tests on identified hardware or a
reproducible virtual device.

## Existing illumos facilities to reuse

The current illumos base already contains substantial hardware support.
Siphu should build on it rather than create parallel implementations.

### VirtIO

The source tree contains a shared VirtIO framework and client drivers for:

- VirtIO block storage (vioblk);
- VirtIO networking (vioif);
- VirtIO SCSI (vioscsi).

The framework manages device initialisation, feature negotiation, virtqueues,
descriptor chains, DMA and interrupts. New VirtIO clients must use this
framework rather than implement a second transport layer.

### Storage

The base includes drivers and frameworks for NVMe, AHCI/SATA, SCSI and
virtualised storage. The NVMe driver supports NVMe 1.x and 2.x devices through
the illumos block-device framework. Hardware-specific limitations must be
checked against the actual controller and current driver documentation.

### Networking

The base includes several Ethernet drivers, including e1000g, igb, ixgbe,
igc and i40e, alongside other vendor and virtual-machine drivers. Siphu must
identify PCI vendor/device IDs before declaring a network device unsupported.

### USB

The USB architecture includes xHCI and older host-controller drivers, plus
USB class and device drivers. New USB work should use USBA rather than bypass
the USB framework.

## Candidate additions to investigate

These are investigation targets, not claims that no implementation exists
anywhere in the wider illumos ecosystem. Check the current source tree,
distribution patches, and upstream projects before implementation.

1. VirtIO RNG: expose a hypervisor-provided random source through the
   illumos random framework. This is security-sensitive; entropy accounting,
   health, blocking behaviour and failure handling must be reviewed carefully.
2. VirtIO console: provide a useful guest console and multiport support using
   the existing VirtIO transport.
3. VirtIO balloon: coordinate guest memory reclamation and inflation/deflation
   safely with the VM host.
4. VirtIO GPU: investigate a basic display/scanout path first. A full
   accelerated graphics stack is a much larger project and must not be
   represented as a small driver task.
5. Laptop wireless: inventory actual PCI/USB IDs and firmware requirements,
   then assess whether an existing illumos driver can be extended or a
   driver can be ported.
6. Modern graphics: document supported display adapters and the current
   console/framebuffer path before attempting acceleration.
7. Audio: inventory the existing audio framework and supported codecs before
   proposing a new controller driver.

## First hardware target: QEMU

QEMU is the first reproducible development target because its virtual devices
can be configured explicitly and tested without depending on a physical
machine.

The initial test profile should record:

- machine type and firmware (BIOS or UEFI);
- CPU model and virtual CPU count;
- RAM size;
- storage controller and disk format;
- network adapter model;
- display adapter;
- serial console configuration;
- exact QEMU command line and guest image revision.

Start with devices already supported by illumos: VirtIO block, VirtIO network,
and VirtIO SCSI where appropriate. Do not claim these as new Siphu drivers.

After the baseline boots, investigate missing VirtIO device classes one at a
time. A candidate driver must have a specification reference, a design note,
a build integration plan, a functional test, and a failure-mode test before
it is called complete.

## Hardware inventory procedure

For each physical test machine, collect and retain:

- prtconf -pv output for PCI and platform device identifiers;
- prtconf -D output for driver bindings;
- dladm show-phys -m for physical network interfaces;
- USB device and controller information;
- storage controller and namespace information;
- graphics adapter identifiers;
- the exact illumos build and boot environment.

Record vendor ID, device ID, subsystem IDs, revision, driver binding, firmware
dependency, and observed functionality. Do not infer support from a marketing
name alone.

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

### H0 — Baseline inventory

Document the current drivers and establish a repeatable QEMU boot and device
inventory. No new kernel driver is claimed in this milestone.

### H1 — First new device driver

Select one missing QEMU device after source audit. Produce a design note and
a minimal, reviewable implementation. The VirtIO RNG is a candidate, subject
to review of the random subsystem interface.

### H2 — Guest usability

Investigate console, balloon and display support. Keep each driver in a
separate change with its own tests.

### H3 — Physical hardware

Collect PCI/USB inventories from target laptops and desktops. Prioritise
devices with published specifications and maintainable firmware arrangements.

### H4 — Release support

Publish a hardware compatibility list that distinguishes tested, partially
tested, untested and unsupported devices.
