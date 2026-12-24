# VirtIO console implementation API map

Status: source-level implementation review. No driver implementation or successful
build/test is claimed.

Target source revision: the illumos-gate revision at the head of
siphu/virtio-console-qemu-harness. Re-check this map if the VirtIO framework
changes; virtio.h explicitly describes the client interface as uncommitted.

## In-tree reference implementations

Use these files as the authoritative local examples:

- usr/src/uts/common/io/vioblk/vioblk.c: VirtIO client attach, feature
  negotiation, queue allocation, DMA request pools, completion polling,
  interrupt-priority mutex initialisation and teardown.
- usr/src/uts/common/io/vioif/vioif.c and vioif_rx.c: multi-queue client
  patterns, taskq creation, receive processing and interrupt handling.
- usr/src/uts/common/io/pts.c: STREAMS character-driver registration,
  qinit/streamtab setup, open/close lifecycle and qprocson/qprocsoff usage.
- usr/src/uts/common/io/virtio/virtio.h: public client API and lifecycle rules.

Do not include virtio_impl.h from a client driver. It is framework-private.
Do not copy the bhyve console emulator into the guest driver.

## Queue layout and direction

The first implementation is a single-port VirtIO console client:

| Queue | Guest role | Descriptor direction |
|---|---|---|
| 0 | Host-to-guest receive | VIRTIO_DIR_DEVICE_WRITES |
| 1 | Guest-to-host transmit | VIRTIO_DIR_DEVICE_READS |

Do not allocate the multiport control queues or negotiate multiport in version 1.
The device type and queue layout must be checked against the selected VirtIO
console specification revision before source implementation.

## Framework lifecycle

1. In attach, call virtio_init(dip). Abort if it returns NULL.
2. Negotiate only features the implementation actually supports. The initial
   byte-stream endpoint does not need multiport, resize, emergency-write or
   other optional console features.
3. Allocate receive queue 0 and transmit queue 1 with virtio_queue_alloc().
   The final argument is the maximum number of DMA cookies accepted by a chain,
   not the number of buffers in the queue.
4. Allocate bounded DMA buffers and chains before completing initialisation.
5. Call virtio_init_complete() after queue configuration is finished.
6. Initialise locks used by interrupt handlers with virtio_intr_pri(vio).
7. Enable interrupts only after all callback-visible state and receive buffers
   are ready.

The in-tree vioblk client follows this general order. vioif demonstrates why
the driver must also account for taskq lifecycle and interrupt sharing.

## Receive path

- Allocate a chain from queue 0 with virtio_chain_alloc().
- Append the DMA cookie with direction VIRTIO_DIR_DEVICE_WRITES.
- Synchronise the DMA mapping for device access before virtio_chain_submit().
- In the queue interrupt handler, poll until virtio_queue_poll() returns NULL.
  One interrupt may represent several completed chains.
- Synchronise each returned buffer for CPU access.
- Validate virtio_chain_received_length() against the actual buffer size.
- Record completion in bounded per-instance state and schedule deferred work.
  Do not deliver to STREAMS from interrupt context.
- The deferred worker copies completed bytes into bounded M_DATA messages,
  delivers them upstream, and only then recycles/reposts the receive buffer.
- If upstream flow control prevents delivery, retain only bounded data and
  stop reposting or otherwise apply a documented backpressure policy. Never
  allocate an unbounded queue of mblk_t messages.

## Transmit path

- The STREAMS write service procedure takes M_DATA messages and copies bounded
  chunks into driver-owned DMA slots.
- Append each DMA cookie to a queue-1 chain with direction
  VIRTIO_DIR_DEVICE_READS.
- Synchronise for device access and submit.
- Retain the source mblk until all bytes copied from it have been accounted
  for. Preserve byte order across multiple slots.
- Reclaim a slot only after virtio_queue_poll() returns its chain.
- On completion, free/recycle the slot and enable the STREAMS write service
  queue so queued messages can resume.
- Define behaviour for partial completions, queue exhaustion, close during
  pending I/O and host disconnect.

## STREAMS endpoint

The selected interface is an ordinary STREAMS character driver, informed by
pts.c but without copying its pseudo-terminal pairing model.

- Read-side data is delivered as M_DATA.
- Write-side M_DATA is queued and consumed by the service procedure.
- Use normal STREAMS flow control and bounded queues.
- Version 1 permits one open stream per device instance; reject a second open
  with EBUSY.
- Handle M_FLUSH using normal STREAMS queue-flush conventions.
- Do not claim SO_ISTTY or full terminal semantics until the appropriate
  terminal line-discipline modules have been tested.
- The endpoint is a byte stream, not a terminal emulator or boot console.

## Kernel build and package registration

The existing VirtIO clients establish the required build and packaging pattern:

- Source: usr/src/uts/common/io/vioconsole/vioconsole.c and vioconsole.h.
- Module Makefile: usr/src/uts/intel/vioconsole/Makefile, following
  usr/src/uts/intel/vioblk/Makefile and linking against misc/virtio.
- Object list: add VIOCONSOLE_OBJS = vioconsole.o to
  usr/src/uts/common/Makefile.files.
- Package manifest: usr/src/pkg/manifests/driver-serial-vioconsole.p5m.
- Manual: usr/src/man/man4d/vioconsole.4d.

The PCI alias convention is visible in the existing vioblk package manifest.
VirtIO console is device type 3, so the legacy/transitional alias is
pci1af4,1003 and the modern alias is pci1af4,1043,p. Confirm these against
the selected specification revision and QEMU device model before packaging.

## Teardown

The framework header documents the following approach for outstanding work:

1. Stop accepting new I/O and prevent deferred callbacks from touching freed
   state.
2. Disable interrupts or otherwise stop new completion callbacks according to
   the framework lifecycle.
3. Use virtio_shutdown() when outstanding chains need to be forcibly returned.
4. Retrieve returned chains with virtio_queue_evacuate().
5. Drain deferred work and STREAMS service activity before freeing instance
   state.
6. Free chains and DMA allocations after the device has stopped using them.
7. Call virtio_fini() and release remaining driver state in the order required
   by the framework.

Do not free a buffer while a queue, interrupt handler, taskq, service procedure
or open endpoint can still reference it. Follow the teardown pattern in the
current in-tree clients, adapting it for the additional STREAMS lifetime.

## Remaining checks before kernel source

- Pin the exact VirtIO specification revision and cite the console device
  configuration, queue layout and feature definitions.
- Confirm the STREAMS open/close and flow-control state machine.
- Define lock ordering, deferred-work cancellation and detach with active I/O.
- Confirm the module build and packaging paths with a full gate build.

New Siphu-authored files may use BSD-3-Clause. Existing illumos files and
third-party code retain their original licences.
