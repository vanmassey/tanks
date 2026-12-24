# Superseded: VirtIO RNG design proposal

This initial proposal is superseded. The illumos source tree already contains
`viorand`, a VirtIO random-number provider registered with the Kernel
Cryptographic Framework. Siphu must audit and improve that implementation
rather than create a duplicate driver.

See [the viorand audit](../viorand/AUDIT.md) and
[the regression plan](../viorand/TEST-PLAN.md).

The original proposal is retained as project history only. It is not an
implementation specification.
