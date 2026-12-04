#!/usr/bin/env bash
set -Eeuo pipefail

# Raspberry Pi storage safety check and persistent mount.
# Run on meijibottle as root. This script never formats the disk and never
# changes ownership or permissions of files already on it.

readonly expected_uuid="e3a1e9d2-c18e-46cd-8047-2c48a133f68a"
readonly expected_label="backup_ubuntu"
readonly mountpoint="/srv/storage"
readonly fstab_line="UUID=${expected_uuid} ${mountpoint} ext4 defaults,nofail,noatime,x-systemd.device-timeout=10s,x-systemd.mount-timeout=30s 0 2"

if [[ ${EUID} -ne 0 ]]; then
  echo "ERROR: run this script with sudo." >&2
  exit 1
fi

device="$(blkid -U "${expected_uuid}" 2>/dev/null || true)"
if [[ -z ${device} || ! -b ${device} ]]; then
  echo "ERROR: expected filesystem UUID ${expected_uuid} is not present." >&2
  exit 1
fi

actual_type="$(blkid -s TYPE -o value "${device}")"
actual_label="$(blkid -s LABEL -o value "${device}")"
if [[ ${actual_type} != ext4 || ${actual_label} != "${expected_label}" ]]; then
  echo "ERROR: identity mismatch for ${device}: type=${actual_type}, label=${actual_label}" >&2
  exit 1
fi

if findmnt -rn -S "UUID=${expected_uuid}" >/dev/null || findmnt -rn -S "${device}" >/dev/null; then
  echo "ERROR: ${device} is mounted; refusing to run an offline filesystem check." >&2
  findmnt -S "${device}" || true
  exit 1
fi

echo "Verified ${device}: ext4 label=${actual_label} UUID=${expected_uuid}"
echo "Running conservative offline e2fsck (-f -p). No formatting will occur."
set +e
e2fsck -f -p "${device}"
fsck_status=$?
set -e

case ${fsck_status} in
  0)
    echo "e2fsck: filesystem was clean."
    ;;
  1)
    echo "e2fsck: safe repairs were completed."
    ;;
  2)
    echo "STOP: e2fsck corrected errors and requests a reboot; disk remains unmounted." >&2
    exit 2
    ;;
  *)
    echo "STOP: e2fsck returned ${fsck_status}; manual review is required and the disk remains unmounted." >&2
    exit "${fsck_status}"
    ;;
esac

if grep -Eq "^[[:space:]]*[^#].*[[:space:]]${mountpoint//\//\\/}[[:space:]]" /etc/fstab; then
  if ! grep -Fqx "${fstab_line}" /etc/fstab; then
    echo "ERROR: /etc/fstab already has a different active entry for ${mountpoint}; refusing to replace it." >&2
    grep -En "^[[:space:]]*[^#].*[[:space:]]${mountpoint//\//\\/}[[:space:]]" /etc/fstab >&2 || true
    exit 1
  fi
else
  backup="/etc/fstab.pre-pi-storage.$(date +%Y%m%dT%H%M%S)"
  cp --preserve=all /etc/fstab "${backup}"
  printf '\n# Pi personal storage (managed by setup-storage-phase1.sh)\n%s\n' "${fstab_line}" >>/etc/fstab
  echo "Added the UUID mount entry; previous fstab saved as ${backup}."
fi

install -d -o root -g root -m 0755 "${mountpoint}"
systemctl daemon-reload
mount "${mountpoint}"

mounted_source="$(findmnt -rn -o UUID --target "${mountpoint}")"
if [[ ${mounted_source} != "${expected_uuid}" ]]; then
  echo "ERROR: mount verification returned UUID ${mounted_source:-none}." >&2
  exit 1
fi

echo "Mounted successfully:"
findmnt -o SOURCE,TARGET,FSTYPE,OPTIONS --target "${mountpoint}"
df -hT "${mountpoint}"

echo "Recent storage-related kernel messages:"
journalctl -k --since '-5 minutes' --no-pager \
  | grep -Ei 'sda|uas|usb [0-9]-|ext4|I/O error|reset SuperSpeed|device offline' \
  | tail -n 80 || true

echo "Phase 1 root work completed. Do not create or change data until the directory inventory is reviewed."
