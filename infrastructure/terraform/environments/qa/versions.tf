terraform {
  required_version = ">= 1.7.0"

  required_providers {
    hyperv = {
      source  = "taliesins/hyperv"
      version = "~> 1.2"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

# The taliesins/hyperv provider talks to the Hyper-V host over WinRM - even for
# localhost, there is no local Hyper-V API it calls directly. We use plain HTTP
# on the default WinRM port (5985) rather than the provider's HTTPS/5986 default
# because this connection never leaves the machine (Hyper-V host == where
# `terraform apply` runs); standing up a trusted TLS listener for pure loopback
# traffic would add complexity with no real security benefit. NTLM auth still
# applies - only the transport is unencrypted.
provider "hyperv" {
  host     = var.hyperv_host
  port     = var.hyperv_port
  https    = false
  insecure = false
  use_ntlm = true
  user     = var.hyperv_user
  password = var.hyperv_password
}
