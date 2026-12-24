# Siphu driver design template

Copy this document for each proposed driver.

## Summary

- Driver name:
- Device class:
- Protocol/specification:
- Target PCI or USB vendor/device IDs:
- Supported revisions:
- Maintainer:
- Proposed licence:
- Upstream driver or code considered:

## Problem statement

Describe the exact hardware that is not supported or the concrete defect in
an existing driver. Include logs and device identifiers. Do not begin with a
generic claim that a device family needs support.

## Existing implementation audit

List relevant illumos frameworks, existing drivers, distribution patches,
and prior ports. Explain why extending an existing driver is or is not
appropriate.

## Architecture

Describe the driver attachment model, subsystem framework, device state,
data paths, control paths and user-visible interfaces.

## Safety and correctness

Document:

- DMA allocation, mapping, alignment and synchronisation;
- interrupt setup, context and teardown;
- lock ordering and callback rules;
- timeouts, reset and recovery;
- detach and hotplug behaviour;
- malformed or hostile device responses;
- resource exhaustion and memory pressure;
- suspend/resume and power management, where applicable.

## Testing

Provide a reproducible test environment, exact device model and revision,
system build, commands, expected output, failure injection and regression
tests. Include a QEMU profile when the device can be emulated.

## Acceptance criteria

A driver is complete only when it builds in the supported illumos build
environment, attaches to the intended device, passes functional and failure
tests, cleans up correctly, and has reviewed licence provenance.
