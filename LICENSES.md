# Licenses

Each component keeps the license of the project it belongs to, and the notices are kept in the files. This is the state
on 2026-11-28, checked file by file on the pinned revisions (updated after the clean-up of the same day). Items marked **OPEN** are not resolved yet.

## freebsd-src (`vmm-nested-16`)

- **FreeBSD files changed by this work** keep their license and notices, mostly BSD-2-Clause. That covers vmm,
  libvmmapi, bhyve and `pmap.c`.
- **Files derived from Project ACRN (Intel)** are under **BSD-3-Clause**: `sys/amd64/vmm/intel/vmx_nested.c`,
  `vmx_nested.h` and `vmx_vept.c`.
  - Each file keeps ACRN's line "Copyright (C) 2021-2022 Intel Corporation" and the SPDX identifier.
  - Each also has a note saying which ACRN file it derives from, and "Copyright (c) 2026 Marietto" for the changes.
  - Clause 3 applies: Intel's name may not be used to endorse this work.
- **`sys/amd64/vmm/io/ppt_uio.h`**, a new file, is BSD-2-Clause, with its SPDX identifier.
- **`tools/nested`** (scripts, D, C, data) is BSD-2-Clause: `tools/nested/LICENSE`.
- **`docs/`** (reports and data) is CC-BY-4.0: `docs/LICENSE`.
- **`sys/amd64/conf/VMMSNOOP`** is a kernel configuration derived from `GENERIC`, like `GENERIC` itself without a
  license header; its header says where it comes from.

## qemu (`accel-vmm-freebsd-nested`)

- **QEMU** is GPL-2.0, as stated in its `COPYING`; most files are GPL-2.0-or-later. Files not changed here keep their
  headers.
- **OPEN: abhichavali's bhyve accelerator has no copyright or license header.** That covers `target/i386/bhyve/*` and
  `include/system/bhyve.h`.
  - The files are linked into QEMU, so the distributed binary is under GPL-2.0.
  - The license of the source files themselves has to be stated by their author, and this project does not state it
    for them.
- **OPEN: `accel/bhyve/*`.** These 11 files were added by this work as an extended copy of abhichavali's files (same
  names). So they are derived from them, and have the same gap: no header.
- **ARM64 accelerator:**
  - `target/arm/bhyve/bhyve-arm64.c` and `.h`: "Copyright 2026 Marietto", `SPDX-License-Identifier: GPL-2.0-or-later`.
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
