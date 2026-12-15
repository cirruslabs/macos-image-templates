packer {
  required_plugins {
    tart = {
      version = ">= 1.21.0"
      source  = "github.com/cirruslabs/tart"
    }
  }
}

variable "vm_name" {
  type = string
}

source "tart-cli" "tart" {
  vm_name            = var.vm_name
  cpu_count          = 4
  memory_gb          = 8
  recovery_partition = "keep"
  ssh_password       = "admin"
  ssh_username       = "admin"
  ssh_timeout        = "120s"
  boot_wait          = "45s"

  // macOS 27.3 requires authentication in the logged-in administrator's GUI
  // (Apple release note 173706149). Use the test VM's console, not SSH.
  boot_command = [
    # Open Terminal by path, as in the Golden Gate vanilla setup.
    "<leftAltOn><leftShiftOn>g<leftShiftOff><leftAltOff><wait5s>/System/Applications/Utilities/Terminal.app<enter><wait5s><leftAltOn>o<leftAltOff>",
    "<wait5s>/usr/bin/automationmodetool enable-automationmode-without-authentication<enter>",
    "<wait '[Pp]assword'>admin<enter>",
    "<wait 'succeeded[.]'>",
  ]
}

build {
  sources = ["source.tart-cli.tart"]

  // Packer shuts down the VM after this check. The base template boots the same
  // disk again and checks the setting before provisioning anything else.
  provisioner "shell" {
    inline = [
      "set -euo pipefail",
      "/usr/bin/automationmodetool | grep -F 'DOES NOT REQUIRE'",
    ]
  }
}
