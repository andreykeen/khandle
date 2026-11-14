resource "hcloud_ssh_key" "nodebot" {
  name       = "${var.project_name}-nodebot"
  public_key = file(pathexpand(var.ssh_public_key_file))

  labels = {
    "project" : var.project_name
  }
}
