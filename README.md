# one-esk-nineteen

Open-hardware BeagleBone Black brain transplant, property- and fuzz-verified Blood control core, and OpenTelemetry robotics telemetry for a donor Dreame L20 Ultra (`R2253B`) differential-drive robot chassis.

`one-esk-nineteen` replaces the stock mainboard inside a Dreame L20 Ultra (`R2253B`) chassis with a BeagleBone Black (`AM3358`) mounted on a 3D-printed standoff tray, retaining the chassis wheel motors with Hall quadrature encoders, mechanical bumper switches, `3.3 V` UART 360-degree LiDAR turret, and `4S` (`14.4 V` nominal) Li-ion battery pack. All control math, safety interlocks, and protocol framing stay in pure `caps: []` Blood (`v0.0.26`) packages, keeping Linux/PRU hardware I/O, clocks, and OTLP telemetry export strictly at the edges.

> **Status:** `one-esk-nineteen` is at an early software-first stage. Only the pure differential-drive kinematics and safety-interlock core (`pkg/kinematics`), compile-fail privacy probes, verification Makefile, and Blood `v0.0.26` CI are implemented today, with no LiDAR framing, BeagleBone Black edge runtime, OTLP exporter, CAD geometry, or bench-verified wiring tables yet.

## Implemented and verified today

- **Pure differential-drive kinematics and deadman interlocks (`pkg/kinematics`):** Validated `ChassisLimits` (with bounded track width, wheel speed, and deadman watchdog timeout up to `MAX_WATCHDOG_TIMEOUT_MS`) and `WheelCommand` in Blood `v0.0.26` (`caps: []`, pure package) keep private fields constructed via `ChassisLimits.build` and `ChassisLimits.resolve_command`. Real-time control hot paths are verified zero-allocation via `@budget(max_heap_allocs: 0)` test wrappers (keeping hot functions inlineable), enforce unconditional zero output on emergency stop, bumper contact, future timestamp skew, or watchdog expiry, and symmetrically scale saturated `(linear, angular)` twists so neither wheel exceeds `max_wheel_mm_per_s` while preserving turn curvature.
- **Unit, property, and VM shrinking fuzz suites (`pkg/kinematics/verify_tests.blood`):** Verified through `pkg/verify` and `blood test --fuzz 100` across boundary endpoints, hard wheel speed ceilings, interlock-vs-timestamp precedence, curvature cross-product bounds, unscaled truncation toward zero, sign/mirror symmetries, pure straight and spin-in-place identities, and extreme `i32` overflow corners.
- **Compile-fail privacy probes (`scripts/test-compile-fail.sh`):** Included in `make verify` via `make compile-fail`, inspecting structured `blood check --json` diagnostics to confirm that private struct literals, struct updates, field reads, destructuring patterns, and direct field assignments for `ChassisLimits` and `WheelCommand` are rejected outside `pkg/kinematics` while a positive control compiles cleanly.
- **Continuous verification (`.github/workflows/blood.yml`):** Pinned Blood `v0.0.26` workflow with locked dependency caching running `make verify` on pushes to `main` and pull requests.

## Planned scope (not yet implemented)

The items below are planned software, hardware, CAD, and telemetry work. None of them are implemented yet.

- **Acceleration envelopes and `3.3 V` UART LiDAR packet framing:** Additional pure `caps: []` Blood packages for slew-rate limiting and zero-allocation LiDAR frame parsing.
- **BeagleBone Black (`AM3358`) edge runtime:** Linux and PRU edge adapters driving dual brushed DC wheel motors, decoding Hall quadrature encoders, polling bumper switches, and reading the LiDAR UART stream.
- **OpenTelemetry robotics telemetry:** Edge `OTLP` export of control loops, wheel velocity commands, safety interlock transitions, and sensor diagnostics to [`otel-desktop-viewer`](https://github.com/CtrlSpice/otel-desktop-viewer).
- **Parametric mechanical adapters (`cad/`):** 3D-printable BeagleBone Black internal standoff plate, front bumper UVC camera bracket, and the low-profile **Shuttle Bay** physical charging dock and parking pad derived from physical chassis measurements.
- **Clean-room electrical specifications (`hardware/`):** Bench-verified pinouts and interface notes for `4S` power distribution, the **Shuttle Bay** charging contact and `4S` CC/CV charging path interface, dual brushed DC motor driver wiring, Hall encoder quadrature inputs, bumper switches, and `3.3 V` LiDAR UART.

## Quick start

Requires [Blood `v0.0.26`](https://github.com/anomalyco/blood/releases/tag/v0.0.26), Clang, GNU Make, and `jq`:

```bash
blood pkg fetch
make verify
```

## Contributing policy

Bug reports and technical notes are welcome in GitHub issues, subject to our [Code of Conduct](CODE_OF_CONDUCT.md). This repository does not accept unsolicited external pull requests.

## Licences

- **Software, firmware, simulation, and build tooling:** Apache License 2.0 (`Apache-2.0`). See [LICENSE](LICENSE).
- **Hardware designs and 3D-printable CAD files (`cad/`, `hardware/`):** CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`). See [LICENSE-HARDWARE](LICENSE-HARDWARE).
