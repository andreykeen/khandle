variable "project_name" {
  description = "The name of the project"
  type        = string
}

variable "network_zone" {
  description = "The network zone"
  type        = string
}

variable "location" {
  description = "The location"
  type        = string
}

variable "base_domain" {
  description = "The domain to use for the cluster"
  type        = string
}

variable "private_cidr_block_primary" {
  type        = string
  description = "The CIDR block for the primary private network"
}

variable "private_cidr_block_secondary" {
  type        = string
  description = "The CIDR block for the secondary private network"
}

variable "ssh_public_key" {
  description = "The SSH key ID or name for the nodes"
  type        = string
}

variable "cluster_nodes" {
  description = "List of Kubernetes cluster nodes"
  type = list(object({
    name                      = string
    server_type               = string
    private_network_primary   = optional(bool, false)
    private_network_secondary = optional(bool, false)
  }))
  default = []
}
