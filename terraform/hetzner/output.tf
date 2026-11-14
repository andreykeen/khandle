output "cluster_nodes" {
  value = {
    cluster-1 = module.cluster-1.cluster_nodes
  }
}
