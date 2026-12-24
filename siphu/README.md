# Siphu

Siphu is a proposed illumos-based operating system project.

The previous Debian/Linux foundation is retired. The new foundation is
illumos-gate, with Siphu-specific distribution work maintained separately
from upstream operating-system code.

## Project direction

Siphu is intended to be a documentation-driven, manually constructed UNIX
system. Its installation target is approximately difficulty 3.5: users
partition and prepare storage, bootstrap the system, enter the target
environment, configure services and networking, install a kernel and
bootloader, and verify the resulting system.

The handbook must explain the purpose and consequences of each operation.
It must not present unexplained command sequences as a substitute for
understanding.

## Technical foundation

Siphu inherits the illumos kernel, DDI/DKI, device-driver frameworks,
networking stack, SMF, ZFS, DTrace, Zones, and other upstream facilities.
Siphu will not fork or reimplement these facilities without a demonstrated
technical reason.

Siphu-specific components may include:

- a documented installation environment;
- release and image construction tools;
- system configuration utilities;
- package and repository policy;
- desktop integration;
- hardware support additions where an actual gap is demonstrated.

## Current engineering work

- [Driver roadmap](DRIVER-ROADMAP.md)
- [Device-support inventory](drivers/DEVICE-SUPPORT.md)
- [Hardware test matrix](HARDWARE-TEST-MATRIX.md)
- [Existing viorand provider audit](drivers/viorand/AUDIT.md)
- [viorand regression test plan](drivers/viorand/TEST-PLAN.md)
- [VirtIO console design](drivers/vioconsole/DESIGN.md)
- [VirtIO console framework API map](drivers/vioconsole/API-MAP.md)
- [VirtIO console test plan](drivers/vioconsole/TEST-PLAN.md)
- [Hardware inventory and QEMU tools](tools/README.md)
- [QEMU VirtIO console harness instructions](tools/qemu/README.md)

The first reproducible hardware target is QEMU. Existing illumos VirtIO
block and network drivers are used as the baseline; Siphu will add only
hardware support that is demonstrably missing.

## Licensing boundary

The illumos source tree remains under its existing upstream licences,
principally CDDL. Siphu does not relicense illumos.

Original, separately maintained Siphu components in this directory are
intended to use the BSD 3-Clause licence. Each new component must carry its
own clear licence notice. Any code copied or adapted from upstream projects
must retain its original licence and notices.
