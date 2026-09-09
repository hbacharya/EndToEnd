# Runbook: QA Hyper-V VMs via Terraform

Provisions the two Ubuntu VMs (`qa-control-plane`, `qa-worker`) for the QA k3s
cluster, using the `taliesins/hyperv` Terraform provider against the local
laptop's Hyper-V host. Config lives in `infrastructure/terraform/environments/qa`
(root module) and `infrastructure/terraform/modules/hyperv-vm` (reusable VM
module).

This runbook covers Terraform only - it does not install k3s or bootstrap
ArgoCD. That's a separate, not-yet-started phase (Ansible), and doesn't affect
anything below.

## Prerequisites (one-time)

1. **64-bit Terraform.** The `taliesins/hyperv` provider has no 32-bit Windows
   build. Check with `terraform version` - it must say `windows_amd64`, not
   `windows_386`. If it's wrong:
   ```powershell
   $version = "1.16.1"
   $url = "https://releases.hashicorp.com/terraform/$version/terraform_${version}_windows_amd64.zip"
   $zipPath = "$env:TEMP\terraform_amd64.zip"
   Invoke-WebRequest -Uri $url -OutFile $zipPath
   Expand-Archive -Path $zipPath -DestinationPath "C:\Program Files\Terraform" -Force
   Remove-Item $zipPath
   ```
   ("amd64" is just the generic 64-bit x86 architecture name - it runs fine on
   Intel CPUs too, it's not AMD-brand-specific.)

2. **A Hyper-V external switch already exists** (this setup assumes one named
   `MyExternalSwitch` - override via the `external_switch_name` variable if
   yours differs). Terraform does not create or manage this switch.

3. **WinRM enabled**, so the provider can reach the Hyper-V host (even for
   `localhost`, this provider always talks over WinRM, never a local API). In
   an elevated PowerShell:
   ```powershell
   Enable-PSRemoting -Force -SkipNetworkProfileCheck
   Set-Item WSMan:\localhost\Service\AllowUnencrypted -Value $true
   Set-Item WSMan:\localhost\Service\Auth\Basic -Value $true
   Set-Item WSMan:\localhost\Client\Auth\Basic -Value $true
   Set-Item WSMan:\localhost\Client\TrustedHosts -Value "localhost" -Force
   Set-Item WSMan:\localhost\MaxEnvelopeSizekb -Value 8192
   Set-Item WSMan:\localhost\Shell\MaxMemoryPerShellMB -Value 1024
   Set-Item WSMan:\localhost\Shell\MaxShellsPerUser -Value 30
   Restart-Service WinRM
   Test-WSMan localhost   # should return provider info, not an error
   ```

4. **A dedicated local Windows account for Terraform to authenticate as.**
   Don't use your regular Windows login, especially if it's linked to a
   Microsoft account (Outlook password etc.) - create a separate local
   account scoped to this automation, same reasoning as not reusing a
   personal SSH key. In an elevated PowerShell:
   ```powershell
   $username = "tf-hyperv"
   $password = Read-Host "Set a NEW password for this account" -AsSecureString
   New-LocalUser -Name $username -Password $password -PasswordNeverExpires
   Add-LocalGroupMember -Group "Administrators" -Member $username
   ```
   Remember this password - you'll need it every session (see below). It's
   never stored anywhere in the repo.

5. **An SSH keypair** for cloud-init to install on both VMs (Ansible will use
   this later). Defaults to `~/.ssh/id_rsa.pub` - override via the
   `ssh_public_key_path` variable if you use a different key.

Nothing else to install manually - `golden-image.tf` fetches `qemu-img`
(used to convert Ubuntu's qcow2 cloud image to VHDX) automatically on first
run if it's not already cached under `C:\HyperV\qa\tools\qemu-img`. (An
earlier version of this pipeline used the Azure-flavored cloud image and
required WSL2 to patch a cloud-init restriction it carried - since replaced
with Ubuntu's generic, cloud-provider-agnostic image, which doesn't have
that restriction at all. See "Known gotchas" below and
[`docs/learning/concepts/case-study-azure-datasource.md`](../learning/concepts/case-study-azure-datasource.md) for the full story.)

## Every session: set credentials

The Hyper-V provider needs `hyperv_user`/`hyperv_password` to authenticate.
Never put these in a `.tf` file or a committed `.tfvars`. Set them as
environment variables for the current PowerShell session only:

```powershell
$env:TF_VAR_hyperv_user = "tf-hyperv"
$securePassword = Read-Host "tf-hyperv password" -AsSecureString
$env:TF_VAR_hyperv_password = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword))
```

This never echoes the password to the screen or leaves it in shell history.
It only lasts for the current window - if you open a new one (e.g. switching
to an elevated session for `apply`), you need to re-run this.

Alternative (persists across sessions, but leaves the password in plaintext
on disk): copy `infrastructure/terraform/environments/qa/terraform.tfvars.example`
to `terraform.tfvars` in the same folder and fill it in. That file is
git-ignored, but treat it as a real secret on your filesystem regardless.

## Standard workflow

All commands run from `infrastructure/terraform/environments/qa`.

```powershell
cd infrastructure\terraform\environments\qa

terraform init       # once, or after adding/upgrading providers or modules
terraform validate   # syntax/type check only, no WinRM connection needed
terraform plan        # preview - needs credentials set (see above), does not change anything
terraform apply       # needs credentials set AND an elevated session (see below)
```

**`apply` must run from an elevated PowerShell session.** The golden-image
build step (`Convert-VHD`/`Resize-VHD`, in `golden-image.tf`) runs as a local
script under Terraform's own process, not over WinRM - so it needs the same
admin rights any other Hyper-V PowerShell cmdlet does. `plan`/`validate`
don't execute that step (Terraform provisioners only run on `apply`), so they
work fine unelevated as long as credentials are set.

First `apply` takes a few minutes - mostly downloading the ~576MB Ubuntu
cloud image once. Subsequent applies skip the download if the golden image
already exists at `C:\HyperV\qa\golden\ubuntu-24.04-golden.vhdx`.

## Verifying it worked

- Hyper-V Manager should show `qa-control-plane` and `qa-worker`, both
  `Running`.
- Give cloud-init a minute or so after the VM shows Running, then:
  ```powershell
  ping 192.168.1.201   # control-plane
  ping 192.168.1.202   # worker
  ssh ubuntu@192.168.1.201
  ```
  (SSH key auth only - password login is disabled via cloud-init.)

## Tearing down

```powershell
terraform destroy
```
Removes both VMs and their disks/seed ISOs. The shared golden image
(`C:\HyperV\qa\golden\`) is not a Terraform-managed resource in the
destructible sense in the same way - it's built by a `null_resource`
provisioner, so `destroy` won't recreate it if left behind; delete that
folder manually if you want a fully clean slate.

## Known gotchas hit while building this

- **`hyperv_iso_image.volume_name` must be uppercase** (`CIDATA`, not
  `cidata`) - the provider validates this even though cloud-init itself
  matches the label case-insensitively.
- **`static_memory` and `dynamic_memory` are mutually exclusive** on
  `hyperv_machine_instance` - set only `static_memory = true`, don't also
  set `dynamic_memory = false`.
- **The `hyperv-vm` module needs its own `required_providers` block**
  (`modules/hyperv-vm/versions.tf`) - without it, Terraform can't resolve
  `hyperv_*` resources inside the module to the `taliesins/hyperv` provider
  and guesses the wrong registry namespace.
- The Ubuntu Hyper-V/Azure cloud image filename includes `-azure`
  (`ubuntu-24.04-server-cloudimg-amd64-azure.vhd.tar.gz`) - easy to get wrong
  from memory/assumption.
- **`Convert-VHD` fails on a sparse file** ("must not be sparse",
  `0xC03A001A`) - Windows' built-in `tar` extracts this large, mostly-empty
  fixed VHD as an NTFS sparse file, which `Convert-VHD` refuses to touch.
  `golden-image.tf` works around this with a plain `Copy-Item` to
  materialize a normal, fully-allocated copy before converting.
- **`hyperv_iso_image.iso_media_type` must be a recordable/generic type,
  not `dvdrom`** - DVD-ROM is a read-only, factory-pressed physical media
  type; the authoring API can't create content *as* that type. Use `"disk"`
  (a plain ISO file, no physical-media semantics) instead.
- **`hyperv_vhd` can't create a differencing disk at all** - a genuine
  contradiction in the provider, not just doc drift: omitting `size` fails
  at apply time ("Vhd Size must be specified"), but setting it fails at
  *plan* time ("size: conflicts with parent_path" - a real schema-level
  `ConflictsWith`). No argument combination satisfies both. Worked around by
  not using this resource for per-VM disks at all - `modules/hyperv-vm/main.tf`
  builds them with a `local-exec` running native `New-VHD -Differencing`
  instead, which doesn't take a size parameter in the first place (a
  differencing disk always inherits its parent's size natively).
- **A failed `hyperv_iso_image` create can leave a stale file behind in
  `tf-hyperv`'s `%TEMP%`, not yours** - the resource stages the cloud-init
  zip to `$env:TEMP\<name>.zip` as an internal step, but that step runs over
  WinRM authenticated as `hyperv_user` (`tf-hyperv`), so `$env:TEMP` resolves
  to *that* account's own profile (`C:\Users\tf-hyperv\AppData\Local\Temp\`),
  not the profile of whoever is running `terraform apply`. If a create fails
  right after that staging step, retrying complains the file "already
  exists" and demands a `terraform import` - it's just leftover debris, not
  a real resource. Clean it up from an elevated session (which can browse
  other users' profiles):
  ```powershell
  Get-ChildItem -Path "C:\Users\*\AppData\Local\Temp\qa-*.zip" -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
  ```
- **Cloud-init's static IP never taking effect, VM getting a DHCP-looking
  address instead, and/or very long boot hangs.** Two contributing causes,
  found in this order:
  1. Our seed ISO's cloud-init files (`user-data`, `meta-data`,
     `network-config`) are lowercase, hyphenated, and longer than 8
     characters, which plain ISO9660 (Level 1) can't represent - without the
     Joliet extension they get mangled into 8.3 uppercase names, and
     cloud-init can't find them by their real names. Fixed by
     `iso_file_system_type = "iso9660|joliet"` on `hyperv_iso_image`. This
     fix alone was **not sufficient** - the real, primary cause was:
  2. **The official Ubuntu Azure/Hyper-V image ships cloud-init hard-restricted
     to the Azure datasource only** -
     `/etc/cloud/cloud.cfg.d/90_dpkg.cfg` contains `datasource_list: [ Azure ]`.
     On plain Hyper-V, that datasource never resolves (there's no Azure
     metadata service to reach), so cloud-init never even attempts to check
     for our NoCloud seed ISO - explaining both the boot hangs (retrying
     against a metadata service that isn't there) and why the IP/hostname/SSH
     key never applied, regardless of the Joliet fix. Found by using 7-Zip to
     browse the golden VHDX's ext4 filesystem read-only (no VM boot needed) -
     see [`docs/learning/concepts/case-study-azure-datasource.md`](../learning/concepts/case-study-azure-datasource.md) for the full
     diagnostic story. **First fix:** patched the restriction via WSL2
     (mounting the image's ext4 filesystem read-write - 7-Zip can only read
     it) to add a higher-priority override file. That worked, but meant
     carrying a WSL2 dependency and an "advanced" disk-editing step in the
     pipeline just to work around one image's quirk. **Final fix:** switched
     `ubuntu_image_url` from the Azure-flavored VHD to Ubuntu's **generic**
     cloud image (qcow2, not tied to any cloud provider - converted to VHDX
     locally via `qemu-img`, fetched automatically). The generic image
     carries no cloud-specific cloud-init restriction at all, so no patching
     is needed - this removed the WSL2 dependency entirely. Every major
     distro (Ubuntu, Debian, Rocky, AlmaLinux) publishes an equivalent
     "generic"/"GenericCloud" image for exactly this non-cloud-provider use
     case.
- **`qemu-img`'s VHDX output is also flagged as an NTFS sparse file**
  (same `Resize-VHD` error as the tar-extracted Azure VHD earlier - "must
  not be sparse", `0xC03A001A`), even though `Convert-VHD`'s own output
  isn't. Same fix: a plain `Copy-Item` before resizing to materialize a
  normal, fully-allocated copy.
- **A host sleep/power event mid-`apply` can leave a VM stuck in a
  transitional state** (e.g. shown as "Shutting down" indefinitely in
  Hyper-V Manager) that even `Remove-VM -Force` refuses to touch
  ("operation cannot be performed while the object is in its current
  state"). This traces back to `automatic_stop_action = "ShutDown"`, which
  triggers a graceful guest shutdown whenever the *host* sleeps or shuts
  down - not something we want firing mid-provisioning. **Disable sleep on
  the laptop** (Settings → Power, or just stay plugged in with sleep set to
  Never) for the duration of any `apply`/`destroy` run. To recover a stuck
  VM: force it off first (`Stop-VM -Name <vm> -TurnOff -Force`), then retry
  `terraform destroy`/`apply`.
