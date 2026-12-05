# Reproducing the build

Status on 2026-12-05. The step-by-step kit, with a one-command smoke test, is in
[`bhyve-nested-strumenti/kit`](https://github.com/Marietto2008/bhyve-nested-strumenti/tree/main/kit) (`README.md`,
`smoke-test.sh`, `host-manifest.sh`). This file pins what the kit leaves loose: exact revisions, and the QEMU build.
None of this has been run on a clean machine yet.

## 1. Exact revisions

```
freebsd-src     vmm-nested-16             bdd5cedfd56e7e510c5a5b0857438b3e1e367b54
qemu            accel-vmm-freebsd-nested  078585875947b2676d6e05db9ec954c41685acd7
kvm-unit-tests  bhyve-nested              f08065096b2f2291f13667f01827da87157ca35c
```

Check out by hash, not by branch name: the branches may move.

```sh
git clone https://github.com/Marietto2008/freebsd-src.git
git -C freebsd-src checkout bdd5cedfd56e7e510c5a5b0857438b3e1e367b54
git clone https://github.com/Marietto2008/qemu.git
git -C qemu checkout 078585875947b2676d6e05db9ec954c41685acd7
```

The tree is FreeBSD `main` of 2026-12-01 (`7bf79ed503b5`, `__FreeBSD_version` 1600032) plus this work. The same tree
is `vmm-nested-16-lavoro` `bdc197daf633daf8c1da41014f3585b401b904dc` (the work history, which the reference host builds
from). QEMU: the reference host runs `3f516059c9ef`, an ancestor of the pinned head; the two commits after it only
restore `README.rst` and add SPDX lines to two ARM64 files.

Until 2026-12-05 the published branches were based on `main` of 2026-10-13 (1600028; pinned head then `ec105b041f72`). The
results in `kit/RESULTS.md` come from that base.

## 2. Kernel and module

The branch changes one file outside the module: `sys/amd64/amd64/pmap.c` adds the loader tunable
`vm.pmap.ept_ipat` (default 1, the stock behaviour; 0 is only for passing through devices whose DMA does not snoop
the CPU caches). Everything else is in the module.

Two routes:

- **What the reference host runs since 2026-12-03: the whole kernel from this tree.** A `VMMSNOOP` kernel built from
  `448069fa2aee` (this tree before the 2026-12-05 merge, which adds only the KASAN fix of `vmx_vept.c` and
  housekeeping), with `vmm-restore.ko` built from the same tree. Build and install the kernel, then build the module.
  The configuration is `sys/amd64/conf/VMMSNOOP`: the `config -x` dump of an earlier 16-CURRENT `GENERIC` (so with
  `WITNESS` and `INVARIANTS`), adapted to `main` of 2026-10-13; its header lists what it lacks. Since 2026-12-03 it
  also has `options WITNESS_LOCK_CHILDCOUNT=8192`: with about 2200 threads the default table ran out at every boot
  ("witness exhausted") and WITNESS turned itself off.
- **Your kernel plus the module.** Build only the module against your running kernel's build directory (command
  below). This works only if your kernel is close to the same `main`; without this tree's `pmap.c` you do not get
  `vm.pmap.ept_ipat`. The results in `kit/RESULTS.md` were measured this way, on the October base (kernel built on
  2026-10-14 from `2716932c4984` with uncommitted local changes, so not exactly reproducible).

```sh
make -C freebsd-src/sys/modules/vmm KERNBUILDDIR=/usr/obj/usr/src/amd64.amd64/sys/<KERNCONF>
```

The module is named **`vmm-restore.ko`**, so that it never overwrites the stock `vmm.ko`. Load it instead of `vmm.ko`
(no VM may be running), for example in `/boot/loader.conf`:

```
vmm_load="YES"
vmm_name="vmm-restore"
```

## 3. libvmmapi and bhyve

`lib/libvmmapi` and `usr.sbin/bhyve` are changed, and the vmm headers (`vmm.h`, `vmm_dev.h`) too, so build the library
and bhyve from the same tree; `bhyvectl` has no source changes, but rebuild it there too so that it sees the same
headers. `tools/nested/build.sh` in the branch does all of this into a staging directory (copy
`tools/nested/nested.env.example` to `nested.env` first; its comments are in Italian).

On the reference host, bhyve, bhyvectl and QEMU come from one such build of `bdc197daf633` (with QEMU
`3f516059c9ef`), made on 2026-12-05 (the loaded module is still the one built with the kernel from `448069fa2aee`): `kit/smoke-test.sh` with that bhyve ended with `ALL PASSED`. bhyve uses the
system `libvmmapi.so.7` there, which comes from the world built from the same branch on 2026-12-02 (the later commits
do not touch `lib/libvmmapi`). The bhyve launchers in the `lanciatori` and `wsl2-freebsd` branches of this
repository, and the two Omarchy QEMU launchers, point to that build and check its SHA-256 (`e9c992fc…` for bhyve).
`campagna-wsl/vm0-13-qemu.sh` still runs the QEMU built on 2026-10-16 from `add5fe45fcbc` (branch
`accel-vmm-freebsd-ottobre2026`), or one of the variants it names.

A VM gets nested VMX only when bhyve is started with `-o x86.nested_virt=true`, and turning it on needs root outside
a jail. The settings all results used:

```sh
sysctl hw.vmm.vmx.vept_keep=1      # read when the VM is created
# defaults, left as they are: hw.vmm.vmx.vept_keep_rientro=2, tsc_sync=1; nested_shadow_vmcs=0
```

Since 2026-11-19 the Windows/WSL2 launcher `campagna-wsl/vm0-13-qemu.sh` turns on VMCS shadowing
(`hw.vmm.vmx.nested_shadow_vmcs=1`, `SHADOW=0` to turn it off); the results in `kit/RESULTS.md` predate that.
`hw.vmm.vmx.nested_insn_fast` (VMREAD/VMWRITE with a register operand handled inside the run loop, added the same day)
stays off unless you set it.

## 4. QEMU with the bhyve accelerator (only for the Windows/WSL2 path)

```sh
mkdir qemu/build && cd qemu/build
../configure --target-list=x86_64-softmmu --enable-bhyve --disable-werror \
    --extra-cflags=-I/usr/local/include --extra-ldflags=-L/usr/local/lib
gmake -j"$(sysctl -n hw.ncpu)"
```

That is the configure line of the build that produced the reported results.
Building it needs the usual QEMU dependencies from packages (`gmake`, `meson`, `ninja`, `pkgconf`, `python3`, `glib`,
`pixman`); the exact list is still to be checked on a clean install.

## 5. Sanitizer kernels

KASAN and KMSAN kernels for an L1 test VM, with `vmm-restore.ko` built the same way, are built by
`tools/nested/build-sanitizer.sh` (configurations `sys/amd64/conf/NESTED-KASAN` and `NESTED-KMSAN`). Prebuilt ones,
with checksums, are in the release
[`nested-sanitizers-v2`](https://github.com/Marietto2008/bhyve-nested-strumenti/releases/tag/nested-sanitizers-v2)
(tested with the smoke test inside an L1; see the release notes).

## 6. Checking

Run `kit/host-manifest.sh` (it records CPU, microcode, VMX MSRs, module and binary hashes, `hw.vmm` settings), then
`kit/smoke-test.sh`. On the reference host it ends with `ALL PASSED`; the output is in `kit/RESULTS.md`. When you
report a result, attach both outputs.
