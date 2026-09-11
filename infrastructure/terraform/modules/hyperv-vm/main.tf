locals {
  disk_path      = "${var.vm_root_directory}/disk.vhdx"
  seed_iso_path  = "${var.vm_root_directory}/seed.iso"
  cloud_init_dir = "${path.module}/.rendered/${var.name}"
}

# Cloud-init NoCloud datasource files. Hyper-V has no network metadata service
# (unlike AWS/Azure/GCP), so cloud-init instead looks for a volume labeled
# CIDATA attached as a drive - that's what the ISO built below provides.
resource "local_file" "user_data" {
  filename = "${local.cloud_init_dir}/user-data"
  content = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
    hostname       = var.hostname
    ssh_username   = var.ssh_username
    ssh_public_key = var.ssh_public_key
  })
}

resource "local_file" "meta_data" {
  filename = "${local.cloud_init_dir}/meta-data"
  content = templatefile("${path.module}/templates/meta-data.yaml.tftpl", {
    hostname = var.hostname
  })
}

resource "local_file" "network_config" {
  filename = "${local.cloud_init_dir}/network-config"
  content = templatefile("${path.module}/templates/network-config.yaml.tftpl", {
    static_ip_address = var.static_ip_address
    ip_prefix_length  = var.ip_prefix_length
    gateway           = var.gateway
    dns_servers       = var.dns_servers
  })
}

data "archive_file" "cloud_init_seed" {
  type        = "zip"
  source_dir  = local.cloud_init_dir
  output_path = "${local.cloud_init_dir}.zip"

  depends_on = [
    local_file.user_data,
    local_file.meta_data,
    local_file.network_config,
  ]
}

resource "hyperv_iso_image" "cloud_init_seed" {
  # Must be uppercase - the provider validates this even though cloud-init
  # itself matches the label case-insensitively.
  volume_name               = "CIDATA"
  source_zip_file_path      = data.archive_file.cloud_init_seed.output_path
  source_zip_file_path_hash = data.archive_file.cloud_init_seed.output_sha
  destination_iso_file_path = local.seed_iso_path
  # Must be a recordable/generic type, not "dvdrom" - DVD-ROM is a read-only,
  # factory-pressed physical media type, and the authoring API can't create
  # content as that type. "disk" is a plain ISO file, no physical-media
  # semantics.
  iso_media_type            = "disk"
  # Plain iso9660 (Level 1) can't represent our lowercase, hyphenated,
  # >8-character filenames (user-data, meta-data, network-config) - without
  # Joliet, they get mangled to 8.3 uppercase names and cloud-init can't find
  # them by their real names, silently skipping our config. Linux's ISO
  # reader prefers the Joliet tree (with correct filenames) when present.
  iso_file_system_type = "iso9660|joliet"
}

# Differencing disk off the shared golden image - only this VM's deltas are
# stored here, not a full copy. See environments/qa/golden-image.tf for why.
# Built via local-exec (native New-VHD -Differencing) rather than the
# hyperv_vhd resource: that resource's `parent_path` and `size` arguments are
# schema-level mutually exclusive (rejected at plan time if both are set),
# yet its create script unconditionally demands `size` be set regardless
# (fails at apply time if it's omitted) - a genuine contradiction in the
# provider, not something any argument combination can satisfy. Native
# New-VHD -Differencing doesn't take a size at all - a differencing disk
# always inherits its parent's, which is exactly what we want anyway.
resource "null_resource" "disk" {
  triggers = {
    disk_path   = local.disk_path
    parent_path = var.parent_vhd_path
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-Command"]
    command     = <<-EOT
      $ErrorActionPreference = "Stop"
      $diskPath = "${local.disk_path}"
      $parentPath = "${var.parent_vhd_path}"

      if (Test-Path $diskPath) {
        Write-Host "Disk already exists at $diskPath, skipping."
        exit 0
      }

      New-Item -ItemType Directory -Force -Path (Split-Path $diskPath) | Out-Null
      New-VHD -Path $diskPath -ParentPath $parentPath -Differencing | Out-Null
      Write-Host "Created differencing disk at $diskPath"
    EOT
  }
}

resource "hyperv_machine_instance" "vm" {
  name = var.name
  # Generation 1 (BIOS/MBR) because the official Ubuntu Hyper-V/Azure cloud
  # image is built BIOS-bootable - Generation 2 needs a GPT/UEFI-bootable
  # image, which would mean converting from Ubuntu's qcow2 image via a
  # separate QEMU install just for that one step.
  generation = 1
  path       = var.vm_root_directory
  notes      = "Managed by Terraform - infrastructure/terraform/environments/qa"

  processor_count = var.vcpu_count

  # static_memory and dynamic_memory are mutually exclusive - only set
  # static_memory = true here, don't also set dynamic_memory = false.
  static_memory        = true
  memory_startup_bytes = var.memory_bytes
  memory_minimum_bytes = var.memory_bytes
  memory_maximum_bytes = var.memory_bytes

  # "Nothing" rather than "StartIfRunning": this is a laptop, not an
  # always-on server, so VMs shouldn't silently launch themselves whenever
  # the host boots. "ShutDown" (graceful ACPI, via integration services)
  # rather than "Save" on host shutdown avoids leaving a saved-state file
  # (equal in size to the VM's RAM) sitting on the constrained disk.
  automatic_start_action = "Nothing"
  automatic_stop_action  = "ShutDown"

  state = "Running"

  network_adaptors {
    name                = "eth0"
    switch_name         = var.switch_name
    dynamic_mac_address = true
  }

  hard_disk_drives {
    controller_type     = "Ide"
    controller_number   = 0
    controller_location = 0
    path                = local.disk_path
  }

  dvd_drives {
    controller_number   = 1
    controller_location = 0
    path                = hyperv_iso_image.cloud_init_seed.destination_iso_file_path
  }

  integration_services = {
    "Guest Service Interface" = false
    "Heartbeat"               = true
    "Key-Value Pair Exchange" = true
    "Shutdown"                = true
    "Time Synchronization"    = true
    "VSS"                     = true
  }

  # local.disk_path is a plain string, not a resource attribute reference,
  # so Terraform can't infer this dependency the way it does for the ISO
  # drive above - without this, the VM could be created before the disk file
  # exists.
  depends_on = [null_resource.disk]
}
