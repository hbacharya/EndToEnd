variable "name" {
  description = "Hyper-V virtual machine name."
  type        = string
}

variable "hostname" {
  description = "Guest OS hostname, set via cloud-init."
  type        = string
}

variable "vcpu_count" {
  type = number
}

variable "memory_bytes" {
  description = "Static memory allocation. Dynamic Memory is intentionally not used - Hyper-V's memory ballooning would let the host reclaim RAM from the VM after boot, which desyncs kubelet's view of node capacity from what's actually available."
  type        = number
}

variable "vm_root_directory" {
  description = "Directory on the Hyper-V host where this VM's disk, seed ISO, and VM configuration files are stored."
  type        = string
}

variable "parent_vhd_path" {
  description = "Path to the shared golden/base VHDX this VM's disk is created as a differencing child of."
  type        = string
}

variable "switch_name" {
  description = "Name of the (pre-existing, unmanaged) Hyper-V virtual switch to attach the VM's network adapter to."
  type        = string
}

variable "static_ip_address" {
  type = string
}

variable "ip_prefix_length" {
  type    = number
  default = 24
}

variable "gateway" {
  type = string
}

variable "dns_servers" {
  type = list(string)
}

variable "ssh_public_key" {
  description = "SSH public key content (not a path) injected via cloud-init."
  type        = string
}

variable "ssh_username" {
  type    = string
  default = "ubuntu"
}
