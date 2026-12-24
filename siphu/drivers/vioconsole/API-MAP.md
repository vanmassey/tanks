# VirtIO console implementation API map

Status: source-level implementation review. This is not a driver implementation
and does not claim that the design has compiled or run.

Target source revision: the illumos-gate revision at the head of
`siphu/virtio-console-qemu-harness`. Re-check this map if the VirtIO framework
header changes; illumos explicitly describes this client interface as
uncommitted.

## Queue layout and direction

The first implementation is a single-port VirtIO console client:

| Queue | Guest role | Descriptor direction |
|---|---|---|
| 0 | Host-to-guest receive | `VIRTIO_DIR_DEVICE_WRITES` |
| 1 | Guest-to-host transmit | `VIRTIO_DIR_DEVICE_READS` |

Do not allocate the multiport control queues or negotiate the multiport feature
in version 1. Confirm the queue layout against the VirtIO console specification
revision selected for implementation before committing the driver.

## Framework lifecycle

1. In attach, call `virtio_init(dip)`. Abort if it returns `NULL`.
2. Call `virtio_init_features()` with only features the implementation
   actually supports. The initial single-port driver should not advertise
   multiport. The framework negotiates common transport features on behalf of
   the client.
3. Allocate receive queue 0 and transmit queue 1 with
   `virtio_queue_alloc()`. The final argument is the maximum number of DMA
   cookies accepted by a chain, not the number of buffers in the queue.
4. Allocate bounded DMA buffers and chains before completing initialisation.
5. Call `virtio_init_complete()` after queue configuration is finished.
6. Initialise locks used by interrupt handlers with
   `virtio_intr_pri(vio)`.
7. Enable interrupts only after all callback-visible state and receive buffers
   are ready.

Relevant declarations and lifecycle requirements are in
`usr/src/uts/common/io/virtio/virtio.h`.

## Receive path

- Allocate a chain from queue 0 with `virtio_chain_alloc()`.
- Append the DMA cookie with direction `VIRTIO_DIR_DEVICE_WRITES`.
- Synchronise the DMA mapping with `virtio_dma_sync(...,
  DDI_DMA_SYNC_FORDEV)` before `virtio_chain_submit()`.
- In the queue interrupt handler, poll until `virtio_queue_poll()` returns
  `NULL`. One interrupt may represent several completed chains.
- Synchronise each returned buffer with `DDI_DMA_SYNC_FORCPU`.
- Validate `virtio_chain_received_length()` against the actual buffer size
  before exposing bytes to another subsystem.
- Do not call a potentially sleeping terminal/STREAMS path from interrupt
  context. Hand completed data to a bounded deferred-work mechanism.
- Clear and repost the returned chain only after its previous data has been
  consumed or copied into separately owned storage.

## Transmit path

- Copy user/terminal data into bounded driver-owned DMA storage. Do not retain
  a caller's transient buffer for asynchronous device access.
- Append the DMA cookie to a queue-1 chain with direction
  `VIRTIO_DIR_DEVICE_READS`.
- Synchronise for device access, submit, and reclaim the chain only after
  `virtio_queue_poll()` returns it.
- Define and test behaviour for partial completions, queue exhaustion,
  close during pending I/O, and host disconnect.

## Teardown

The framework header documents this order for outstanding asynchronous work:

1. Stop accepting new I/O and prevent deferred callbacks from touching freed
   state.
2. Disable interrupts.
3. Call `virtio_shutdown()` when outstanding chains need to be forcibly
   returned.
4. Retrieve returned chains with `virtio_queue_evacuate()`.
5. Free chains and DMA allocations after the device has stopped using them.
6. Call `virtio_fini()` and then release the remaining driver state.

The exact locking and taskq-drain order must be designed against the final
implementation. Do not free a buffer while a queue, interrupt handler, taskq,
or open endpoint can still reference it.

## Decisions still required before kernel code

- Choose the least invasive character/TTY integration after inspecting the
  current illumos STREAMS and terminal conventions.
- Define open/close, read/write, poll, permissions, buffering, disconnect and
  multiple-open semantics.
- Confirm the exact VirtIO console feature bits and queue layout against the
  selected specification revision.
- Decide whether receive delivery uses a taskq or another established deferred
  execution mechanism.
- Define reset and detach coordination for outstanding readers, writers and
  deferred work.
- Add module build integration and packaging only after the driver source and
  lifecycle are reviewed.

## Review boundary

The existing `usr/src/cmd/bhyve/common/pci_virtio_console.c` is a host-side
device emulator. It is a protocol reference, not guest driver code to copy.
Keep its licence and provenance separate.

New Siphu-authored documentation and implementation may use BSD-3-Clause.
Existing illumos files remain under their original licences, principally CDDL.
