# Windows tooling for inspecting and converting VM disk images

A grab-bag of Windows-specific tools and quirks that came up while building
VM disk images for Hyper-V - useful well beyond this one project any time
you're manipulating VM disk images from Windows.

---

## NTFS sparse files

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

## 7-Zip can read inside VHD/VHDX files, and even the Linux filesystem inside them

7-Zip's Windows build has its own built-in parsers for disk/filesystem
image formats - not just VHD/VHDX containers, but also GPT/MBR partition
tables and ext4 filesystems, entirely as a Windows-native application, no
Linux involved. That means you can browse and extract individual files
from *inside* a Linux VM's disk image directly from Windows Explorer/CLI,
without ever mounting or booting anything. Genuinely useful for diagnosing
a VM disk offline - see the case study for a real example (finding a
misconfigured file in seconds instead of guessing from boot symptoms for
hours). The one limitation: 7-Zip's ext4 support is **read-only**.

## WSL2 can mount and read/write a VHD/VHDX's filesystem directly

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

## qemu-img converts between virtually any VM disk format

`qemu-img convert -O vhdx <source> <dest>.vhdx` converts practically any VM
disk format (qcow2, raw, VMDK, VHD...) to any other, including formats
Windows/Hyper-V has zero native support for (like qcow2, which is what most
non-Azure-flavored Linux cloud images ship as). The full QEMU emulator
suite isn't required - standalone Windows builds of just `qemu-img` exist
(e.g. `fdcastel/qemu-img-windows-x64` on GitHub), small enough to fetch
automatically as part of a build script rather than needing a manual
install step.
