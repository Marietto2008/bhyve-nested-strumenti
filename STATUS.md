# Status: experimental

**Read this before running anything from this project.**

- This is experimental work on nested virtualization (Intel VMX) for FreeBSD's bhyve/vmm, and on a bhyve
  accelerator for QEMU. It is not part of FreeBSD or QEMU and has not been reviewed by either project.
- It **replaces the stock `vmm(4)` kernel module** (it is built as `vmm-restore.ko`) and must be loaded **as root**. A defect in a hypervisor can
  crash the host, corrupt guest memory, or weaken the isolation between guests and the host.
- It has been tested on **one machine only**: Intel Core i9-9900K, FreeBSD 16.0-CURRENT (`__FreeBSD_version`
  1600028 until 2026-12-02, 1600032 since), with bhyve, QEMU and Hyper-V/WSL2 guests. Nothing is known about other CPUs, chipsets or firmware.
- There are **known stability issues** (see [`kit/KNOWN-ISSUES.md`](kit/KNOWN-ISSUES.md) and the
  reports under `docs/` in the freebsd-src branch `vmm-nested-16`): treat every result as "works on one machine".
- Most of the code was written with an AI assistant (Claude); see `PROVENANCE.md` and [`kit/AI-USAGE.md`](kit/AI-USAGE.md).

Run it only on a machine you can afford to crash, never on a host with data or guests you care about, and
never as an exposed service. Bug reports and results from other hardware are very welcome.

Where things are: `PROVENANCE.md` (what comes from where), `LICENSES.md` (licenses per component),
`REPRODUCE.md` (exact revisions and how to rebuild them), `SECURITY.md` (what changes in the attack surface,
what has and has not been tested).
