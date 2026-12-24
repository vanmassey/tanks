# viorand short-completion regression plan

Status: planned; the branch fix has not yet been compiled or tested.

## Required regression

Exercise a KCF random request whose requested output length is larger than
the number of bytes returned in the first VirtIO completion.

Expected sequence:

1. KCF calls the viorand provider with a request buffer.
2. viorand submits a writable buffer to VirtIO queue 0.
3. The device completes the descriptor with a non-zero length smaller than
   the requested length.
4. viorand copies only the returned bytes and advances the output pointer.
5. viorand clears the completed chain's descriptor bookkeeping.
6. viorand appends and submits a fresh descriptor for the remaining bytes.
7. One or more later completions finish the request.
8. KCF receives exactly one successful completion notification.
9. No descriptor, DMA mapping, or request buffer is leaked.

## Test cases

- Full completion: one completion supplies the entire requested length.
- Single short completion: first completion is short; second completes it.
- Multiple short completions: request completes over several queue returns.
- Zero-length completion: no bytes are copied; the request must not read
  uninitialised DMA contents or corrupt chain state.
- Queue pressure: concurrent requests exhaust the provider's buffer pool and
  are correctly queued or rejected according to KCF semantics.
- Device reset: outstanding requests fail cleanly and resources are reclaimed.
- Repeated attach and detach: no stale chain or DMA state survives.
- Reboot: provider registers and services requests after a fresh boot.

## Suggested QEMU setup

Use QEMU's VirtIO RNG device with a deliberately low rate limit to encourage
short deliveries. The exact QEMU behaviour must be observed; a rate limit is
not by itself proof that the guest receives partial descriptor completions.

Example device backend:

```sh
-object rng-random,filename=/dev/urandom,id=rng0
-device virtio-rng-pci,rng=rng0,max-bytes=32,period=1000
```

The test must issue a KCF random request larger than 32 bytes and capture
provider/kernel diagnostics. If QEMU aggregates data and returns the full
request in one completion, use a deterministic fake VirtIO device or a
dedicated test harness to force the partial-completion path.

## Acceptance

The fix is accepted only after:

- the exact source revision builds successfully;
- the short-completion test fails on the unpatched code for the expected
  descriptor-capacity reason;
- the same test passes with the chain reset in place;
- full-length and multiple-short-completion cases pass;
- no panic, leak, stale descriptor, or duplicate KCF notification occurs;
- the source change passes illumos style and code review.
