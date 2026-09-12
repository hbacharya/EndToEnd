[← Back to learning index](../README.md)

# How to inspect/edit a VHD/VHDX disk image from Windows

Quick recipe for looking inside (or editing) a Linux VM's disk image without
booting it. See
[`docs/learning/concepts/qa-vm-provisioning.md`](../concepts/qa-vm-provisioning.md#windows-tooling-for-vm-disk-images)
for why this works and what can go wrong.

## Read-only: browse/extract a file (7-Zip, no elevation needed)

```powershell
# List what's inside - shows the partition table first
& "C:\Program Files\7-Zip\7z.exe" l "<path-to.vhdx>"

# Pull one partition out to a real file so you can browse further into it
# (repeat this pattern to go deeper - VHDX -> partition -> filesystem)
& "C:\Program Files\7-Zip\7z.exe" e "<path-to.vhdx>" -o"<out-dir>" "<partition-file-name>" -r -y

# Extract a specific file from inside that partition
& "C:\Program Files\7-Zip\7z.exe" x "<out-dir>\<partition-file>" -o"<out-dir>\extracted" -y "etc/cloud/cloud.cfg.d/90_dpkg.cfg"
```

## Read-write: add or edit a file inside (needs WSL2, one distro installed)

```powershell
# Attach the VHDX to WSL2's Linux kernel as a raw disk
wsl --mount "<path-to.vhdx>" --vhd --bare
wsl -d <distro> -- lsblk          # find which /dev/sdX is the partition you want

# Do the mount + edit + unmount as ONE call - mounts don't reliably persist
# between separate `wsl -- ...` invocations on every distro
wsl -d <distro> -- sh -c "mkdir -p /mnt/x && mount /dev/sdX1 /mnt/x && <your edit here> && sync && umount /mnt/x"

# Release the VHDX back to Windows/Hyper-V when done
wsl --unmount "<path-to.vhdx>"
```

Notes:
- If a distro's `/mnt/c` doesn't exist (some minimal ones don't expose it),
  try `/mnt/host/c` instead.
- Copying a file *out* of Windows into the mount: stage it somewhere under
  the Windows drive first, then `cp` it in from inside the `wsl -- sh -c`
  call - simpler than fighting quoting across three shells (PowerShell ->
  `wsl` -> `sh`).

## Gotchas to know before you hit them
- Hyper-V's disk cmdlets (`Convert-VHD`, `Resize-VHD`) refuse to touch a
  file flagged as an NTFS sparse file ("must not be sparse", `0xC03A001A`).
  Fix: `Copy-Item` the file first - a plain copy materializes a normal,
  fully-allocated file.
- 7-Zip can only *read* ext4 - no write support at all.

---
*Started small on 2026-09-09 during the QA Terraform session - add to this
as new cases come up.*
