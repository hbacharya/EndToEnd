# Hyper-V concepts

Notes from building the QA k3s VMs on local Hyper-V - see
[`terraform.md`](terraform.md) for how these get provisioned, and
[`docs/runbooks/qa-terraform.md`](../../runbooks/qa-terraform.md) for the operational how-to.

---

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
- **Fixed vs Dynamic vs Differencing** disks = a separate axis again: Fixed
  allocates full size on the host disk immediately; Dynamic starts small and
  grows as the guest writes data; Differencing is a child that only stores
  its *deltas* from a shared parent disk (used for our per-VM disks, off one
  shared golden image, to save disk space).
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

## WinRM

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
