# one-esk-nineteen

Open-hardware BeagleBone Black brain transplant, formally verified Blood control core, and OpenTelemetry robotics telemetry for a donor Dreame L20 Ultra (`R2253B`) differential-drive robot chassis.

`one-esk-nineteen` replaces the stock mainboard inside a Dreame L20 Ultra (`R2253B`) chassis with a BeagleBone Black (`AM3358`) mounted on a 3D-printed standoff tray, retaining the chassis wheel motors with Hall quadrature encoders, mechanical bumper switches, `3.3 V` UART 360-degree LiDAR turret, and `4S` (`14.4 V` nominal) Li-ion battery pack. All control math, safety interlocks, and protocol framing stay in pure `caps: []` Blood (`v0.0.26`) packages, keeping Linux/PRU hardware I/O, clocks, and OTLP telemetry export strictly at the edges.

> **Status:** `one-esk-nineteen` is in initial repository bootstrap. Only the project licences, architectural boundaries, and `cad/` and `hardware/` scope documents are merged on `main` today; no Blood control packages, CAD geometry, or edge runtime code are merged on `main` yet.

## Implemented and verified today

- **Dual licensing and governance:** Software, firmware, simulation, and build tooling are licensed under Apache License 2.0 ([LICENSE](LICENSE)); hardware designs and 3D-printable mechanical CAD files under `cad/` and `hardware/` are licensed under CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`, [LICENSE-HARDWARE](LICENSE-HARDWARE)).
- **Architecture and directory scaffolds:** Initial scope and clean-room boundaries for parametric mounting adapters ([cad/README.md](cad/README.md)), electrical interfaces ([hardware/README.md](hardware/README.md)), and repository invariants ([AGENTS.md](AGENTS.md)).

## Planned scope (not yet implemented)

The items below are planned software, hardware, CAD, and telemetry work. None of them are merged on `main` yet.

- **Verified Blood (`v0.0.26`) control core:** Pure `caps: []` packages for differential-drive kinematics, velocity and acceleration envelopes, bumper/emergency-stop/watchdog deadman interlocks (`@budget(max_heap_allocs: 0)` on real-time control hot paths), and `3.3 V` UART LiDAR packet framing, verified with `pkg/verify` property tests, VM shrinking fuzzing, and compile-fail privacy probes.
- **BeagleBone Black (`AM3358`) edge runtime:** Linux and PRU edge adapters driving dual brushed DC wheel motors, decoding Hall quadrature encoders, polling bumper switches, and reading the LiDAR UART stream.
- **OpenTelemetry robotics telemetry:** Edge `OTLP` export of control loops, wheel velocity commands, safety interlock transitions, and sensor diagnostics to [`otel-desktop-viewer`](https://github.com/CtrlSpice/otel-desktop-viewer).
- **Parametric mechanical adapters (`cad/`):** 3D-printable BeagleBone Black internal standoff plate and front bumper UVC camera bracket derived from physical chassis measurements.
- **Clean-room electrical specifications (`hardware/`):** Bench-verified pinouts and interface notes for `4S` power distribution, dual brushed DC motor driver wiring, Hall encoder quadrature inputs, bumper switches, and `3.3 V` LiDAR UART.

## Contributing policy

Bug reports and technical notes are welcome in GitHub issues, subject to our [Code of Conduct](CODE_OF_CONDUCT.md). This repository does not accept unsolicited external pull requests.

## Licences

- **Software, firmware, simulation, and build tooling:** Apache License 2.0 (`Apache-2.0`). See [LICENSE](LICENSE).
- **Hardware designs and 3D-printable CAD files (`cad/`, `hardware/`):** CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`). See [LICENSE-HARDWARE](LICENSE-HARDWARE).
