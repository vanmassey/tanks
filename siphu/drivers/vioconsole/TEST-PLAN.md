# VirtIO console test plan

Status: planned. No guest driver or passing test results are claimed.

## Test environment

Use a QEMU guest with a VirtIO console device and a host-side character backend. Record the exact QEMU version, machine type, firmware, device model, guest kernel revision, RAM and command line. Keep a known-good serial console available for diagnostics; do not make VirtIO console the only recovery path during development.

## Functional tests

1. Device discovery: the driver binds only to a VirtIO console device and rejects unrelated devices.
2. Feature negotiation: the minimal single-port configuration works when multiport and optional features are absent.
3. Host to guest: send printable text, binary bytes and newline variants from the host; verify byte-for-byte delivery to the guest endpoint.
4. Guest to host: write data from the guest endpoint and verify byte-for-byte receipt by the host backend.
5. Bidirectional traffic: send and receive concurrently without corruption or deadlock.
6. Buffer boundaries: test empty writes, one-byte writes, maximum-sized writes and writes larger than the configured limit.
7. Partial completions: verify short receive and transmit completions are handled without losing or duplicating data.
8. Queue replenishment: sustain input long enough to recycle receive buffers repeatedly.
9. Open/close: test repeated opens and closes, multiple opens if supported, and access after close.
10. Reboot: reboot the guest and verify the device can be attached again cleanly.

## Failure and lifecycle tests

- Host backend disconnect and reconnect.
- Host stops reading while guest transmits.
- Host sends input while the guest endpoint is closed.
- Queue exhaustion and delayed completions.
- Device reset while buffers are outstanding.
- Driver detach with active readers and writers.
- Invalid or oversized completion lengths.
- Allocation failure during attach and receive-buffer replenishment.
- Interrupt storm or repeated spurious notification.
- Guest shutdown while I/O is pending.

## Acceptance

A test is passing only when the observed result is recorded with the exact guest revision and QEMU command line. A successful attach alone is not sufficient. No test should require disabling DMA synchronisation, weakening bounds checks or ignoring teardown errors.

The initial release target is a stable single-port runtime console. Multiport, resize events, emergency writes and early boot-console selection require separate tests and acceptance criteria.
