locals {
  used_hypervisors = toset([
    for vm in values(local.contexts[var.context].vms) : vm.hypervisor
  ])
}

provider "proxmox" {
  alias = "hypervisors"

  for_each = {
    for id, config in var.hypervisors.proxmox :
    id => config
    if contains(local.used_hypervisors, id)
  }

  endpoint  = each.value.endpoint
  insecure  = each.value.insecure
  api_token = "${each.value.user}@pam!${each.value.token_id}=${var.hypervisor_secrets.proxmox[each.key].token_secret}"

  ssh {
    agent       = false
    username    = each.value.user
    private_key = file(pathexpand(each.value.ssh_private_key_path))
  }
}

provider "libvirt" {
  alias = "hypervisors"

  for_each = {
    for id, config in var.hypervisors.libvirt :
    id => config
    if contains(local.used_hypervisors, id)
  }

  uri = "qemu+ssh://${each.value.ssh_user}@${each.value.ssh_host}:${each.value.ssh_port}/system?keyfile=${pathexpand(each.value.ssh_private_key_path)}&known_hosts_verify=ignore"
}

provider "random" {}

provider "null" {}

provider "local" {}

provider "http" {}

provider "external" {}
