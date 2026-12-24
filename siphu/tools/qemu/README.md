# QEMU VirtIO console test harness

The launcher in this directory presents a single VirtIO console port to an
illumos/Siphu guest:

```sh
./run-virtio-console.sh /path/to/guest-disk.qcow2 qcow2
```

The image format defaults to `raw`. Set `QEMU` to select a non-default QEMU
binary. The launcher uses TCG, a q35 machine, two virtual CPUs, 4 GiB RAM, a
VirtIO block disk, and a host-side UNIX socket for the console port. The normal
serial console remains attached to the terminal for diagnostics and recovery.

The script prints the socket path. In another terminal, connect with:

```sh
socat -,raw,echo=0 UNIX-CONNECT:/tmp/siphu-console-....sock
```

Replace the example path with the exact path printed by the launcher. Install
`socat` on the host if it is not already available. Close the client and stop
QEMU with the normal interrupt key sequence when finished.

Important current limitation: this harness only creates the virtual device and
host socket. The guest-side VirtIO console kernel driver has not been
implemented, so successful QEMU startup or a successful socket connection does
not demonstrate guest console input/output. Keep using the serial console as
the boot and recovery path until a driver exists and the functional tests pass.

Record the exact QEMU version, command line, guest revision, machine type,
firmware, RAM and observed device bindings with every test. See
`siphu/drivers/vioconsole/TEST-PLAN.md` for acceptance criteria.
