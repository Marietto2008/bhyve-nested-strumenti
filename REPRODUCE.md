# Reproducing the build

Status on 2026-11-28. The step-by-step kit, with a one-command smoke test, is in
[`bhyve-nested-strumenti/kit`](https://github.com/Marietto2008/bhyve-nested-strumenti/tree/main/kit) (`README.md`,
`smoke-test.sh`, `host-manifest.sh`). This file pins what the kit leaves loose: exact revisions, and the QEMU build.
None of this has been run on a clean machine yet.

## 1. Exact revisions

```
freebsd-src     vmm-nested-16             ec105b041f7283b7a015c48b3ec9495bf7ec6b83
qemu            accel-vmm-freebsd-nested  078585875947b2676d6e05db9ec954c41685acd7
kvm-unit-tests  bhyve-nested              f08065096b2f2291f13667f01827da87157ca35c
```

Check out by hash, not by branch name: the branches may move.

```sh
git clone https://github.com/Marietto2008/freebsd-src.git
git -C freebsd-src checkout ec105b041f7283b7a015c48b3ec9495bf7ec6b83
git clone https://github.com/Marietto2008/qemu.git
git -C qemu checkout 078585875947b2676d6e05db9ec954c41685acd7
```

The tree is FreeBSD `main` of 2026-10-13 (`__FreeBSD_version` 1600028) plus this work.

## 2. Kernel and module

The branch changes one file outside the module: `sys/amd64/amd64/pmap.c` adds the loader tunable
`vm.pmap.ept_ipat` (default 1, the stock behaviour; 0 is only for passing through devices whose DMA does not snoop
the CPU caches). Everything else is in the module.

Two routes:

- **The one all results come from: your kernel plus the module.** The reference host runs a `VMMSNOOP` kernel built
  on 2026-10-14 from `2716932c4984` (the base without nesting, which already has `vm.pmap.ept_ipat`). That build had
  uncommitted local changes, so it is not exactly reproducible. All the nested code is in `vmm-restore.ko`, loaded on
  top. Build the module against your running kernel's build directory (command below). This works only if your kernel
  is close to the same `main`; without this tree's `pmap.c` you do not get `vm.pmap.ept_ipat`.
- **Cleanest, not yet tried: the whole kernel from this tree.** Build and install the kernel from this tree, then
  build the module. The configuration is `sys/amd64/conf/VMMSNOOP`: the `config -x` dump of an earlier 16-CURRENT `GENERIC`
  (so with `WITNESS` and `INVARIANTS`), adapted to `main` of 2026-10-13; its header lists what it lacks.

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

A VM gets nested VMX only when bhyve is started with `-o x86.nested_virt=true`, and turning it on needs root outside
a jail. The settings all results used:

```sh
sysctl hw.vmm.vmx.vept_keep=1      # read when the VM is created
# defaults, left as they are: hw.vmm.vmx.vept_keep_rientro=2, tsc_sync=1; nested_shadow_vmcs=0
```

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
