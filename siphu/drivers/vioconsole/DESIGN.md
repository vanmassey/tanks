# VirtIO console guest-driver design investigation

Status: implementation design selected; kernel driver not yet implemented.

## Objective

Add a guest-side VirtIO console client to illumos so a Siphu guest can exchange console input and output with a hypervisor-provided VirtIO console device. Version 1 supports exactly one console port. Multiport control queues, named ports and dynamic port creation are later work.

## Source findings

- The shared guest transport is in usr/src/uts/common/io/virtio/; the client API and lifecycle guidance are in virtio.h.
- The framework supports feature negotiation, queue allocation, descriptor chains, DMA synchronisation, polling, interrupts and teardown.
- The framework header calls the client interface uncommitted. Pin the illumos source revision and review clients whenever the interface changes.
- The illumos tree contains usr/src/cmd/bhyve/common/pci_virtio_console.c. This is a bhyve host-side device emulator, not a guest-side kernel driver. It is a protocol reference, not reusable guest driver code.
- VirtIO console is device type 3. The standard single-port data queues are receive queue 0 and transmit queue 1 from the guest driver's perspective. Multiport adds control receive and transmit queues, followed by per-port data queues.

## Version 1 scope

In scope:
- Match the VirtIO console PCI device.
- Initialise through the existing illumos VirtIO framework.
- Negotiate only features actually implemented.
- Support one console port with receive and transmit queues.
- Expose a STREAMS character-device endpoint.
- Handle queue completion, buffer replenishment, device reset and detach safely.
- Provide a reproducible QEMU configuration and documented manual test.

Out of scope:
- Multiport feature and control queue protocol.
- Dynamic port add/remove and port naming.
- Console resize events.
- Emergency write feature.
- Graphics terminal emulation.
- Claiming the device as the system boot console.

## Character-device integration decision

Use an ordinary STREAMS character driver as the first user-visible interface. This matches the existing illumos pseudo-terminal driver architecture and allows standard STREAMS modules, including terminal line-discipline modules, to be pushed above the endpoint by userland. It avoids creating a second terminal subsystem and keeps early boot console selection out of the first milestone.

The endpoint is a byte stream, not a terminal emulator. The initial device node should be named by the final devfs/driver configuration review; do not hard-code a /dev path in the kernel driver. One open stream owns one instance for version 1. Reject a second open with EBUSY until multi-open semantics have been designed.

Expected behaviour:
- M_DATA written by the stream head is queued on the write queue and transmitted in bounded chunks.
- Received bytes are delivered upstream as M_DATA messages on the read queue.
- Empty writes are accepted as no-ops.
- Reads block according to normal STREAMS stream-head behaviour when no data is queued.
- Host disconnect or device reset produces a clear hangup/error indication; the precise reconnection contract must be documented before implementation.
- M_FLUSH is handled using normal STREAMS queue-flush conventions.
- Unknown control messages are rejected or passed according to standard driver conventions; they must not be silently interpreted as data.
- The driver does not claim SO_ISTTY until its line-discipline and controlling-terminal behaviour has been validated. Initial integration should expose a byte-stream endpoint; tty semantics are a separate acceptance step.

The design is informed by the existing illumos STREAMS character driver in usr/src/uts/common/io/pts.c. In particular, use its qinit/streamtab and DDI_DEFINE_STREAM_OPS patterns as references, but do not copy its pseudo-terminal pairing or locking implementation.

## Proposed architecture

1. PCI attach identifies the VirtIO console device and calls virtio_init().
2. Read the advertised device features and negotiate only the minimal supported set. Do not negotiate multiport.
3. Allocate receive queue 0 and transmit queue 1. Confirm the exact queue layout against the selected VirtIO specification revision before coding.
4. Allocate a fixed pool of DMA-safe receive and transmit buffers and descriptor chains. Avoid allocating memory in interrupt context.
5. Pre-post receive buffers before completing initialisation and enabling interrupts.
6. Receive queue interrupt handler repeatedly calls virtio_queue_poll() until NULL. It validates completion length and records completed buffers. It does not call STREAMS putnext(), allocate arbitrary buffers, or wait for userland.
7. Schedule deferred receive work. The deferred worker copies completed bytes into bounded STREAMS mblk_t messages and delivers them upstream. It then recycles and reposts receive buffers after their contents are no longer referenced.
8. The STREAMS write-side service procedure takes queued M_DATA messages, copies bounded chunks into available driver-owned transmit DMA slots, synchronises them for device access, and submits chains. It must preserve byte order and retain the source mblk until all bytes copied from it are accounted for.
9. Transmit completion returns slots to the free pool and enables the STREAMS write service queue so queued messages can continue.
10. On detach/reset, reject new I/O, prevent further queue callbacks, drain deferred work, stop the device, evacuate outstanding chains, free DMA resources, and call virtio_fini() in the framework-prescribed order.

This architecture separates interrupt completion from STREAMS delivery and bounds memory use. It is a design, not a claim that the current branch has an implemented driver.

## Concurrency and ownership rules

- Define one documented lock order before implementing code. Do not call STREAMS queue routines while holding the VirtIO queue lock or a lock whose priority/context is incompatible with STREAMS.
- Interrupt handlers only poll completed chains, update bounded completion state, and schedule deferred work.
- A receive buffer cannot be reposted until the deferred worker has copied its contents or otherwise released ownership.
- A transmit buffer cannot be reused until the device returns its chain.
- The write service procedure must stop when no transmit slot is available and must be re-enabled by completion.
- qprocsoff() and queue-private state teardown must be coordinated so no service procedure can access freed instance state.
- Deferred work must be drained before freeing instance state, DMA mappings, or STREAMS queues.
- Device-controlled completion lengths must be checked against the actual DMA buffer size.
- Handle partial completions, queue starvation, host disconnect, reset, allocation failure and detach with I/O pending.
- Never trust host-provided input as a privileged command channel.

## Build and licensing

The eventual implementation needs a driver source directory, module registration, object-list integration, packaging metadata and a man page or equivalent documentation. Select paths by following current illumos build conventions and verify them with the actual build system before committing code.

New Siphu-authored files may use the Siphu BSD-3-Clause licence. Existing illumos CDDL files and third-party bhyve code retain their original licences. Do not copy bhyve implementation code into the driver without a separate provenance and licence review.

## Exit criteria

Before the first kernel source commit:
- cite and pin the VirtIO specification revision and relevant console sections;
- confirm device ID matching and exact queue/feature definitions;
- confirm the exact client framework API in the target gate;
- review a real in-tree VirtIO client driver using that API;
- review STREAMS driver conventions and relevant qinit/put/service/close contracts;
- finalise lock ordering, deferred-work cancellation and DMA ownership;
- confirm module build integration paths.

The driver is complete only after it builds in a full illumos gate build and passes the functional and failure tests in TEST-PLAN.md.
