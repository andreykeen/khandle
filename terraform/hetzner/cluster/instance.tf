locals {
  # Private IPs are derived from the node position in the list: .2, .3, ...
  nodes = {
    for idx, node in var.cluster_nodes : node.name => merge(node, {
      fqdn                 = "${var.location}-${node.name}.${var.base_domain}"
      hostname             = "${var.location}-${node.name}"
      private_ip_primary   = node.private_network_primary ? cidrhost(var.private_cidr_block_primary, idx + 2) : null
      private_ip_secondary = node.private_network_secondary ? cidrhost(var.private_cidr_block_secondary, idx + 2) : null
    })
  }
}

resource "hcloud_server" "node" {
  for_each = local.nodes

  name        = each.value.fqdn
  image       = "ubuntu-24.04"
  server_type = each.value.server_type
  location    = var.location
  ssh_keys    = [var.ssh_public_key]

  public_net {
    ipv4_enabled = true
    ipv6_enabled = false
  }

  user_data = templatefile("${path.module}/templates/cloud-init.yaml", {
    hostname = each.value.hostname
    fqdn     = each.value.fqdn
  })

  # Primary private network
  dynamic "network" {
    for_each = each.value.private_network_primary ? [1] : []
    content {
      network_id = hcloud_network.network_primary.id
      subnet_id  = hcloud_network_subnet.subnet_primary.id
      ip         = each.value.private_ip_primary
      alias_ips  = []
    }
  }

  # Secondary private network
  dynamic "network" {
    for_each = each.value.private_network_secondary ? [1] : []
    content {
      network_id = hcloud_network.network_secondary.id
      subnet_id  = hcloud_network_subnet.subnet_secondary.id
      ip         = each.value.private_ip_secondary
      alias_ips  = []
    }
  }

  labels = {
    "project" : var.project_name
    "environment" : "testing"
  }

  depends_on = [
    hcloud_network_subnet.subnet_primary,
    hcloud_network_subnet.subnet_secondary
  ]
}
