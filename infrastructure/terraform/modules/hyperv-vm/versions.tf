# A child module needs its OWN required_providers block for any provider it
# uses - it does not inherit the root module's provider source mapping.
# Without this, Terraform assumes the default hashicorp/<name> registry
# namespace and fails to resolve hyperv_* resources to taliesins/hyperv.
terraform {
  required_providers {
    hyperv = {
      source = "taliesins/hyperv"
    }
    archive = {
      source = "hashicorp/archive"
    }
    local = {
      source = "hashicorp/local"
    }
  }
}
