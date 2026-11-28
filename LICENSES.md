# Licenses

Each component keeps the license of the project it belongs to, and the notices are kept in the files. This is the state
on 2026-11-28, checked file by file on the pinned revisions. Items marked **OPEN** are not resolved yet.

## freebsd-src (`vmm-nested-16`)

- **FreeBSD files changed by this work** keep their license and notices, mostly BSD-2-Clause. That covers vmm,
  libvmmapi, bhyve and `pmap.c`.
- **Files derived from Project ACRN (Intel)** are under **BSD-3-Clause**: `sys/amd64/vmm/intel/vmx_nested.c`,
  `vmx_nested.h` and `vmx_vept.c`.
  - Each file keeps ACRN's line "Copyright (C) 2021-2022 Intel Corporation" and the SPDX identifier.
  - Each also has a note saying which ACRN file it derives from, and "Copyright (c) 2026 Marietto" for the changes.
  - Clause 3 applies: Intel's name may not be used to endorse this work.
- **`sys/amd64/vmm/io/ppt_uio.h`**, a new file, is BSD-2-Clause, with its SPDX identifier.
- **OPEN:** some new files have no license header:
  - `sys/amd64/conf/VMMSNOOP`;
  - the 217 files under `tools/nested`: scripts, D, C and data;
  - the 30 reports under `docs/`.

## qemu (`accel-vmm-freebsd-nested`)

- **QEMU** is GPL-2.0, as stated in its `COPYING`; most files are GPL-2.0-or-later. Files not changed here keep their
  headers.
- **OPEN: abhichavali's bhyve accelerator has no copyright or license header.** That covers `target/i386/bhyve/*` and
  `include/system/bhyve.h`.
  - The files are linked into QEMU, so the distributed binary is under GPL-2.0.
  - The license of the source files themselves has to be stated by their author. abhichavali will be asked to add SPDX
    headers; QEMU wants GPL-2.0-or-later for new files.
- **OPEN: `accel/bhyve/*`.** These 11 files were added by this work as an extended copy of abhichavali's files (same
  names). So they are derived from them, and have the same gap: no header.
- **ARM64 accelerator:**
  - `target/arm/bhyve/bhyve-arm64.c` and `.h` say "Copyright 2026 Marietto", but name no license. **OPEN:** add
    `SPDX-License-Identifier: GPL-2.0-or-later`.
  - `target/arm/bhyve/arm64-inc/machine/vmm.h` and `vmm_dev.h` are copies of FreeBSD headers (Mihai Carabas, BSD-2-Clause,
    full notice kept).

## Other repositories

- **kvm-unit-tests** is GPL-2.0 (upstream `COPYRIGHT`). The changes are under the same license.
- **WSL** is MIT (Microsoft). The changes are under the same license.
- **bhyve-nested-strumenti**, with its launchers, tools, kit and reports. The code is BSD-2-Clause (`LICENSE`); reports,
  notes and data are CC-BY-4.0; patches to other projects follow the license of the project they apply to. The details
  are in `LICENSE-DOCS`; both files are in every branch.

## Reference code read but not copied

KVM (GPL) was used as a reference for behaviour: it was run as an L0 to compare against, and its code was read. It was
not copied or translated (see `kit/AI-USAGE.md`).

## Names

Intel, Microsoft, Hyper-V, WSL, FreeBSD and QEMU are named only to describe compatibility. None of these projects or
companies endorses this work.
