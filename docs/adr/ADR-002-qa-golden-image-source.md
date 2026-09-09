# ADR-002 QA Golden Image Source (Ubuntu Generic Cloud Image + qemu-img)

## Context

The QA k3s VMs (`infrastructure/terraform/environments/qa`) are provisioned
via Hyper-V differencing disks off one shared "golden" VHDX, built once by
`golden-image.tf` and personalized per-VM via cloud-init (hostname, static
IP, SSH key) through a NoCloud seed ISO. This requires a Hyper-V-bootable
Ubuntu 24.04 base image that can be built fully unattended (no interactive
installer) and whose cloud-init actually reads that seed ISO on first boot.

## Decision

Build the golden image from Ubuntu's **generic** cloud image (qcow2, not
tied to any cloud provider), converted to VHDX locally via `qemu-img`
(fetched automatically by `golden-image.tf` if not already present - a
small standalone binary, not the full QEMU emulator suite).

## Alternatives Considered

- **Ubuntu's Azure-flavored VHD** (`...-azure.vhd.tar.gz`) - what this
  project started with, since it's the only VHD-format image Ubuntu
  publishes, avoiding any conversion step. Rejected after causing a
  multi-hour production incident: the image ships cloud-init hard-restricted
  to the Azure datasource (`/etc/cloud/cloud.cfg.d/90_dpkg.cfg:
  datasource_list: [ Azure ]`), which never resolves on plain Hyper-V - our
  NoCloud seed ISO was never read at all (no hostname, no static IP, long
  boot hangs retrying a metadata service that doesn't exist here). A working
  fix was found (patching the image's ext4 filesystem via WSL2 to add an
  override), but this alternative was chosen instead because: (a) it removes
  the WSL2 dependency and the ext4-patching step entirely, since the generic
  image carries no cloud-provider-specific restriction to begin with, and
  (b) it avoids repeat exposure if Canonical changes the Azure image's
  cloud-init tuning again in a future release. See
  [`docs/learning/concepts/case-study-azure-datasource.md`](../learning/concepts/case-study-azure-datasource.md) for the full
  diagnostic story.
- **Packer with the `hyperv-iso` builder** - the more common professional
  approach for building golden images (drives the real Ubuntu installer ISO
  through an automated `autoinstall` config inside a temporary Hyper-V VM).
  Rejected for this project: a new tool to install, a new autoinstall config
  to author (its own potential debugging surface), and a slower first build
  (running a full unattended OS install rather than converting an existing
  finished image) - more setup investment than justified here.

## Consequences

Positive:
- No cloud-provider-specific cloud-init behavior to work around - matches
  the same pattern every major distro uses for non-cloud-provider
  deployments (Debian's "generic" cloud image, Rocky/AlmaLinux's
  "GenericCloud" images all follow this same convention).
- Fully self-contained: `golden-image.tf` fetches `qemu-img` itself if
  missing, so there's no manual prerequisite step beyond what's already
  required (Terraform, WinRM, a local admin account, an SSH key).
- More portable to other distros later - swapping the source URL to any
  other distro's generic/GenericCloud qcow2 image would need no other
  pipeline changes.

Negative:
- Adds `qemu-img` as a dependency (small, auto-fetched, but still one more
  moving part).
- One extra conversion step (qcow2 -> VHDX) compared to a hypothetical
  Hyper-V-native format, and `qemu-img`'s VHDX output is itself flagged as
  an NTFS sparse file, requiring the same "materialize a plain copy before
  `Resize-VHD`" workaround we needed for the original Azure VHD (see
  [`docs/runbooks/qa-terraform.md`](../runbooks/qa-terraform.md#known-gotchas-hit-while-building-this), "Known gotchas").

## Status

Accepted
