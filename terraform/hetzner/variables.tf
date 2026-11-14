variable "project_name" {
  description = "The name of the project"
  type        = string
}

variable "ssh_public_key_file" {
  description = "Path to the SSH public key injected into the nodes"
  type        = string
  default     = "~/.ssh/piano-nodebot-new.pub"
}
