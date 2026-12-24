# Siphu VirtIO RNG driver design

Status: design proposal; not implemented or tested.

## Purpose

Provide an illumos client driver for the VirtIO random-number device (VirtIO
device type 4) using the existing illumos VirtIO transport framework. The
driver must not implement PCI capability discovery, virtqueue rings, DMA
mapping, or interrupt allocation independently.

The initial target is QEMU/KVM's `virtio-rng-pci` device. The driver is
intended to make host-provided random bytes available to the existing illumos
kernel random subsystem.

## Security boundary

A VirtIO RNG device supplies bytes from the hypervisor. The guest cannot
independently prove that the host source is unbiased, unpredictable, or
operating correctly. A malicious or broken hypervisor can return repeated,
predictable, or attacker-chosen bytes.

For the first implementation, received bytes must be mixed into the existing
kernel random pool with an entropy estimate of zero. This stirs additional
input into the pool without claiming that the bytes contribute any measured
entropy. Do not increase the entropy estimate based on the number of bytes
received, the host's claim, or a successful device response.

The implementation must use the public kernel interface declared by
`<sys/random.h>`, after confirming the exact semantics in the matching
illumos source revision. It must not create a new random device, replace the
kernel CSPRNG, or expose raw host bytes through a new userland interface.

Any future policy that credits entropy requires a separate security review,
a clearly documented trust model, and explicit administrator control. It is
not part of this initial driver.

## VirtIO protocol

- VirtIO device type: 4 (random number generator).
- Queue: one receive queue, queue index 0.
- Device-specific configuration: none required for the basic device.
- Driver feature negotiation: no optional device feature is required for the
  basic implementation.
- Data direction: each submitted descriptor is writable by the device.
- Completion: the device returns a used descriptor and a byte count.

Use the device type and queue semantics from the applicable VirtIO
specification revision. Do not invent a private wire protocol.

## illumos integration

Use the public client API in `usr/src/uts/common/io/virtio/virtio.h`:

1. Call `virtio_init()` during attach.
2. Inspect and negotiate only supported features with
   `virtio_init_features()`.
3. Allocate queue 0 with `virtio_queue_alloc()`.
4. Allocate DMA-safe receive buffers through the VirtIO DMA helpers.
5. Build one-descriptor writable chains using
   `virtio_chain_alloc()`, `virtio_chain_append()`, and
   `virtio_chain_submit()`.
6. Complete framework initialisation with `virtio_init_complete()`.
7. In the queue interrupt handler, poll until `virtio_queue_poll()`
   returns NULL, validate the returned length, synchronise DMA for CPU access,
   mix the received bytes into the kernel random pool with zero entropy credit,
   reset and resubmit the chain.
8. During detach, stop new submissions, disable interrupts, drain or cancel
   outstanding work, free chains and DMA memory, and call `virtio_fini()`
   in the documented order.

The exact signatures and ownership rules must be checked against the
`virtio.h` and existing client-driver examples at the target commit before
coding. Do not use private definitions from `virtio_impl.h`.

## Concurrency and lifecycle

The driver must define an explicit state machine:

- ATTACHING: resources are being allocated; interrupts are not enabled.
- RUNNING: completed buffers may be consumed and resubmitted.
- STOPPING: no new buffers may be submitted; interrupt callbacks are drained.
- DETACHED: all queues, DMA mappings, mutexes and framework resources are
  released.

The interrupt handler must do bounded work and must not sleep. If random-pool
mixing or buffer replenishment cannot safely occur in interrupt context, use
a taskq with a bounded work queue. Prevent unbounded task creation and ensure
detach waits for queued work to finish.

Do not hold a driver mutex while calling into code that can re-enter the
driver through the VirtIO framework unless the lock ordering is proven safe.
Use the interrupt priority returned by `virtio_intr_pri()` when initialising
a mutex used by the queue interrupt handler.

## Input validation

- Reject a completion length larger than the posted buffer.
- Do not read bytes beyond the returned length.
- Treat zero-length completions as no data, not as an error that wedges the
  queue.
- Handle repeated completions and queue starvation without leaking chains.
- On device reset or removal, stop resubmission and unwind safely.
- Never log received random bytes.
- Never expose the received buffer contents through debug output or kstats.

## Observability

Expose counters only: bytes received, completions, zero-length completions,
invalid-length completions, resubmissions, and device errors. Do not expose
buffer contents or claim an entropy estimate.

## Build and packaging

The first implementation should live as a Siphu-maintained driver proposal
until its build integration, module naming, dependency metadata and licensing
boundary have been reviewed. Do not edit upstream illumos Makefiles merely to
make an unbuilt prototype appear integrated.

The driver must identify its own licence explicitly. If it is maintained as
original Siphu code under BSD 3-Clause, do not copy CDDL source into it.
Any eventual upstream contribution or integration must retain all upstream
licence notices and satisfy the target tree's contribution requirements.

## Completion criteria

The driver is not complete until it:

- builds against the exact Siphu illumos source revision;
- attaches to QEMU's VirtIO RNG device;
- receives and validates data without queue leaks;
- survives repeated attach/detach and guest reboot;
- handles device reset and malformed completion lengths;
- passes static analysis and code review;
- does not falsely credit entropy;
- has a reproducible QEMU test profile and logs.
