module "cluster-1" {
  source = "./cluster"

  project_name                 = var.project_name
  network_zone                 = "eu-central"
  location                     = "fsn1" # DE Falkenstein
  private_cidr_block_primary   = "10.0.0.0/16"
  private_cidr_block_secondary = "10.1.0.0/16"
  ssh_public_key               = hcloud_ssh_key.nodebot.id
  base_domain                  = "cxense.com"

  cluster_nodes = [
    {
      name                    = "nd01"
      server_type             = "cpx22"
      private_network_primary = true
    },
    {
      name                    = "nd02"
      server_type             = "cpx22"
      private_network_primary = true
    },
    {
      name                    = "nd03"
      server_type             = "cpx22"
      private_network_primary = true
    },
    {
      name                    = "nd04"
      server_type             = "cpx22"
      private_network_primary = true
    },
  ]
}
