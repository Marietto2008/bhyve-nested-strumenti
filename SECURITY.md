# Security and isolation

Status on 2026-11-28. This is an account of what was and was not checked, not a claim of safety.

## Who can reach the new code

- **A guest given nested VMX.** This is the important case: the L1 guest drives the new code with its own
  instructions and its own memory.
- **Enabling nested VMX** for a VM (`VM_CAP_NESTED_VIRT`, bhyve `-o x86.nested_virt=true`) requires `PRIV_DRIVER`,
  i.e. root outside a jail. It is off by default for every VM.
- **The `/dev/vmm*` ioctls.** On 16-CURRENT, members of group `vmm` can create and run VMs without root. So the new and
  changed ioctls are reachable by them too, but only for their own VMs.
- **Passthrough.** The `uppt` interface (`sys/amd64/vmm/io/ppt_uio.h`) follows the existing passthrough rule: it needs
  `PRIV_VMM_PPTDEV`, and inside a jail an explicit permission.
- **The host itself.** A host that never enables nesting does not run the nested code paths. It still runs the
  modified module, with its other changes: the interrupt controllers, the MSI-X paths, and the timers.

## What the new code does with untrusted input

- **Nested VMX emulation** (`vmx_nested.c`). The L1 guest's VMX instructions are emulated by `vmm-restore.ko`:
  VMLAUNCH, VMRESUME, VMREAD, VMWRITE, VMPTRLD, VMCLEAR, INVEPT and INVVPID. The module reads a VMCS image (VMCS12)
  from guest memory, validates it, and builds the VMCS the CPU really runs (VMCS02) from it. A missing or wrong check
  here is the classic way for a guest to escape to the host.
- **VMCS shadowing.** It lets L1 read and write a set of VMCS fields without an exit. That set decides what L1 can
  change without the host seeing it.
- **Nested EPT** (`vmx_vept.c`). The host walks L1's EPT tables and installs shadow entries for the L2. An error can
  map memory into the L2 that L1 does not own, or corrupt guest memory without any message.

## What has been tested

- Functional and stability campaigns on one machine, an i9-9900K without APICv or posted interrupts.
  L1 guests: FreeBSD, Linux/KVM, and Windows with Hyper-V/WSL2. Bugs found and fixed are described in the commits and
  in `docs/` of the freebsd-src branch; the known open ones are in `kit/KNOWN-ISSUES.md`.
- The VMX tests of kvm-unit-tests, adapted to bhyve (branch `bhyve-nested`), as functional tests.
- The host kernel is built with `INVARIANTS` and `WITNESS`. `WITNESS` was not checked to be active during every
  campaign: on 2026-11-28 it was off at run time (`debug.witness.watch=-1`).

## What has not been tested

- No security review, human or automated, of the nested VMX code or of the VMCS12 checks.
- Kernel sanitizers: one functional run only. An L1 with KASAN and then KMSAN (`vmm-restore.ko` built the same way)
  served an L2 hypervisor running the smoke test (release `nested-sanitizers-v2`). KASAN found one bug in the shadow
  EPT code (tables freed through their direct map alias, fixed in `ec105b041f72`); after the fix both runs were clean.
  This covers the paths that test exercises, not the whole module.
- No fuzzing of VMX exits, of VMCS12 contents or of the vmm ioctls.
- Only one CPU model. Nothing on AMD: nesting is not implemented for SVM, and the capability returns `ENOENT`.
- No line-by-line human review of the AI-written code (see `kit/AI-USAGE.md` and `PROVENANCE.md`).
- No clean-machine reproduction yet (see `REPRODUCE.md`).

## Open work, in order

1. Run the build and the smoke test on a clean machine, from the pinned hashes.
2. Review the VMCS12 consistency checks against the Intel SDM. That means the checks the CPU makes on VM entry, and the
   host-state fields L1 must never control. Add one test for each.
3. Fuzzing: random and mutated VMCS12 images and exit sequences from an L1 guest, and malformed ioctl arguments from
   an unprivileged `vmm` group member.
4. Human review of the AI-written code, starting from the paths above.

## Reporting a problem

Open an issue on the repository concerned. If the problem could let a guest affect the host, contact the author
privately first, through the GitHub profile.
