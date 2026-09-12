[← Back to troubleshooting index](README.md)

# Case study: the Azure datasource restriction

This was the actual root cause behind a multi-hour debugging session (wrong
IPs, hostnames never applying, long unexplained boot hangs) while building
the QA k3s VMs. Worth understanding both *what* it was and *how* it was
found and ultimately resolved, since the diagnostic technique and the
underlying lesson both generalize well beyond this one bug. Assumes you've
read [`qa-vm-provisioning.md`](../learning/concepts/qa-vm-provisioning.md#cloud-init) first.

## The bug

Ubuntu only publishes one Hyper-V-native (VHD-format) cloud image, and it's
built for Azure specifically. Cloud images tuned for one provider commonly
ship cloud-init pre-restricted to that provider's own datasource, to skip
probing every possible source and boot faster on the real thing. Sure
enough:
```
# /etc/cloud/cloud.cfg.d/90_dpkg.cfg
datasource_list: [ Azure ]
```
On plain Hyper-V, the Azure datasource can never resolve (there's no Azure
metadata service to reach) - but because the list is restricted, cloud-init
never falls back to trying anything else, including the NoCloud datasource
our whole seed-ISO mechanism depended on. It just retried against a
metadata endpoint that isn't there, eventually gave up, and booted with
none of our configuration applied at all. Every earlier fix tried along the
way (correcting ISO filename encoding, etc.) was real, but addressed a
problem one layer downstream of the actual cause - our seed ISO was never
even being looked at in the first place.

## How it was found, without ever needing a VM to boot

7-Zip has a built-in ext4 filesystem parser and can browse *inside* a
VHDX's contents directly - list partitions, extract individual files -
entirely as a Windows-native tool, no Linux involved (see
[`qa-vm-provisioning.md`](../learning/concepts/qa-vm-provisioning.md#windows-tooling-for-vm-disk-images)).
That let us pull
`90_dpkg.cfg` straight out of the disk image and read it in seconds,
instead of continuing to guess from boot symptoms and network probes.
Worth remembering generally: when you have direct access to a disk image,
inspecting its *contents* offline is almost always faster and more
conclusive than repeatedly booting it and observing external symptoms.

## How it was fixed - twice

**First fix.** Reading a file was easy (7-Zip); writing one wasn't - 7-Zip's
ext4 support is read-only, and Windows has no native ext4 write support at
all. The fix used WSL2 (a genuine Linux kernel, not a compatibility shim)
via `wsl --mount`, to add a higher-priority override file directly into the
image's filesystem: `99_datasource_nocloud.cfg`, setting
`datasource_list: [ NoCloud ]` (cloud-init merges `cloud.cfg.d/*.cfg` files
in lexical order, so `99` overrides `90` without touching Canonical's
original file at all). This worked, and was automated into the golden-image
build script - but it meant carrying a WSL2 dependency and an ext4-editing
step in the pipeline just to work around one image's quirk.

**Final fix.** After confirming the WSL2 fix worked, the choice was
reconsidered - independent research confirmed this exact Azure/Hyper-V
incompatibility is a known, widely-documented issue (not something specific
to this setup, meaning it could recur if Canonical ever changed the image's
tuning again), and every major distro publishes a "generic"/"GenericCloud"
cloud image specifically for non-cloud-provider use, carrying no
provider-specific restriction at all. The pipeline was switched to
download Ubuntu's generic cloud image (qcow2) and convert it locally with
`qemu-img` (see
[`qa-vm-provisioning.md`](../learning/concepts/qa-vm-provisioning.md#windows-tooling-for-vm-disk-images)) -
removing the WSL2 dependency and the ext4-patching step entirely, since
there was no longer a restriction to patch around. One new gotcha surfaced
in the switch: `qemu-img`'s own VHDX output was *also* flagged as an NTFS
sparse file, hitting the same `Resize-VHD` rejection as before, from a
different tool - same fix, materialize a plain copy first.

## Was the Azure image the right starting choice at all?

Honestly, not fully - it was picked at the very start mainly because it's
the only Hyper-V-native VHD format Ubuntu publishes, without checking
whether it carried this kind of provider-specific tuning. See
[`docs/adr/ADR-003-qa-golden-image-source.md`](../adr/ADR-003-qa-golden-image-source.md) for the full alternatives
comparison (including Packer, which was considered and passed over for a
bigger reason than this bug alone). The lesson isn't "always avoid
provider-specific images" - it's: when picking a base image, check what
platform-specific assumptions it bakes in *before* committing to it, not
after several hours of debugging symptoms three layers downstream.
