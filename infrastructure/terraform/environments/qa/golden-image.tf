# Shared base disk for both VMs. Downloaded and converted once, then each VM's
# own disk is a Hyper-V differencing VHDX that only stores its deltas from this
# parent - this matters because the laptop only has ~140GB free, and two full
# copies of a growing OS disk would eat into that fast. Terraform's built-in
# resource types can't drive this pipeline (download -> convert -> resize), so
# it's a local-exec script. Because Resize-VHD is a Hyper-V cmdlet,
# `terraform apply` needs to run from an elevated PowerShell session for this
# step to succeed - the WinRM-authenticated hyperv_* resources don't have that
# requirement, but this local-exec step runs directly under the Terraform
# process's own privileges, not over WinRM.
#
# We use Ubuntu's GENERIC cloud image (qcow2), not the Azure-flavored VHD we
# started with - the Azure image ships cloud-init hard-restricted to the Azure
# datasource only, which never resolves on plain Hyper-V, silently breaking
# our whole cloud-init seed-ISO mechanism (wrong IPs, no hostname, long boot
# hangs). The generic image carries no cloud-provider-specific tuning. See
# docs/learning/concepts/case-study-azure-datasource.md for the full story of how that
# was found and why this is the more standard approach generally (every major
# distro - Ubuntu, Debian, Rocky, AlmaLinux - publishes a "generic" cloud
# image in qcow2 for exactly this kind of non-cloud-provider use, converted
# to whatever the target hypervisor needs).
locals {
  golden_image_dir  = "${var.vm_storage_root}/golden"
  golden_image_path = "${local.golden_image_dir}/ubuntu-24.04-golden.vhdx"
  qemu_img_dir      = "${var.vm_storage_root}/tools/qemu-img"
}

resource "null_resource" "golden_image" {
  triggers = {
    image_url      = var.ubuntu_image_url
    golden_disk_gb = var.golden_disk_size_gb
    golden_path    = local.golden_image_path
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-Command"]
    command     = <<-EOT
      $ErrorActionPreference = "Stop"
      $goldenDir = "${local.golden_image_dir}"
      $goldenPath = "${local.golden_image_path}"
      $qemuImgDir = "${local.qemu_img_dir}"
      $targetSizeBytes = ${var.golden_disk_size_gb}GB

      if (Test-Path $goldenPath) {
        Write-Host "Golden image already exists at $goldenPath, skipping build."
        exit 0
      }

      # qemu-img is needed to convert Ubuntu's qcow2 cloud image to VHDX -
      # Windows/Hyper-V's native Convert-VHD only understands VHD/VHDX, not
      # qcow2. Fetched automatically (a small standalone binary, not the full
      # QEMU emulator suite) so this pipeline has no manual prerequisite step
      # beyond what's already documented in docs/runbooks/qa-terraform.md.
      $qemuImgExe = Get-ChildItem -Path $qemuImgDir -Filter "qemu-img.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
      if (-not $qemuImgExe) {
        Write-Host "Downloading qemu-img..."
        New-Item -ItemType Directory -Force -Path $qemuImgDir | Out-Null
        $qemuImgZip = Join-Path $qemuImgDir "qemu-img.zip"
        Invoke-WebRequest -Uri "${var.qemu_img_url}" -OutFile $qemuImgZip
        Expand-Archive -Path $qemuImgZip -DestinationPath $qemuImgDir -Force
        Remove-Item -Force $qemuImgZip
        $qemuImgExe = Get-ChildItem -Path $qemuImgDir -Filter "qemu-img.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
      }
      if (-not $qemuImgExe) {
        throw "qemu-img.exe not found after download/extract in $qemuImgDir"
      }

      New-Item -ItemType Directory -Force -Path $goldenDir | Out-Null
      $downloadDir = Join-Path $goldenDir "download"
      New-Item -ItemType Directory -Force -Path $downloadDir | Out-Null

      $qcow2Path = Join-Path $downloadDir "ubuntu-cloudimg.qcow2"
      if (Test-Path $qcow2Path) {
        Write-Host "Cloud image already downloaded, skipping."
      } else {
        Write-Host "Downloading Ubuntu generic cloud image from ${var.ubuntu_image_url} ..."
        Invoke-WebRequest -Uri "${var.ubuntu_image_url}" -OutFile $qcow2Path
      }

      $intermediateVhdx = Join-Path $goldenDir "ubuntu-24.04-base.vhdx"
      if (Test-Path $intermediateVhdx) {
        Write-Host "Already converted to VHDX, skipping."
      } else {
        Write-Host "Converting qcow2 to dynamic VHDX via qemu-img..."
        & $qemuImgExe.FullName convert -p -O vhdx -o subformat=dynamic $qcow2Path $intermediateVhdx
        if ($LASTEXITCODE -ne 0) {
          throw "qemu-img convert failed with exit code $LASTEXITCODE"
        }
      }

      # Unlike Convert-VHD's own output, qemu-img's VHDX output gets flagged
      # as an NTFS sparse file (likely its own efficiency optimization) -
      # Resize-VHD refuses to touch sparse files ("must not be sparse",
      # 0xC03A001A), same underlying issue we hit with the tar-extracted
      # Azure VHD earlier. A plain Copy-Item materializes a normal,
      # fully-allocated copy to work around it.
      $materializedVhdx = Join-Path $goldenDir "ubuntu-24.04-base-materialized.vhdx"
      if (-not (Test-Path $materializedVhdx)) {
        Write-Host "Materializing sparse VHDX to a plain file..."
        Copy-Item -Path $intermediateVhdx -Destination $materializedVhdx -Force
      }
      Remove-Item -Force $intermediateVhdx

      Write-Host "Resizing golden image to $targetSizeBytes bytes..."
      Resize-VHD -Path $materializedVhdx -SizeBytes $targetSizeBytes

      Move-Item -Path $materializedVhdx -Destination $goldenPath

      Write-Host "Cleaning up download artifacts..."
      Remove-Item -Recurse -Force $downloadDir

      Write-Host "Golden image ready at $goldenPath"
    EOT
  }
}
