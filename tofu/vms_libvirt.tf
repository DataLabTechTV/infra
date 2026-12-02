locals {
  lv_vms = (
    local.contexts[var.context].hypervisor == "libvirt" ? {
      for name, vm in local.contexts[var.context].vms :
      name => merge({ gpu = false }, vm)
    } : {}
  )

  gpu_pci = [
    # { domain = 0, bus = 1, slot = 0, function = 0 },
    # { domain = 0, bus = 1, slot = 0, function = 1 }
    { domain = 0, bus = 6, slot = 16, function = 0 },
    { domain = 0, bus = 6, slot = 17, function = 0 }
  ]
}

resource "libvirt_pool" "context" {
  provider = libvirt.optional["active"]
  count = length(local.lv_vms) > 0 ? 1 : 0

  name = var.context
  type = "dir"

  target = {
    path = "/var/lib/libvirt/images/${var.context}"
  }

  create = {
    build     = true
    start     = true
    autostart = true
  }

  destroy = {
    delete = false
  }
}

resource "libvirt_volume" "rocky_10_base" {
  provider = libvirt.optional["active"]
  count = length(local.lv_vms) > 0 ? 1 : 0

  name = local.vm_os.filename
  pool = libvirt_pool.context[0].name

  target = {
    format = {
      type = "qcow2"
    }
  }

  create = {
    content = {
      url = local.vm_os.url
    }
  }
}

resource "libvirt_volume" "vm_disk" {
  provider = libvirt.optional["active"]
  for_each = local.lv_vms

  name = "${each.key}.qcow2"
  pool = libvirt_pool.context[0].name

  capacity      = try(each.value.size, 20)
  capacity_unit = "GiB"

  target = {
    format = {
      type = "qcow2"
    }
  }

  backing_store = {
    path   = libvirt_volume.rocky_10_base[0].path
    format = {
      type = "qcow2"
    }
  }
}

# 0.9.x: cloudinit_disk only renders a local ISO; upload it as a volume
resource "libvirt_cloudinit_disk" "vm_cfg" {
  provider = libvirt.optional["active"]
  for_each = local.lv_vms

  name = "${each.key}-cloudinit"

  user_data = templatefile("cloud-config.yaml.tftpl", {
    hostname            = each.key
    hashed_passwd       = data.external.hashed_passwd[each.key].result.hash
    ssh_authorized_keys = [file(var.vm_ssh_public_key_path)]
    extra_cmds          = []
  })

  network_config = templatefile("${path.module}/network-config.yaml.tftpl", {
    hostname = each.key
  })

  meta_data = yamlencode({
    instance-id    = each.key
    local-hostname = each.key
  })
}

resource "libvirt_volume" "vm_cfg" {
  provider = libvirt.optional["active"]
  for_each = local.lv_vms

  name   = "${each.key}-cloudinit.iso"
  pool   = libvirt_pool.context[0].name

  target = {
    format = {
      type = "iso"
    }
  }

  create = {
    content = {
      url = libvirt_cloudinit_disk.vm_cfg[each.key].path
    }
  }
}

resource "libvirt_domain" "vm" {
  provider = libvirt.optional["active"]
  for_each = local.lv_vms

  name      = each.key
  type      = "kvm"
  running   = true
  autostart = false

  vcpu        = try(each.value.cpu.cores, 1)

  memory      = try(each.value.memory.dedicated, 1024)
  memory_unit = "MiB"

  current_memory      = try(each.value.memory.floating, 1024)
  current_memory_unit = "MiB"

  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
    firmware     = "efi"
    boot_devices = [
      {
        dev = "hd"
      }
    ]
  }

  cpu = {
    mode = "host-passthrough"
  }

  features = {
    acpi = true
    apic = {}
  }

  devices = {
    graphics = [
      {
        vnc = {
          auto_port = true
          listen    = "127.0.0.1"
        }
      }
    ]

    videos = [
      {
        model = {
          type = "cirrus"
        }
      }
    ]

    consoles = [
      {
        source = {
          pty = {
            path = "/dev/pts/0"
          }
        }
        target = {
          type = "serial"
          port = 0
        }
      }
    ]

    disks = [
      {
        source = {
          volume = {
            pool = libvirt_pool.context[0].name,
            volume = libvirt_volume.vm_disk[each.key].name
          }
        }

        target = {
          dev = "vda",
          bus = "virtio"
        }

        driver = {
          type = "qcow2"
        }
      },

      {
        device = "cdrom"

        source = {
          volume = {
            pool = libvirt_pool.context[0].name,
            volume = libvirt_volume.vm_cfg[each.key].name
          }
        }

        target = {
          dev = "sda",
          bus = "sata"
        }

        driver = {
          type = "raw"
        }
      },
    ]

    interfaces = [
      {
        type   = "bridge"

        model  = {
          type = "virtio"
        }

        source = {
          bridge = {
            bridge = "br0"
          }
        }

        wait_for_ip = {
          timeout = 300
          source  = "agent"
        }
      }
    ]

    channels = [
      {
        source = {
          unix = {}
        }

        target = {
          virt_io = {
            name = "org.qemu.guest_agent.0"
          }
        }
      }
    ]

    hostdevs = each.value.gpu ? [
      for address in local.gpu_pci : {
        subsys_pci = {
          managed = true
          source  = { address = address }
        }
      }
    ] : null
  }
}
