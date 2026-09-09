variable "hyperv_host" {
  description = "Hostname/IP of the Hyper-V host to provision against. This is the local laptop itself, reached over WinRM."
  type        = string
  default     = "127.0.0.1"
}

variable "hyperv_port" {
  description = "WinRM port on the Hyper-V host."
  type        = number
  default     = 5985
}

variable "hyperv_user" {
  description = "Local Windows administrator account used to authenticate WinRM calls to the Hyper-V host. Never hardcode this - pass via the TF_VAR_hyperv_user environment variable or a git-ignored terraform.tfvars."
  type        = string
}

variable "hyperv_password" {
  description = "Password for hyperv_user. Never hardcode this - pass via the TF_VAR_hyperv_password environment variable or a git-ignored terraform.tfvars."
  type        = string
  sensitive   = true
}

variable "external_switch_name" {
  description = "Name of the pre-existing Hyper-V external virtual switch. Not managed by Terraform - it already exists on the host."
  type        = string
  default     = "MyExternalSwitch"
}

variable "vm_storage_root" {
  description = "Root directory on the Hyper-V host where all QA VM files (golden image, per-VM disks, seed ISOs, VM config) are stored."
  type        = string
  default     = "C:/HyperV/qa"
}

variable "ubuntu_image_url" {
  description = "URL of Ubuntu 24.04 LTS's GENERIC cloud image (qcow2, not tied to any cloud provider - unlike the Azure-flavored VHD, it carries no cloud-specific cloud-init restrictions). Converted to VHDX locally via qemu-img. It's BIOS/MBR-bootable, which is why the VMs built from it are Generation 1."
  type        = string
  default     = "https://cloud-images.ubuntu.com/releases/noble/release/ubuntu-24.04-server-cloudimg-amd64.img"
}

variable "qemu_img_url" {
  description = "URL of a standalone qemu-img Windows build (not the full QEMU emulator suite), used to convert the qcow2 cloud image to VHDX - Hyper-V's native Convert-VHD doesn't understand qcow2."
  type        = string
  default     = "https://github.com/fdcastel/qemu-img-windows-x64/releases/download/v10.0.0/qemu-img-windows-x64-v10.0.0.zip"
}

variable "golden_disk_size_gb" {
  description = "Virtual size, in GB, that the shared golden VHDX is resized to after conversion. Both VM disks (differencing children off this image) inherit this capacity; cloud-init's growpart module expands each guest's root filesystem to fill it on first boot."
  type        = number
  default     = 40
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key injected into each VM via cloud-init, for Ansible (and you) to connect with."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_username" {
  description = "Username created on each VM via cloud-init."
  type        = string
  default     = "ubuntu"
}

variable "ip_prefix_length" {
  description = "CIDR prefix length for the LAN subnet the VMs are statically addressed on."
  type        = number
  default     = 24
}

variable "gateway" {
  description = "LAN default gateway (the home router), also used as the VMs' DNS server."
  type        = string
  default     = "192.168.1.254"
}

variable "dns_servers" {
  type    = list(string)
  default = ["192.168.1.254"]
}

variable "control_plane_ip" {
  description = "Static IP for the k3s control-plane node. Outside the router's DHCP pool (192.168.1.105-200)."
  type        = string
  default     = "192.168.1.201"
}

variable "control_plane_vcpu" {
  type    = number
  default = 2
}

variable "control_plane_memory_gb" {
  type    = number
  default = 3
}

variable "worker_ip" {
  description = "Static IP for the k3s worker node. Outside the router's DHCP pool (192.168.1.105-200)."
  type        = string
  default     = "192.168.1.202"
}

variable "worker_vcpu" {
  type    = number
  default = 2
}

variable "worker_memory_gb" {
  type    = number
  default = 6
}
