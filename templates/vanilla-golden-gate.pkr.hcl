packer {
  required_plugins {
    tart = {
      version = ">= 1.16.0"
      source  = "github.com/cirruslabs/tart"
    }
    ansible = {
      version = "~> 1"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

source "tart-cli" "tart" {
  from_ipsw    = "https://updates.cdn-apple.com/2026FallFCS/c9671975-52db-4fb5-9af2-00217169ba8d/UniversalMac_27.2_26B123_Restore.ipsw"
  vm_name      = "golden-gate-vanilla"
  cpu_count    = 4
  memory_gb    = 8
  disk_size_gb = 50
  disk_format  = "asif"
  ssh_password = "admin"
  ssh_username = "admin"
  ssh_timeout  = "180s"
  // Requires Tart 2.33.0+ and macOS 27+ on both the host and guest VM
  run_extra_args = [
    "--provisioning-opts=${join(",", [
      "fullName=Managed via Tart",
      "username=admin",
      "password=admin",
      "logsInAutomatically=true",
      "enablesRemoteLogin=true",
    ])}",
  ]
  boot_command = [
    # Wait for first-boot provisioning to finish automatic login
    "<wait120s>",
    # Enable Keyboard navigation
    # This is so that we can navigate the System Settings app using the keyboard
    # Open Terminal by path so first boot does not depend on Spotlight.
    "<wait10s><leftAltOn><leftShiftOn>g<leftShiftOff><leftAltOff><wait5s>/System/Applications/Utilities/Terminal.app<enter><wait5s><leftAltOn>o<leftAltOff>",
    "<wait10s><wait10s>defaults write NSGlobalDomain AppleKeyboardUIMode -int 3<enter>",
    # Disable Gatekeeper (1/2)
    "<wait10s>sudo spctl --global-disable<enter>",
    "<wait10s>admin<enter>",
    # Disable Gatekeeper (2/2)
    # Return to Terminal when System Settings quits, ready for the Sharing command.
    "<wait10s>open -W '/System/Applications/System Settings.app' && open /System/Applications/Utilities/Terminal.app<enter>",
    # Wait for System Settings to fully open before navigating with the keyboard
    "<wait120s>",
    "<wait10s><leftCtrlOn><f2><leftCtrlOff><right><right><right><down>Privacy & Security<enter>",
    "<wait10s><leftShiftOn><tab><tab><tab><tab><tab><tab><leftShiftOff>",
    "<wait10s><down><wait1s><down><wait1s><enter>",
    "<wait10s>admin<enter>",
    "<wait10s><leftShiftOn><tab><leftShiftOff><wait1s><spacebar>",
    # Quit System Settings
    "<wait10s><leftAltOn>q<leftAltOff>",
    # Sharing is no longer listed in the View menu on Golden Gate
    "<wait10s>open 'x-apple.systempreferences:com.apple.Sharing-Settings.extension'<enter>",
    # Enable Screen Sharing through the UI to grant the required TCC permissions
    "<wait10s><tab><tab><tab><tab><tab><tab><spacebar>",
    # Type in the password to allow enabling Screen Sharing
    "<wait10s>admin<enter>",
    # Quit System Settings
    "<wait10s><leftAltOn>q<leftAltOff>",
  ]

  // A (hopefully) temporary workaround for Virtualization.Framework's
  // installation process not fully finishing in a timely manner
  create_grace_time = "30s"

  // Keep the recovery partition, otherwise it's not possible to "softwareupdate"
  recovery_partition = "keep"
}

build {
  sources = ["source.tart-cli.tart"]

  provisioner "shell" {
    inline = [
      // Enable passwordless sudo
      "echo admin | sudo -S sh -c \"mkdir -p /etc/sudoers.d/; echo 'admin ALL=(ALL) NOPASSWD: ALL' | EDITOR=tee visudo /etc/sudoers.d/admin-nopasswd\"",
      // Use the same language, region, keyboard and timezone as the previous Setup Assistant flow
      // (English, United States, UTC). Guest provisioning skips Setup Assistant and has no option for these,
      // so without this the system lists many languages with no region, uses the ABC keyboard and GMT.
      // Users created later copy the system's language and region at their first login.
      "sudo defaults write /Library/Preferences/.GlobalPreferences AppleLanguages -array en-US",
      "sudo defaults write /Library/Preferences/.GlobalPreferences AppleLocale -string en_US",
      "sudo defaults write /Library/Preferences/.GlobalPreferences Country -string US",
      "defaults write NSGlobalDomain AppleLanguages -array en-US",
      "defaults write NSGlobalDomain AppleLocale -string en_US",
      "us_keyboard='<dict><key>InputSourceKind</key><string>Keyboard Layout</string><key>KeyboardLayout ID</key><integer>0</integer><key>KeyboardLayout Name</key><string>U.S.</string></dict>'",
      "for domain in /Library/Preferences/com.apple.HIToolbox \"$HOME/Library/Preferences/com.apple.HIToolbox\"; do [ \"$domain\" = /Library/Preferences/com.apple.HIToolbox ] && run=sudo || run=; $run defaults write \"$domain\" AppleEnabledInputSources -array \"$us_keyboard\"; $run defaults write \"$domain\" AppleSelectedInputSources -array \"$us_keyboard\"; $run defaults write \"$domain\" AppleCurrentKeyboardLayoutInputSourceID -string com.apple.keylayout.US; done",
      // Point /etc/localtime at UTC, which is what choosing UTC in Setup Assistant did
      "sudo ln -sf /var/db/timezone/zoneinfo/UTC /etc/localtime",
      // Disable screensaver at login screen
      "sudo defaults write /Library/Preferences/com.apple.screensaver loginWindowIdleTime 0",
      // Disable screensaver for admin user
      "defaults -currentHost write com.apple.screensaver idleTime 0",
      // Prevent the VM from sleeping
      "sudo systemsetup -setsleep Off 2>/dev/null",
      // Launch Safari to populate the defaults
      "/Applications/Safari.app/Contents/MacOS/Safari &",
      "SAFARI_PID=$!",
      "disown",
      "sleep 30",
      "kill -9 $SAFARI_PID",
      // Enable Safari's remote automation
      "sudo safaridriver --enable",
      // Disable screen lock
      //
      // Note that this only works if the user is logged-in,
      // i.e. not on login screen.
      "sysadminctl -screenLock off -password admin",
    ]
  }

  provisioner "shell" {
    inline = [
      # Ensure that Gatekeeper is disabled
      "spctl --status | grep -q 'assessments disabled'",
      # Ensure that Screen Sharing was enabled
      "sudo launchctl print system/com.apple.screensharing > /dev/null",
      # Ensure that FileVault remains disabled by default
      "sudo fdesetup status | grep -q 'FileVault is Off'",
    ]
  }
}
