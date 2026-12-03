#!/usr/bin/bash
# Backup script for manual GPU unlock installations
# Usage: sudo ./make_rollback_backup.sh

BACKUP_DIR="/root/gpu-unlock-manual-backup-$(date +%Y%m%d-%H%M%S)"

mkdir -p "$BACKUP_DIR"

echo "Backing up current module and firmware..."
sudo cp /lib/modules/$(uname -r)/extra/gpu_unlock.ko "$BACKUP_DIR/" 2>/dev/null
sudo cp -r /lib/firmware/gpu-unlock "$BACKUP_DIR/" 2>/dev/null
sudo cp -r /usr/share/licenses/gpu-unlock-firmware "$BACKUP_DIR/" 2>/dev/null

echo "Backup created at: $BACKUP_DIR"
# Small sanity check
ls -lh "$BACKUP_DIR"

