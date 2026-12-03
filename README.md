# Gentoo Ebuild: Zagitta GPU Unlock (Kernel Module)

This repository contains the Gentoo ebuild for the **Zagitta GPU Unlock** kernel module. It allows users to integrate out-of-tree GPU unlock functionality into the Gentoo kernel infrastructure using standard Portage mechanisms.

This package is designed to be added to a local or private Gentoo overlay so that your module is rebuilt automatically when your kernel is updated via `@module-rebuild`.

## ⚠️ Important Warnings

*   **License Compliance:** This package extracts NVIDIA firmware. You must comply with the [NVIDIA EULA](https://www.nvidia.com/en-us/drivers/firmware/) and the [Zagitta License](./LICENSE) before using these binaries.
*   **System Stability:** This is an out-of-tree kernel module. While tested on specific configurations, it may destabilize your system if misconfigured.
*   **Kernel Specificity:** This ebuild builds the module for the kernel currently defined in `/usr/src/linux`. It does **not** build modules for all installed kernels automatically.
*   **Manual Install Cleanup:** If you previously installed this module manually, you **must** back up your `/lib/modules/*/extra/gpu_unlock.ko` and `/lib/firmware/gpu-unlock/` files before running `emerge`. Portage collision protection will prevent the overwrite without backup.

---

## Features

*   **Portage Integration:** Owned by Portage under `/lib/modules/.../extra/`.
*   **Automatic Rebuild:** Participates in Gentoo's `@module-rebuild` set.
*   **Firmware Handling:** Automatically extracts and installs NVIDIA firmware (pinned version) to the correct Fw folder.
*   **Config Preservation:** The ebuild **does not** modify `/etc/modprobe.d/` or GRUB configuration. It assumes these are managed by the user to maintain specific GPU targets.
*   **Build Verification:** Includes checksums and verification steps to ensure firmware integrity during the build.

## Prerequisites

*   **Gentoo Linux:** Portage installed and configured.
*   **Kernel Source:** A working kernel tree selected via `eselect kernel`.
*   **Build Tools:** `gcc`, `make`, `kernel-build-utils` (usually provided by `sys-kernel/gentoo-sources`).
*   **Python:** Required for firmware extraction scripts (upstream provided).
*   **Compression:** `zstd` (required for NVIDIA firmware extraction).

---

## Installation

### 1. Create a Local Overlay

If you do not already have a local overlay, follow these steps to create one.

```bash
# Create directory structure
mkdir -p /var/db/repos/local-overlay
cd /var/db/repos/local-overlay

# Initialize overlay metadata
mkdir -p metadata
touch metadata/layout.conf
echo "repo_name = local" > profiles/repo_name

# Create the package directory
mkdir -p sys-kernel/gpu-unlock
```

### 2. Add the Ebuild

Clone this repository into your overlay (or copy the `gpu-unlock-*.ebuild` file directly):

```bash
# Assuming you cloned this repo
cp gpu-unlock-2.0.0.ebuild sys-kernel/gpu-unlock/
cd sys-kernel/gpu-unlock
ebuild gpu-unlock-2.0.0.ebuild manifest
```

### 3. Configure Repositories

Add your overlay to Portage's repository list:

```bash
# Edit your local repos.conf
echo -e "\n[local]\nlocation = /var/db/repos/local-overlay\nmaster-portage = yes" >> /etc/portage/repos.conf/local.conf
```

### 4. Prepare Existing Files (Manual Install Cleanup)

If you have previously installed this module manually, move them to a backup directory to avoid `collision-protect` errors.

```bash
# Backup existing manual files
mv /lib/modules/$(uname -r)/extra/gpu_unlock.ko /root/gpu_unlock.ko.backup
mv /lib/firmware/gpu-unlock/ /root/firmware_backup_gpu_unlock/
```

### 5. Install

```bash
# Accept keywords and license if prompted
emerge -av =sys-kernel/gpu-unlock-2.0.0

# Ensure the module is owned by Portage
emerge -p @module-rebuild
```

---

## Configuration (User Managed)

This ebuild does **not** manage your system boot parameters. You must configure the following manually to ensure the unlock works.

### 1. Modprobe Configuration
Create or edit `/etc/modprobe.d/gpu-unlock.conf`:

```bash
softdep nvidia pre: gpu_unlock
```

### 2. GRUB Parameters
Ensure your GRUB configuration (e.g., `/etc/default/grub`) includes the target GPU identifier.

```bash
# Example: Replace the UUID with your specific GPU ID from lspci
gpu_unlock.targets=0000:2b:00.0
```

After updating GRUB, update the configuration:

```bash
grub-mkconfig -o /boot/grub/grub.cfg
```

---

## Maintenance

### Rebuilding After Kernel Update

Since this package is registered with `@module-rebuild`, you do not need to manually rebuild the module after updating your kernel.

```bash
# This will detect the new kernel, rebuild the module, and install it to the new directory
emerge -av @module-rebuild
```

### Firmware Version

This ebuild is pinned to **NVIDIA Firmware 610.43.03**. Future versions of this package may update this version if supported by new Zagitta releases.

---

## Verification

Before rebooting, verify that the module is correctly owned and installed using the following commands:

1.  **Check Ownership:**
    Ensure Portage owns the module and firmware.
    ```bash
    emerge -p @module-rebuild
    ```
    The output should list `sys-kernel/gpu-unlock-2.0.0`.

2.  **Check Module Metadata:**
    ```bash
    modinfo -F filename gpu_unlock
    modinfo -F vermagic gpu_unlock
    ```

3.  **Check Firmware:**
    ```bash
    ls -lh /lib/firmware/gpu-unlock/610.43.03/
    ```

4.  **Check Dependencies:**
    ```bash
    modprobe --show-depends nvidia
    ```
    The output should show `gpu_unlock` loading before `nvidia`.

---

## Troubleshooting

### Build Failures
If the build fails, check the logs in the `logs/` folder of this repository for reference. Common issues include:
*   Missing kernel headers (`kernel-build-utils`).
*   Python version incompatibility during firmware extraction.
*   Incorrect `KDIR` path (usually handled automatically by `linux-mod-r1`).

### Module Not Loading
If `modprobe gpu_unlock` fails:
1.  Run `dmesg | grep -i nvidia` to check for errors.
2.  Verify `gpu_unlock.ko` is in `/lib/modules/$(uname -r)/extra/`.
3.  Run `modinfo -F filename gpu_unlock` to verify the module is loaded.

### Module Rebuild Errors
If `@module-rebuild` fails:
1.  Ensure `/usr/src/linux` points to the active kernel source tree.
2.  Run `eselect kernel list` to confirm the correct kernel is selected.

---

## Files

*   `gpu-unlock-2.0.0.ebuild`: The Gentoo ebuild (EAPI 8).
*   `LICENSE`: Zagitta License Agreement.
*   `scripts/`: *(Optional)* Debugging scripts for developers. **Note:** These scripts may contain path references specific to the developer's environment and, therefore, require modification before use.

---
## License

### Kernel Module and Ebuild
This project is licensed under **GPL-2.0-only**, as per the upstream Zagitta repository.

See [licenses/GPL-2.0.txt](./licenses/GPL-2.0.txt) for the full license text.

### Firmware
The firmware included in this package is extracted from the NVIDIA driver installer and is subject to NVIDIA's Terms of Service.

### Attribution
This ebuild is based on the [Zagitta GPU Unlock](https://github.com/Zagitta/gpu-unlock) project. Please refer to [firmware/NOTICE.md](./firmware/NOTICE.md) for full attribution.

### Gentoo Users
This ebuild is intended for Gentoo Linux users only. Ensure you have the appropriate kernel sources installed before building.
