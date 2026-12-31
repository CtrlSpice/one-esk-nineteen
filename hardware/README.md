# Electrical interface specifications (`hardware/`)

This directory will hold clean-room electrical interface and pinout specifications for connecting a BeagleBone Black (`AM3358`) to the subsystems of a donor Dreame L20 Ultra (`R2253B`) chassis and its **Shuttle Bay** physical charging dock.

## Status

No bench-verified pinouts, harness diagrams, or electrical interface tables are merged on `main` yet.

## Planned interface specifications (not yet implemented)

- **`4S` power distribution:** Battery rail interface for the donor `4S` (`14.4 V` nominal) Li-ion pack, main fusing/isolation, motor supply path, and regulated logic power for the BeagleBone Black and `3.3 V` peripherals.
- **Shuttle Bay charging dock interface:** Low-profile charging contact polarity, reverse-current protection, dock-presence sensing, and `4S` constant-current/constant-voltage (`CC/CV`) charging path interface between the **Shuttle Bay** pad and the chassis battery charging rail.
- **Dual brushed DC motor driver interface:** PWM, direction, brake/coast, and fault-signalling connections between the BeagleBone Black and the left and right wheel drive motors.
- **Hall quadrature encoder inputs:** `3.3 V`-safe A/B quadrature channel conditioning and BeagleBone Black eQEP or PRU input pin assignments for both drive wheels.
- **Mechanical bumper switches:** Pull-up/debouncing and active-state wiring for the chassis bumper switches feeding the software safety interlock.
- **`3.3 V` LiDAR UART interface:** Logic-level serial RX/TX, motor drive/enable, and power connections for the 360-degree LiDAR turret.

## Clean-room provenance

Document only specifications confirmed from component datasheets and physical bench probing of donor hardware. Do not commit proprietary vendor schematics, firmware dumps, or copied vendor documentation.

## Licence

Files under `hardware/` are licensed under the CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`). See [../LICENSE-HARDWARE](../LICENSE-HARDWARE).
