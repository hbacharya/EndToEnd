[← Back to runbook index](README.md)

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
   `windows_386`. If it's wrong, either:
   - Download the `windows_amd64` zip manually from
     [the official Terraform downloads page](https://developer.hashicorp.com/terraform/downloads)
     and extract it to `C:\Program Files\Terraform`, or
   - Run this PowerShell script to do the same thing automatically:
     ```powershell
     $version = "1.16.1"
     $url = "https://releases.hashicorp.com/terraform/$version/terraform_${version}_windows_amd64.zip"
     $zipPath = "$env:TEMP\terraform_amd64.zip"
     Invoke-WebRequest -Uri $url -OutFile $zipPath
     Expand-Archive -Path $zipPath -DestinationPath "C:\Program Files\Terraform" -Force
     Remove-Item $zipPath
     ```

   Either way, `C:\Program Files\Terraform` also needs to be on `PATH`, or
   `terraform` won't be found from a fresh terminal. From an elevated
   PowerShell:
   ```powershell
   [Environment]::SetEnvironmentVariable(
     "Path",
     $env:Path + ";C:\Program Files\Terraform",
     "Machine"
   )
   ```
   Open a new terminal window afterward - existing ones won't pick up the
   change.

   ("amd64" is just the generic 64-bit x86 architecture name - it runs fine on
   Intel CPUs too, it's not AMD-brand-specific.)

2. **A Hyper-V external switch** (this setup assumes one named
   `MyExternalSwitch` - override via the `external_switch_name` variable if
   yours differs). Terraform does not create or manage this switch. Verify
   one exists, from an elevated PowerShell:
   ```powershell
   Get-VMSwitch -Name "MyExternalSwitch" -SwitchType External
   ```
   If that errors ("no switch found"), create it:
   ```powershell
   Get-NetAdapter   # find your physical adapter's Name (e.g. "Ethernet", "Wi-Fi")
   New-VMSwitch -Name "MyExternalSwitch" -NetAdapterName "<adapter-name>" -AllowManagementOS $true
   ```
   `-AllowManagementOS $true` keeps the host itself able to use the network
   through this switch, not just the VMs - without it, the host loses its
   own network connection the moment the switch is created.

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
   `ssh_public_key_path` variable if you use a different key. Check if one
   already exists:
   ```powershell
   Test-Path ~/.ssh/id_rsa.pub
   ```
   If that's `False`, generate one:
   ```powershell
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa
   ```
   Leave the passphrase empty if this key will be used non-interactively
   (e.g. by Ansible later) - a passphrase-protected key would otherwise
   prompt every time it's used.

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

## See also

[`docs/troubleshooting/`](../troubleshooting/README.md) for problems already hit
while running this - the differencing-disk, ISO-encoding, and provider
schema quirks are now commented directly in the relevant `.tf` files
instead.
