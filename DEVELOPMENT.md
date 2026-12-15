## Building Vanilla Image

To build `macos-sonoma-vanilla`:

```bash
packer build templates/vanilla-sonoma.pkr.hcl
```

Optionally, SIP can be disabled for each image by running the following commands:

```bash
packer build -var vm_name=sonoma-vanilla templates/disable-sip.pkr.hcl
```

## Building Base Image

On Golden Gate 27.3 and later, prepare the cloned VM first. This authenticates
Automation Mode in the VM's graphical session and shuts it down. The base
build verifies the setting when it boots the same VM again.

```bash
packer build -var vm_name=golden-gate-base templates/prepare-golden-gate-base.pkr.hcl
packer build -var vm_name=golden-gate-base templates/base.pkr.hcl
```

On earlier macOS versions:

```bash
packer build -var vm_name=sonoma-vanilla templates/base.pkr.hcl
```

## Building Xcode Image

```bash
packer build -var macos_version=sonoma -var xcode_version="[15.4]" templates/xcode.pkr.hcl
```
