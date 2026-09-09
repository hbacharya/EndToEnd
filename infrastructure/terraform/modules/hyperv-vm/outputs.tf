output "name" {
  value = hyperv_machine_instance.vm.name
}

output "ip_address" {
  # Echoed back rather than read from Hyper-V's guest-reported IP (the
  # provider's network_adaptors.ip_addresses attribute), since that depends on
  # Linux Integration Services being up and reporting - this value is what we
  # told cloud-init to configure, and is known before the VM even boots.
  value = var.static_ip_address
}
