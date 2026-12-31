# Mechanical CAD adapters (`cad/`)

This directory will hold parametric, 3D-printable mechanical mounting adapters for installing a BeagleBone Black (`AM3358`) inside a donor Dreame L20 Ultra (`R2253B`) chassis, along with the **Shuttle Bay** physical charging dock and parking pad.

## Status

No parametric CAD source models are merged on `main` yet.

## Planned adapters (not yet implemented)

- **BeagleBone Black standoff tray:** Internal mounting plate adapting the stock mainboard mounting bosses inside the Dreame L20 Ultra (`R2253B`) chassis to the BeagleBone Black board footprint and clearance envelope.
- **Front bumper UVC camera bracket:** Mounting adapter positioning a forward-facing UVC camera cleanly relative to the mechanical bumper travel envelope.
- **Shuttle Bay charging pad:** Low-profile physical charging dock and parking pad providing wheel alignment geometry and charging contact registration for the Dreame L20 Ultra (`R2253B`) chassis.

## Conventions

- Commit parametric CAD source files and measurement notes; write generated mesh and exchange exports (`*.step`, `*.stl`, `*.3mf`) into gitignored `build/` rather than committing generated binaries.
- Derive every mounting dimension from direct physical chassis measurements and published board mechanical drawings.

## Licence

Files under `cad/` are licensed under the CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`). See [../LICENSE-HARDWARE](../LICENSE-HARDWARE).
