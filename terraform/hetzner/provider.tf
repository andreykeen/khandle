terraform {
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.70"
    }
  }
}

# The token comes from the HCLOUD_TOKEN environment variable (see .env).
provider "hcloud" {}
