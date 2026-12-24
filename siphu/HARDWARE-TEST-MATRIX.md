# Siphu hardware test matrix

This matrix separates inherited illumos support from new Siphu engineering.
A listed driver is not a guarantee that every device in a product family works.
Record exact PCI/USB IDs and test results for every claim.

## Virtual machine baseline

| Device class | Initial device | Existing illumos support | Siphu action |
|---|---|---|---|
| Disk | VirtIO block | vioblk | Test attach, read/write, reboot and detach |
| Disk | VirtIO SCSI | vioscsi | Test disk discovery and I/O |
| Network | VirtIO network | vioif | Test link, DHCP/static config and sustained traffic |
| Display | QEMU standard VGA | Existing console/display path varies by platform | Record resolution and console behaviour |
| Entropy | VirtIO RNG | No viorng driver is listed in the current driver inventory | Investigate a new driver |
| Console | VirtIO console | No viocon driver is listed in the current driver inventory | Investigate after serial console baseline |
| Memory | VirtIO balloon | No vioballoon driver is listed in the current driver inventory | Investigate after memory-management design |
| Graphics | VirtIO GPU | No viogpu driver is listed in the current driver inventory | Separate display/scanout research from acceleration |

The existing VirtIO block, network and SCSI drivers must be used as the baseline.
They are not new Siphu contributions.

## Physical hardware classes

| Class | Existing illumos components to audit | Required evidence |
|---|---|---|
| NVMe storage | nvme | Controller PCI ID, namespace discovery, read/write tests |
| SATA storage | ahci and SATA framework | Controller PCI ID, mode, disk and optical-drive tests |
| USB host | xhci, ehci, ohci, uhci | Controller ID, USB device enumeration and hotplug |
| Intel Ethernet | e1000g, igb, ixgbe, igc, i40e | PCI ID, link negotiation, DHCP and sustained traffic |
| Wireless | Existing wireless drivers and firmware support | Exact PCI/USB ID, firmware provenance, association and reconnect |
| Graphics | Existing framebuffer and vendor-specific drivers | PCI ID, console output, resolution and acceleration status |
| Audio | Existing audio framework and codec drivers | Controller/codec IDs, playback and capture tests |

## Test result vocabulary

- Tested: the exact device and test procedure passed.
- Partial: some functions work; limitations are recorded.
- Detected: the device enumerates, but functional operation is not verified.
- Untested: no test has been run.
- Unsupported: a specific device/revision is known not to work.

Never use "supported" without stating the tested hardware revision and system
build.
