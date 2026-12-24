# VirtIO console guest-driver design investigation

Status: design proposal only. No kernel driver has been implemented.

## Objective

Add a guest-side VirtIO console client to illumos so a Siphu guest can exchange console input and output with a hypervisor-provided VirtIO console device. The first version should support exactly one console port. Multiport control queues, named ports and dynamic port creation are later work.

## Source findings

- The shared guest transport is in `usr/src/uts/common/io/virtio/`; the client API and lifecycle guidance are in `virtio.h`.
- The framework supports feature negotiation, queue allocation, descriptor chains, DMA synchronisation, polling, interrupts and teardown.
- The framework's own header calls the interface uncommitted. A client must therefore be developed against a pinned illumos source revision and reviewed whenever that interface changes.
- The illumos tree has `usr/src/cmd/bhyve/common/pci_virtio_console.c`. This is a bhyve host-side device emulator, not a guest-side kernel driver. It is useful as a protocol implementation reference, but it is not reusable guest driver code.
- VirtIO console is device type 3. The standard single-port data queues are receive queue 0 and transmit queue 1 from the guest driver's perspective. Multiport adds control receive and transmit queues, followed by per-port data queues.

## Scope for version 1

In scope:
- Match the VirtIO console PCI device.
- Initialise through the existing illumos VirtIO framework.
- Negotiate only features actually implemented by the driver.
- Support one console port with receive and transmit queues.
- Deliver host-to-guest bytes to a suitable illumos character/terminal interface.
- Send guest output to the host.
- Handle queue completion, buffer replenishment, device reset and detach safely.
- Provide a testable QEMU configuration and documented manual test.

Out of scope:
- Multiport feature and control queue protocol.
- Dynamic port add/remove and port naming.
- Console resize events.
- Emergency write feature.
- Graphics terminal emulation.
- Claiming the device as the system boot console before the normal console framework integration is understood.

## Proposed architecture

1. PCI attach identifies the device and calls `virtio_init()`.
2. The client reads device configuration and advertised feature bits, then negotiates only the minimal supported feature set. The initial implementation should not negotiate multiport.
3. Allocate receive queue 0 and transmit queue 1 using the shared framework. Queue sizes and descriptor limits must be bounded and checked.
4. Allocate DMA-safe receive buffers, synchronise them for device access, append them to receive chains and submit them.
5. On receive completion, synchronise the buffer for CPU access, validate the reported length against buffer capacity, deliver available bytes to the selected character/TTY layer, then clear and repost the chain.
6. On transmit, copy or safely reference bounded output buffers, synchronise for device access, submit chains and reclaim them on completion.
7. On detach/reset, stop new I/O, prevent further callbacks, drain or cancel outstanding work according to framework guarantees, free chains and DMA resources, and call `virtio_fini()` in the required order.

This is a conceptual flow, not a claim that the current framework exposes every operation in precisely this form. Confirm each call and context against the target revision before coding.

## Character-device integration decision

Do not invent a public device node or claim boot-console support yet. First inspect illumos character/STREAMS and terminal drivers to choose the least invasive interface. The first milestone can be a private test endpoint or a conventional character device if that fits existing driver practice. Boot-console integration should be a separate design because early boot ordering and console selection are distinct from ordinary runtime I/O.

The user-visible interface must define blocking/nonblocking reads, write semantics, EOF/disconnect behaviour, buffer limits, poll/select support, permissions and multiple-open behaviour.

## Concurrency and failure requirements

- Interrupt handlers must do only work permitted in interrupt context; defer terminal delivery and potentially sleeping work.
- Protect queue and instance state with a documented lock order.
- Do not hold driver locks while calling into terminal/STREAMS code unless the relevant locking contract explicitly permits it.
- Handle partial receive and transmit completions.
- Bound memory use and reject invalid lengths.
- Replenish receive buffers without unbounded allocation in interrupt context.
- Handle host disconnect, device reset, queue starvation and detach while I/O is pending.
- Do not assume a queue completion means the peer application consumed the bytes.
- Do not trust host-provided input as a privileged command channel.

## Build and licensing

The eventual implementation will need a driver source directory, module registration, object-list integration, packaging metadata and a man page or equivalent documentation. These paths must be selected by following current illumos conventions and checked with the actual build system before committing code.

New Siphu-authored files may use the Siphu BSD-3-Clause licence. Existing illumos CDDL files and third-party bhyve code retain their original licences. Do not copy bhyve implementation code into the driver without a separate provenance and licence review.

## Exit criteria

The design is ready for implementation only after:
- the target VirtIO specification revision and relevant console sections are cited;
- the exact queue and feature definitions are confirmed;
- a character/TTY integration choice is documented;
- the framework API and callback contexts are mapped to the target source revision;
- attach, detach, reset, interrupt, DMA and error paths are reviewed;
- the QEMU test configuration is reproducible.

The driver is complete only after it builds in a full illumos gate build and passes the functional and failure tests in `TEST-PLAN.md`.
