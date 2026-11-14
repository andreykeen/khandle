output "cluster_nodes" {
  value = {
    for name, node in local.nodes : name => {
      node_name            = hcloud_server.node[name].name
      public_ip            = hcloud_server.node[name].ipv4_address
      private_ip_primary   = node.private_ip_primary
      private_ip_secondary = node.private_ip_secondary
      ssh_command          = "ssh -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no -o LogLevel=ERROR -l root ${hcloud_server.node[name].ipv4_address}"
    }
  }
}
