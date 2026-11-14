resource "hcloud_network" "network_primary" {
  name     = "${var.project_name}-${var.location}-primary"
  ip_range = var.private_cidr_block_primary
}

resource "hcloud_network_subnet" "subnet_primary" {
  network_id   = hcloud_network.network_primary.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = cidrsubnet(var.private_cidr_block_primary, 0, 0)
}

resource "hcloud_network" "network_secondary" {
  name     = "${var.project_name}-${var.location}-secondary"
  ip_range = var.private_cidr_block_secondary
}

resource "hcloud_network_subnet" "subnet_secondary" {
  network_id   = hcloud_network.network_secondary.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = cidrsubnet(var.private_cidr_block_secondary, 0, 0)
}
