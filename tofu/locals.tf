locals {
  // Each context is an infrastructure configuration, followed by
  // a category (e.g., vms), and one or multiple hosts.
  contexts = {
    lab = {
      vms = {
        core = {
          hypervisor = "libvirt-01"
          vm_id = 301
          cpu = {
            cores = 4
            hotplugged = 2
          }
          memory = {
            dedicated = 2048
            floating = 2048
          }
          size = 16
          autostart = true
        },
        proxy = {
          hypervisor = "libvirt-01"
          vm_id = 302
          cpu = {
            cores = 8
            hotplugged = 4
          }
          memory = {
            dedicated = 4096
            floating  = 4096
          }
          size = 200
          autostart = true
        },
        data = {
          hypervisor = "libvirt-01"
          vm_id = 303
          cpu = {
            cores = 12
            hotplugged = 8
          }
          memory = {
            dedicated = 6144
            floating  = 6144
          }
          size = 100
          autostart = true
        },
        forge = {
          hypervisor = "libvirt-01"
          vm_id = 304
          cpu = {
            cores = 16
            hotplugged = 8
          }
          memory = {
            dedicated = 12288
            floating  = 12288
          }
          size = 200
          autostart = true
        },
        gpu = {
          hypervisor = "proxmox-01"
          vm_id = 305
          cpu = {
            cores = 16
            hotplugged = 16
          }
          memory = {
            dedicated = 26624
            floating = 26624
          }
          size = 150
          gpu = true
          autostart = true
        },
        dev = {
          hypervisor = "libvirt-01"
          vm_id = 306
          cpu = {
            cores = 8
            hotplugged = 4
          }
          memory = {
            dedicated = 2048
            floating = 2048
          },
          size = 50
          autostart = true
        }
      }
    }
  }
}
