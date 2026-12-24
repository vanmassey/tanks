# Siphu audit: existing illumos viorand provider

Status: source audit completed; one targeted resubmission fix proposed in this
branch. The change has not been compiled or run in an illumos guest.

## Finding

Siphu does not need a new VirtIO RNG driver. illumos already ships the
`viorand` kernel module as a Kernel Cryptographic Framework (KCF) random
provider.

Relevant upstream files:

- `usr/src/uts/common/crypto/io/viorand.c`: provider implementation.
- `usr/src/uts/intel/viorand/Makefile`: module build and linkage.
- `usr/src/uts/common/Makefile.files`: `VIORANDPROV_OBJS` object list.
- `usr/src/uts/intel/Makefile.intel`: `viorand` kernel module registration.
- `usr/src/uts/common/io/virtio/virtio.h`: public VirtIO client API.
- `usr/src/uts/common/io/virtio/virtio_main.c`: queue and chain lifecycle.

The provider registers a `crypto_random_number_ops_t` implementation with
KCF. KCF can select it as a random-number provider. This is a better
integration than adding a second random device or feeding bytes into a
separate userland interface.

## Confirmed resubmission defect

The existing driver supports partial/short completions. In
`viorand_process_data()`, if a completion supplies fewer bytes than the
request needs, the driver advances the output pointer and calls
`viorand_submit_request()` again using the same VirtIO chain.

The VirtIO framework does not automatically reset a completed chain when
`virtio_queue_poll()` returns it:

1. `virtio_queue_poll()` removes the chain from the in-flight AVL tree and
   records the received length.
2. It does not reset `vic_direct_used` or `vic_indirect_used`.
3. `virtio_chain_append_impl()` rejects another descriptor when the relevant
   used count has reached capacity.
4. `virtio_chain_clear()` is the API that releases direct descriptors or
   resets the indirect descriptor list.

The viorand queue is allocated with `max_segs = 1`. Whether the framework
uses a direct descriptor or an indirect descriptor, the chain has capacity
for only one data descriptor. After the first completion, attempting to append
the next partial-read descriptor without clearing the chain can therefore
fail. The provider then reports `CRYPTO_HOST_MEMORY` for a request that could
have been completed by another queue submission.

## Branch change

This branch adds `virtio_chain_clear(rb->rb_chain)` at the start of
`viorand_submit_request()`. The helper is used for both initial submissions
and partial-completion resubmissions. At both call sites the chain is not
in-flight: it is newly allocated or has just been returned by
`virtio_queue_poll()`.

This is a narrow lifecycle correction. It does not change the VirtIO
protocol, KCF interface, provider selection, DMA attributes, or entropy policy.

## Additional review points

These are not claimed as defects; they require testing or maintainer review:

- Verify the provider's suspend/resume and detach policy on supported
  illumos distributions.
- Review the use of the global `virtio_registered` detach guard.
- Review zero-length requests and provider callback semantics.
- Exercise concurrent KCF requests and buffer-pool exhaustion.
- Exercise short completions, including multiple short completions for one
  request.
- Confirm that DMA buffers are synchronised before CPU access and before
  device submission.
- Confirm module unload and device removal are handled as intended.

## Licence

The modified upstream file retains its original CDDL header. This patch does
not relicense `viorand.c` under BSD-3-Clause. BSD-3-Clause applies only to
separate original Siphu files that explicitly identify that licence.
