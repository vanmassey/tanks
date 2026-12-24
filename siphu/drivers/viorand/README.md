# Existing illumos VirtIO random provider

illumos already provides the `viorand` KCF random provider. Siphu will audit
and improve that driver rather than create a duplicate VirtIO RNG module.

- [Source audit and identified issue](AUDIT.md)
- [Short-completion regression plan](TEST-PLAN.md)

A narrow chain-reset change is present in the Siphu development branch. It is
not yet built or functionally tested.
