[← Back to learning index](../README.md)

# QA VM Provisioning

How the QA k3s VMs actually come into existence, and the Windows/Hyper-V/cloud-init
concepts involved in getting there. See
[`docs/adr/ADR-003-qa-golden-image-source.md`](../../adr/ADR-003-qa-golden-image-source.md)
for why this specific image source was chosen, and
[`docs/runbooks/qa-terraform.md`](../../runbooks/qa-terraform.md) for the operational
how-to. See [`terraform.md`](terraform.md) for how the pipeline is actually wired
together in `infrastructure/terraform/environments/qa`.

---

## Golden image

A **golden image** (also called a "golden master" or "base image") is a pre-built,
validated image used as the standardized starting point every new instance is created
from, instead of installing an OS from scratch each time. This is a standard
industry/DevOps term, not something specific to this project.

Here, the golden image is a single Hyper-V VHDX, built once by `golden-image.tf` from
Ubuntu's generic cloud image. Every QA VM then gets its own lightweight Hyper-V
**differencing disk** off that one shared VHDX (see "Differencing disks" below),
personalized on first boot via cloud-init (see "cloud-init" below).

### Differencing disks

A differencing disk is a child disk that only stores its *deltas* from a
shared parent disk, instead of being a full independent copy. That's what
lets every QA VM have its own writable disk while all sharing one golden
image underneath, without copying that multi-GB VHDX per VM - each VM's
disk starts effectively empty and only grows as that VM's own writes
diverge from the shared parent. All our per-VM disks are built this way,
parented off the one shared golden image (see "Golden image" above).

## Hyper-V

Hyper-V is Windows' built-in **Type-1 hypervisor** - it actually runs below
Windows itself (Windows becomes just another "partition" once Hyper-V is
enabled), not an application running on top of Windows like VirtualBox/VMware
Workstation are.

- **Virtual switches** connect VM network adapters to real networking.
  `External` bridges onto your actual physical NIC (so VMs get real LAN
  IPs, like ours do); `Internal` lets VMs talk to each other and the host but
  not the outside network; `Private` isolates VMs from everything but each
  other.
- **Generation 1 vs 2** = which firmware the VM presents to the guest (BIOS
  vs UEFI) - this has to match how the guest disk's partition table and
  bootloader are built (MBR+BIOS vs GPT+UEFI). Not a quality/age judgment,
  just a compatibility requirement. We used Gen 1 because Ubuntu's cloud
  images are BIOS-bootable.
- **VHD vs VHDX** = disk *container* format (VHD older/smaller max
  size/less crash-resilient, VHDX newer) - independent of Generation.
- **Fixed vs Dynamic** disks = Fixed allocates full size on the host disk
  immediately; Dynamic starts small and grows as the guest writes data. See
  "Differencing disks" above (under "Golden image") for the third kind -
  the one we actually use.
- **Integration Services** = a set of drivers/services inside the guest OS
  that let Hyper-V and the guest exchange information (heartbeat, IP
  reporting, clean shutdown requests, time sync). Ubuntu cloud images have
  the Linux versions of these built in already.
- **Why the module's IP output isn't "read from" Hyper-V.** Hyper-V doesn't
  assign IPs to VMs at all - that's entirely a guest-OS-level concern,
  handled by cloud-init/netplan inside the guest, invisible to the
  hypervisor. Our Terraform module output just echoes back the IP we *told*
  cloud-init to configure, rather than querying Hyper-V for something it
  doesn't actually know.

### WinRM

The `taliesins/hyperv` Terraform provider always talks over WinRM (Windows
Remote Management), even to `localhost` - there's no local Hyper-V API it
calls directly, it's remoting into itself. WinRM's default HTTPS port
(5986) needs a trusted TLS certificate to be "proper," which is pointless
overhead for traffic that never leaves the machine - so we deliberately
used plain HTTP on port 5985 instead. NTLM authentication is still applied
on top; only the transport itself is unencrypted, which is an acceptable
tradeoff *only* because this never crosses the network.

**Remote execution context - environment variables belong to whoever's
actually running the command.** A `hyperv_iso_image` create step stages a
file to `$env:TEMP` internally. We initially assumed that meant *our*
`%TEMP%`, but that create step runs over WinRM authenticated as the
`hyperv_user` account (`tf-hyperv`) - so `$env:TEMP` resolves inside *that*
account's own session, at its own profile path, regardless of whose
terminal typed `terraform apply`. This tripped us up (cleaning up "our"
temp file did nothing, since the real one lived under `tf-hyperv`'s
profile), but it's a general lesson well beyond Hyper-V: any time a command
executes under a different identity than the one you're sitting in - a
remote SSH session, a CI runner, a service account, `sudo -u` - assume
nothing about that identity's environment (`$TEMP`/`$HOME`, `PATH`, working
directory) is the same as yours, even if it's running on the same machine.

## cloud-init

Cloud images ship as an already-fully-installed OS with no configuration
applied yet - no hostname, no user account, no network setup. **cloud-init**
is the program that runs once on first boot and applies that configuration,
reading it from wherever the hosting platform provides it.

On AWS/Azure/GCP, that "wherever" is a network metadata service the VM can
query. **Hyper-V has no such service.** So we use cloud-init's **NoCloud**
datasource instead: cloud-init looks for an attached volume (any block
device - we use a virtual DVD/ISO) labeled `CIDATA`, and reads its
configuration straight from files on it. That's the whole reason
`hyperv_iso_image` and the seed ISO exist in our Terraform module - it's
just a delivery mechanism for these three files:

- **`meta-data`** - bare minimum identity: `instance-id` (if this changes
  between boots, cloud-init treats it as a new instance and reruns
  everything) and `local-hostname`.
- **`user-data`** - the actual configuration: hostname, the user account to
  create, its SSH key, disabling password login, and `growpart` (expand the
  root filesystem to fill whatever disk size it's actually given - this is
  why we don't need to worry about the golden image's original small size,
  cloud-init grows it out to our target automatically).
- **`network-config`** - static networking (our IP/gateway/DNS), since we
  explicitly don't want DHCP.

Cloud-init only does this **once**, on the very first boot (tracked via that
`instance-id`) - it's not a config-management tool that keeps re-applying
settings like Ansible does. That's Ansible's job for everything after this
point.

### Which datasource actually gets used isn't automatic

cloud-init doesn't necessarily probe every possible datasource on every
boot - many cloud images ship with `/etc/cloud/cloud.cfg.d/*.cfg` files
restricting `datasource_list` to just the one datasource that platform's
image is built for, to boot faster on the real thing. If your image is
tuned for a different platform than the one it's actually running on, its
datasource restriction can silently block the datasource you actually need
(including NoCloud) - see
[`case-study-azure-datasource.md`](../../troubleshooting/case-study-azure-datasource.md) for
exactly this happening to us, and how it was diagnosed and fixed.

## Windows tooling for VM disk images

A grab-bag of Windows-specific tools and quirks that came up while building
these VM disk images - useful well beyond this one project any time you're
manipulating VM disk images from Windows. See
[`docs/learning/howto/inspect-edit-vhdx-from-windows.md`](../howto/inspect-edit-vhdx-from-windows.md)
for the copy-pasteable recipe these add up to.

### NTFS sparse files

Came up as a real bug twice: both Windows' `tar` (extracting a large,
mostly-empty Ubuntu VHD) and `qemu-img` (writing a VHDX) produced files
flagged as NTFS **sparse files** - NTFS's mechanism for not physically
allocating disk space for long runs of zero bytes, while still reporting
the file's full logical size. Efficient, but Hyper-V's own disk cmdlets
(`Convert-VHD`, `Resize-VHD`) specifically refuse to operate on sparse (or
compressed, or encrypted) files, failing with "must not be sparse"
(`0xC03A001A`). The fix both times was a plain `Copy-Item`, which
materializes a normal, fully-allocated copy (standard file-copy APIs read
the zero "holes" and genuinely write those zero bytes out, rather than
preserving the sparse attribute). Worth recognizing this error shape
generally, since it can turn up with any Windows tool that's strict about
the files it operates on.

### 7-Zip can read inside VHD/VHDX files, and even the Linux filesystem inside them

7-Zip's Windows build has its own built-in parsers for disk/filesystem
image formats - not just VHD/VHDX containers, but also GPT/MBR partition
tables and ext4 filesystems, entirely as a Windows-native application, no
Linux involved. That means you can browse and extract individual files
from *inside* a Linux VM's disk image directly from Windows Explorer/CLI,
without ever mounting or booting anything. Genuinely useful for diagnosing
a VM disk offline - see
[`case-study-azure-datasource.md`](../../troubleshooting/case-study-azure-datasource.md) for a
real example (finding a misconfigured file in seconds instead of guessing
from boot symptoms for hours). The one limitation: 7-Zip's ext4 support is
**read-only**.

### WSL2 can mount and read/write a VHD/VHDX's filesystem directly

For writing (not just reading) into a Linux filesystem inside a disk image,
Windows has no native capability at all - but WSL2 does, because it's a
genuine Linux kernel, not a compatibility shim. `wsl --mount <path> --vhd`
attaches a VHD/VHDX file to that kernel exactly as if it were a physical
disk plugged into a real Linux machine; once attached, ordinary Linux
commands (`mount`, `cp`, `blkid`) work on it directly. Two practical
lessons from using it in an automated script:
- **Mounts don't persist between separate `wsl -d <distro> -- ...`
  invocations** in every distro (a Docker Desktop utility distro reset its
  mount between calls in our case) - do the mount, edit, and unmount all
  within one single `wsl ... -- sh -c "..."` call.
- **A distro's `/mnt/c` (Windows drive access) isn't guaranteed to exist** -
  some minimal/purpose-built distros (again, Docker Desktop's) expose it at
  a different path (`/mnt/host/c`) or not at all. Check before assuming.

### qemu-img converts between virtually any VM disk format

`qemu-img convert -O vhdx <source> <dest>.vhdx` converts practically any VM
disk format (qcow2, raw, VMDK, VHD...) to any other, including formats
Windows/Hyper-V has zero native support for (like qcow2, which is what most
non-Azure-flavored Linux cloud images ship as). The full QEMU emulator
suite isn't required - standalone Windows builds of just `qemu-img` exist
(e.g. `fdcastel/qemu-img-windows-x64` on GitHub), small enough to fetch
automatically as part of a build script rather than needing a manual
install step.
