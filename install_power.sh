#!/bin/bash
# NVIDIA laptops: fix GPU hangs (Xid 119/154) and bad suspend/resume. Safe to re-run; no-op without the NVIDIA driver.
#  * disables fine-grained runtime power management (a power-source change woke the GPU from D3 and hung it)
#  * enables nvidia-suspend/resume/hibernate, required when NVreg_PreserveVideoMemoryAllocations=1
# Linux only. Needs a reboot to take effect.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
set -euo pipefail

[ "$os" == "Linux" ] || { echo "Linux only" >&2; exit 1; }
if ! [ -e /proc/driver/nvidia/version ]; then
    echo "NVIDIA driver not loaded, nothing to do"
    exit 0
fi

# Same file name as the packaged /usr/lib/modprobe.d/nvidia-runtimepm.conf, so this one shadows it
echo 'options nvidia "NVreg_DynamicPowerManagement=0x00"' | sudo tee /etc/modprobe.d/nvidia-runtimepm.conf >/dev/null

for unit in nvidia-suspend nvidia-resume nvidia-hibernate; do
    sudo systemctl enable "$unit.service"
done

if command -v update-initramfs >/dev/null 2>&1; then
    sudo update-initramfs -u
fi

echo "Done. Reboot, then check: grep DynamicPowerManagement /proc/driver/nvidia/params  (expect 0)"
