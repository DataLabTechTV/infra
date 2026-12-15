vm_ssh_public_key_path = "~/.ssh/vms.pub"

hypervisors = {
  proxmox = {
    proxmox-01 = {
      endpoint             = "https://proxmox.lan:8006"
      node                 = "pve"
      user                 = "terraform"
      token_id             = "dlt"
      insecure             = true
      ssh_private_key_path = "~/.ssh/proxmox"
    }
  }

  libvirt = {
    libvirt-01 = {
      ssh_host             = "libvirt.lan"
      ssh_port             = 22
      ssh_user             = "core"
      ssh_private_key_path = "~/.ssh/libvirt"
    }
  }
}

hypervisor_secrets = {
  proxmox = {
    proxmox-01 = {
      token_secret = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
    }
  }
}
