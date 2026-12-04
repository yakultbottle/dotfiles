#!/usr/bin/env bash
set -Eeuo pipefail

# Install and configure private Pi storage services without touching existing
# SSD data. Run on meijibottle as root after setup-storage-phase1.sh.

readonly storage_uuid="e3a1e9d2-c18e-46cd-8047-2c48a133f68a"
readonly storage_root="/srv/storage"
readonly storage_group="storage"
readonly service_user="pi"
readonly lan_cidr="192.168.0.0/24"

if [[ ${EUID} -ne 0 ]]; then
  echo "ERROR: run this script with sudo." >&2
  exit 1
fi

mounted_uuid="$(findmnt -rn -o UUID --target "${storage_root}" 2>/dev/null || true)"
if [[ ${mounted_uuid} != "${storage_uuid}" ]]; then
  echo "ERROR: ${storage_root} is not the expected mounted filesystem." >&2
  exit 1
fi

if journalctl -k -b --no-pager \
  | grep -Eiq 'EXT4-fs (error|warning).*sda1|Buffer I/O error.*sda|I/O error.*sda|reset SuperSpeed USB device|device offline'; then
  echo "ERROR: storage-path errors exist in the current boot; refusing SSD writes." >&2
  journalctl -k -b --no-pager \
    | grep -Ei 'EXT4-fs (error|warning).*sda1|Buffer I/O error.*sda|I/O error.*sda|reset SuperSpeed USB device|device offline' \
    | tail -n 80 >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl samba syncthing

# Use Tailscale's signed Debian Trixie repository, without curl|sh.
install -d -m 0755 /usr/share/keyrings /etc/apt/sources.list.d
tmp_key="$(mktemp)"
tmp_list="$(mktemp)"
trap 'rm -f "${tmp_key:-}" "${tmp_list:-}" "${tmp_smb:-}"' EXIT
curl -fsSL https://pkgs.tailscale.com/stable/debian/trixie.noarmor.gpg -o "${tmp_key}"
curl -fsSL https://pkgs.tailscale.com/stable/debian/trixie.tailscale-keyring.list -o "${tmp_list}"
install -o root -g root -m 0644 "${tmp_key}" /usr/share/keyrings/tailscale-archive-keyring.gpg
install -o root -g root -m 0644 "${tmp_list}" /etc/apt/sources.list.d/tailscale.list
apt-get update
apt-get install -y tailscale
systemctl enable --now tailscaled.service
tailscale set --operator="${service_user}"

if ! getent group "${storage_group}" >/dev/null; then
  groupadd --system "${storage_group}"
fi
usermod -aG "${storage_group}" "${service_user}"

# Create only missing directories. Existing directories are inspected but are
# never recursively changed or silently re-permissioned.
for name in Music Documents Photos Videos Files; do
  path="${storage_root}/${name}"
  if [[ -e ${path} ]]; then
    if [[ ! -d ${path} ]]; then
      echo "ERROR: ${path} exists and is not a directory." >&2
      exit 1
    fi
    echo "Preserving existing directory unchanged: ${path}"
  else
    install -d -o "${service_user}" -g "${storage_group}" -m 2770 "${path}"
    echo "Created ${path} (pi:storage, mode 2770)."
  fi
done

tmp_smb="$(mktemp)"
cat >"${tmp_smb}" <<'SMB_CONFIG'
[global]
   server role = standalone server
   workgroup = WORKGROUP
   security = user
   map to guest = Never
   usershare allow guests = no
   server min protocol = SMB2_10
   smb ports = 445
   disable netbios = yes
   load printers = no
   disable spoolss = yes
   hosts allow = 127.0.0.1 192.168.0.0/24 100.64.0.0/10 fd7a:115c:a1e0::/48
   hosts deny = 0.0.0.0/0 ::/0
   log file = /var/log/samba/log.%m
   max log size = 1000
   logging = file

[Music]
   path = /srv/storage/Music
   browseable = yes
   read only = no
   guest ok = no
   valid users = @storage
   force group = storage
   create mask = 0660
   directory mask = 2770
   inherit permissions = yes

[Documents]
   path = /srv/storage/Documents
   browseable = yes
   read only = no
   guest ok = no
   valid users = @storage
   force group = storage
   create mask = 0660
   directory mask = 2770
   inherit permissions = yes

[Photos]
   path = /srv/storage/Photos
   browseable = yes
   read only = no
   guest ok = no
   valid users = @storage
   force group = storage
   create mask = 0660
   directory mask = 2770
   inherit permissions = yes

[Videos]
   path = /srv/storage/Videos
   browseable = yes
   read only = no
   guest ok = no
   valid users = @storage
   force group = storage
   create mask = 0660
   directory mask = 2770
   inherit permissions = yes

[Files]
   path = /srv/storage/Files
   browseable = yes
   read only = no
   guest ok = no
   valid users = @storage
   force group = storage
   create mask = 0660
   directory mask = 2770
   inherit permissions = yes
SMB_CONFIG

testparm -s "${tmp_smb}" >/dev/null
if [[ ! -f /etc/samba/smb.conf ]] || ! cmp -s "${tmp_smb}" /etc/samba/smb.conf; then
  if [[ -f /etc/samba/smb.conf ]]; then
    cp --preserve=all /etc/samba/smb.conf "/etc/samba/smb.conf.pre-pi-storage.$(date +%Y%m%dT%H%M%S)"
  fi
  install -o root -g root -m 0644 "${tmp_smb}" /etc/samba/smb.conf
fi
testparm -s /etc/samba/smb.conf >/dev/null
systemctl disable --now nmbd.service 2>/dev/null || true
systemctl enable --now smbd.service

# UFW is already active. Add only narrowly scoped rules and preserve its
# existing default policy and unrelated rules.
ufw allow in on eth0 from "${lan_cidr}" to any port 445 proto tcp comment 'Samba LAN eth0'
ufw allow in on wlan0 from "${lan_cidr}" to any port 445 proto tcp comment 'Samba LAN wlan0'
ufw allow in on tailscale0 to any port 445 proto tcp comment 'Samba Tailscale'
ufw allow in on tailscale0 to any port 22 proto tcp comment 'SSH Tailscale'
for interface in eth0 wlan0; do
  ufw allow in on "${interface}" from "${lan_cidr}" to any port 22000 proto tcp comment 'Syncthing LAN TCP'
  ufw allow in on "${interface}" from "${lan_cidr}" to any port 22000 proto udp comment 'Syncthing LAN QUIC'
  ufw allow in on "${interface}" from "${lan_cidr}" to any port 21027 proto udp comment 'Syncthing LAN discovery'
done
ufw allow in on tailscale0 to any port 22000 proto tcp comment 'Syncthing Tailscale TCP'
ufw allow in on tailscale0 to any port 22000 proto udp comment 'Syncthing Tailscale QUIC'
ufw reload

# Keep Syncthing unprivileged. Its packaged user service binds the admin GUI to
# localhost by default; linger makes the service survive logout and reboot.
loginctl enable-linger "${service_user}"
uid="$(id -u "${service_user}")"
runtime_dir="/run/user/${uid}"
if [[ ! -S ${runtime_dir}/bus ]]; then
  echo "ERROR: ${service_user}'s user bus is not available; cannot enable Syncthing safely." >&2
  exit 1
fi
runuser -u "${service_user}" -- env \
  XDG_RUNTIME_DIR="${runtime_dir}" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=${runtime_dir}/bus" \
  systemctl --user enable --now syncthing.service

sleep 2
echo "Samba configuration:"
testparm -s /etc/samba/smb.conf
echo "Service state:"
systemctl --no-pager --full is-active tailscaled.service smbd.service
runuser -u "${service_user}" -- env \
  XDG_RUNTIME_DIR="${runtime_dir}" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=${runtime_dir}/bus" \
  systemctl --user --no-pager --full status syncthing.service | sed -n '1,18p'
echo "Storage directories:"
find "${storage_root}" -mindepth 1 -maxdepth 1 -printf '%y\t%m\t%u:%g\t%f\n' | sort

if journalctl -k --since '-10 minutes' --no-pager \
  | grep -Eiq 'EXT4-fs (error|warning).*sda1|Buffer I/O error.*sda|I/O error.*sda|reset SuperSpeed USB device|device offline'; then
  echo "ERROR: a storage-path error appeared during setup; stop here and inspect hardware." >&2
  exit 1
fi

echo "Pi services installed. Tailscale login and Samba password are intentionally not configured yet."
