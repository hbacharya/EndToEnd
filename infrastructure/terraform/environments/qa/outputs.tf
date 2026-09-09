output "control_plane_ip" {
  value = module.control_plane.ip_address
}

output "worker_ip" {
  value = module.worker.ip_address
}
