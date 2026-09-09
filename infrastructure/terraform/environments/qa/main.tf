locals {
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

module "control_plane" {
  source = "../../modules/hyperv-vm"

  name              = "qa-control-plane"
  hostname          = "qa-control-plane"
  vcpu_count        = var.control_plane_vcpu
  memory_bytes      = var.control_plane_memory_gb * 1024 * 1024 * 1024
  vm_root_directory = "${var.vm_storage_root}/control-plane"
  parent_vhd_path   = local.golden_image_path
  switch_name       = var.external_switch_name

  static_ip_address = var.control_plane_ip
  ip_prefix_length  = var.ip_prefix_length
  gateway           = var.gateway
  dns_servers       = var.dns_servers

  ssh_public_key = local.ssh_public_key
  ssh_username   = var.ssh_username

  # parent_vhd_path is a plain string, so Terraform can't infer the dependency
  # on its own - this forces the module to wait until the golden image build
  # finishes before creating anything.
  depends_on = [null_resource.golden_image]
}

module "worker" {
  source = "../../modules/hyperv-vm"

  name              = "qa-worker"
  hostname          = "qa-worker"
  vcpu_count        = var.worker_vcpu
  memory_bytes      = var.worker_memory_gb * 1024 * 1024 * 1024
  vm_root_directory = "${var.vm_storage_root}/worker"
  parent_vhd_path   = local.golden_image_path
  switch_name       = var.external_switch_name

  static_ip_address = var.worker_ip
  ip_prefix_length  = var.ip_prefix_length
  gateway           = var.gateway
  dns_servers       = var.dns_servers

  ssh_public_key = local.ssh_public_key
  ssh_username   = var.ssh_username

  depends_on = [null_resource.golden_image]
}
