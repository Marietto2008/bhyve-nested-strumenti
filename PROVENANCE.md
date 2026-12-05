# Provenance

Facts collected on 2026-11-28 from the GitHub API (fork relations, merge bases, commit metadata) and from the
files themselves; the freebsd-src rows and the notes marked 2026-12-05 were updated that day. Hashes are full; the short forms in the text are the first 12 characters.

## Repositories and branches

| Repository | Branch | Head | Built on |
|---|---|---|---|
| `Marietto2008/freebsd-src` | `vmm-nested-16` (reference) | `bdd5cedfd56e7e510c5a5b0857438b3e1e367b54` (2026-12-05) | same tree as the next row; this branch keeps its older, rewritten history and joins the work line with a merge |
| `Marietto2008/freebsd-src` | `vmm-nested-16-lavoro` (work) | `bdc197daf633daf8c1da41014f3585b401b904dc` (2026-12-05) | FreeBSD `main` at `7bf79ed503b5fda5eff0da4fd9ed7757300af454` (2026-12-01, `__FreeBSD_version` 1600032), merged in on 2026-12-01; first based on `main` at `90c8c8e451058289660e798b242ff5d27f9e7d1e` (2026-10-13, 1600028). 235 commits not in `main` |
| `Marietto2008/freebsd-src` | `vmm-qemu-mods-16-ottobre2026` (no nesting) | `981c86a8e54edad01b0586bb71f448a5cb6b25fe` (2026-11-28) | FreeBSD `main` at `90c8c8e4` |
| `Marietto2008/qemu` | `accel-vmm-freebsd-nested` | `078585875947b2676d6e05db9ec954c41685acd7` (2026-11-28) | `abhichavali/qemu` `accel-vmm` at `bf012a6f31c41efa97ce9a48a2bf4fbc80cfe6ec` (2026-01-04), QEMU 10.2.50, +51 commits |
| `Marietto2008/qemu` | `accel-vmm-freebsd-ottobre2026` | `add5fe45fcbcb3ba2a8afd36dead54566d43e062` (2026-10-16) | same base |
| `Marietto2008/kvm-unit-tests` | `bhyve-nested` (default) | `f08065096b2f2291f13667f01827da87157ca35c` (2026-11-07) | upstream kvm-unit-tests |
| `Marietto2008/WSL` | `freebsd` | `1af82b66424bc54bd210c6f19c15389c57c6835d` (2026-11-03) | fork of `microsoft/WSL` |
| `Marietto2008/bhyve-nested-strumenti` | `main` + tool branches | see its `README.md`; reproduction kit in `kit/` | own work |

Snapshot tags: `vmm-nested-16-istantanea-01nov2026-*` (10) on `freebsd-src`, `accel-vmm-freebsd-nested-istantanea-01nov2026-*`
on `qemu`, `bhyve-nested-istantanea-01nov2026-*` on `kvm-unit-tests`.

## Where the code comes from

### FreeBSD kernel, libvmmapi, bhyve (`freebsd-src`)

- **FreeBSD** itself: everything not listed below.
- **abhichavali** (GitHub account formerly named `dumrich`): the original vmm changes that let QEMU use bhyve's
  vmm as an accelerator, published on `abhichavali/freebsd-src` (`vmm-qemu-mods`, `vmm-qemu-mods-16`, one commit
  on FreeBSD `main` of 2025-10-04). That commit is **not** an ancestor of the branches here: it was re-applied by
  hand on FreeBSD `main` of 2026-10-13, as commit `2716932c4984` ("vmm-qemu-mods riportato su main di ottobre"),
  together with later fixes.
- **Project ACRN (Intel)**: `sys/amd64/vmm/intel/vmx_nested.c`, `vmx_nested.h` and `vmx_vept.c` are derived from
  `projectacrn/acrn-hypervisor`, `hypervisor/arch/x86/guest/nested.c` and `vept.c`
  (Copyright (C) 2021-2022 Intel Corporation, BSD-3-Clause). The original copyright line and license identifier
  are kept in each file, with a note of the derivation and a 2026 copyright line for the changes.
- **This project**: the nested VMX work (VMCS shadowing, nested EPT, the Hyper-V/WSL2 paths, the fixes found by
  the test campaigns), the `uppt` interface (`sys/amd64/vmm/io/ppt_uio.h`), and the tools under `tools/nested`
  and the reports under `docs/` (217 and 30 added files).
- **Removed**: a change to `sys/dev/mmc/host/dwmmc_rockchip.c` (SD card clock phase on RK3568, arm64 only, unrelated
  to vmm) came in by mistake with `2716932c4984`. On 2026-11-28 the file was restored to FreeBSD `main` on
  `vmm-qemu-mods-16-ottobre2026`, `vmm-nested-16` and `vmm-nested-16-lavoro` (one commit each); the archive branches
  and the snapshot tags still contain it.
- **2026-11-28 clean-up** (three commits on each nested branch, one on the base): a header for `VMMSNOOP`,
  `tools/nested/LICENSE` and `docs/LICENSE`, the three compiled `.pyc` files removed, and the outdated
  "not tested on hardware" header of `vmx_vept.c` rewritten.
- **KVM** (GPL) was a reference for behaviour only: run as an L0 for comparison and read, not copied or translated.

### QEMU (`qemu`)

- **QEMU** 10.2.50 (development tree), as forked by abhichavali.
- **abhichavali**: the bhyve/vmm accelerator (`target/i386/bhyve/`, `include/system/bhyve.h`), branch `accel-vmm`.
  Its history is included unchanged (the branches here are 0 commits behind it).
- **This project**: 51 commits on top: `accel/bhyve/` (11 files, an extended copy of abhichavali's
  `target/i386/bhyve/` files, so derived from them), the ARM64 bhyve accelerator under `target/arm/bhyve/` (with two
  FreeBSD headers copied under `arm64-inc/`), fixes in the x86 accelerator, PCI/MSI-X, timers, e1000, USB host.
  The top-level `README.rst` was deleted in `2de2749464bd` and restored on 2026-11-28, unchanged, with a note on top.

### Tests and tools

- `kvm-unit-tests`: upstream kvm-unit-tests with a `bhyve-nested` branch that adapts the VMX tests to run under
  bhyve.
- `WSL`: a fork of `microsoft/WSL` with a `freebsd` branch (FreeBSD as the WSL2 kernel experiment).
- `bhyve-nested-strumenti`: launchers, measurement scripts and campaign tools, published from cleaned copies
  (private addresses and local privilege rules removed).

## Authorship and AI assistance

Counts from the commit metadata on 2026-11-28 (commits above the base listed in the first table):

| Branch | Commits | Co-authored with Claude (trailer `Co-Authored-By: Claude …`) | Without it |
|---|---|---|---|
| `freebsd-src` `vmm-nested-16` | 226 | 221 (169 authored by Marietto, 47 by "Claude Opus 5.5", 5 by "Claude Opus 4.8") | 5 |
| `qemu` `accel-vmm-freebsd-nested` | 51 | 36 | 15 |

2026-12-05: on `vmm-nested-16-lavoro`, of the 235 commits not in FreeBSD `main` (merges excluded), 229 carry the
trailer; authors 174 Marietto (173 as "marietto", 1 as "Mario Zio."), 50 "Claude Opus 5.5", 6 "claude", 5 "Claude Opus 4.8".

In other words, almost all of the code in these branches was written with an AI assistant (Anthropic's Claude,
run as Claude Code on the test machine). Marietto directed the work, ran and checked the tests on the hardware,
and decided what to publish. Line-by-line human review of every AI-written change has **not** been done
systematically yet; it is part of the work listed in `SECURITY.md`.

## Relation to upstream

- None of this has been submitted to FreeBSD or QEMU.
- FreeBSD has an independent, in-progress nested VMX review (D61708, a smaller subset: no nested EPT, no VMCS
  shadowing, no Hyper-V paths). This project has not coordinated with it.
- The branches were based on FreeBSD `main` of 2026-10-13. On 2026-12-01 `main` of that day (`7bf79ed503b5`, about
  2300 commits later, with overlapping changes in `sys/amd64/vmm`, among them bhyve's CPUID control ported from
  illumos) was merged into the work line; `vmm_cpuid.c` then received the two nested changes the merge had left out
  (`49bb364b176d`). The base branch `vmm-qemu-mods-16-ottobre2026` stays on the October `main`.
