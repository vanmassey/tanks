# Siphu VirtIO RNG test plan

Status: planned; no driver implementation is currently available to test.

## Test environment

Use a disposable QEMU guest and a known illumos build. Start with a serial
console and a small test disk. Keep the host random backend explicit so the
test is reproducible.

Example QEMU device configuration:

```sh
-object rng-random,filename=/dev/urandom,id=hostrng \
-device virtio-rng-pci,rng=hostrng,max-bytes=1024,period=1000
```

The full QEMU command must also specify the machine type, firmware, CPU,
memory, disk, network device, serial console and guest image. Record the
QEMU version and exact command line with every test run.

## Baseline before driver installation

1. Boot the unmodified Siphu/illumos image.
2. Record `prtconf -pv` and `prtconf -D`.
3. Confirm the VirtIO RNG PCI device is enumerated.
4. Confirm no driver is bound to the device.
5. Record the kernel random subsystem state using supported diagnostics.
6. Save the boot log.

## Functional tests after implementation

1. Attach: driver binds to the expected VirtIO device type.
2. Queue setup: queue 0 is allocated and receive buffers are submitted.
3. Data delivery: completions arrive and valid lengths are observed.
4. DMA correctness: received data is synchronised before CPU reads.
5. Queue replenishment: completed buffers are returned to the device.
6. Entropy accounting: received bytes are mixed with zero entropy credit.
7. Sustained operation: no leaks, hangs, panics or queue starvation.
8. Reboot: the guest boots and the driver attaches again.
9. Detach: where supported by the virtual hardware, detach completes without
   outstanding DMA or callbacks.

## Failure tests

- Host RNG backend unavailable at guest boot.
- Device returns zero bytes.
- Device returns a short completion.
- Device returns a completion length larger than the posted buffer.
- Device reset while requests are outstanding.
- Repeated attach/detach cycles.
- Guest shutdown while work is queued.
- Queue allocation or DMA allocation failure.
- Interrupt allocation failure.
- Device removed or made unavailable by the hypervisor.

Where QEMU cannot safely inject a particular malformed completion, use a
separate unit-test harness for the validation logic. Do not corrupt live
kernel memory or use arbitrary host-side memory writes as a test method.

## Reporting

For each run record:

- source commit and build identifier;
- QEMU version and complete command line;
- device model and PCI IDs;
- test case and expected result;
- actual result;
- kernel log excerpt;
- whether the test was repeated;
- known limitations.

A test is PASS only when its expected behaviour is observed. Compilation
alone is not a functional test.
