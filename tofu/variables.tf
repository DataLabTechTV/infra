variable "context" {
  type        = string
  description = "Deployment context definiting an infrastructure environment."
  default     = "lab"
}

variable "vm_ssh_public_key_path" {
  type        = string
  description = "Path to the SSH public key used to access the VMs."
  default     = "~/.ssh/vms.pub"
}

variable "hypervisors" {
  description = "Hypervisor configurations grouped by implementation."

  type = object({
    proxmox = map(object({
      endpoint             = string
      insecure             = optional(bool, false)
      node                 = optional(string, "pve")
      user                 = optional(string, "terraform")
      token_id             = string
      ssh_private_key_path = optional(string, "~/.ssh/proxmox")
    }))

    libvirt = map(object({
      ssh_host             = string
      ssh_port             = optional(number, 22)
      ssh_user             = optional(string, "core")
      ssh_private_key_path = optional(string, "~/.ssh/libvirt")
    }))
  })

  validation {
    condition = alltrue([
      for h in values(var.hypervisors.proxmox) :
      can(regex("^https://", h.endpoint)) &&
      trimspace(h.token_id) != "" &&
      trimspace(h.node) != "" &&
      trimspace(h.user) != ""
    ])

    error_message = "Proxmox configurations require a valid HTTPS endpoint, token ID, node, and user."
  }

  validation {
    condition = alltrue([
      for h in values(var.hypervisors.libvirt) :
      trimspace(h.ssh_host) != "" &&
      h.ssh_port >= 1 &&
      h.ssh_port <= 65535 &&
      trimspace(h.ssh_user) != ""
    ])

    error_message = "Libvirt configurations require a valid SSH host, port, and user."
  }
}

variable "hypervisor_secrets" {
  description = "Sensitive hypervisor credentials."
  sensitive   = true

  type = object({
    proxmox = map(object({
      token_secret = string
    }))
  })

  validation {
    condition = alltrue([
      for secret in values(var.hypervisor_secrets.proxmox) :
      trimspace(secret.token_secret) != ""
    ])

    error_message = "Proxmox token secrets must not be empty."
  }
}

check "proxmox_secrets" {
  assert {
    condition = alltrue([
      for name in keys(var.hypervisors.proxmox) :
      contains(keys(var.hypervisor_secrets.proxmox), name)
    ])

    error_message = "Every Proxmox hypervisor must have a corresponding secret."
  }
}
