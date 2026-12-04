#!/usr/bin/env bash
set -Eeuo pipefail

# Install desktop-side clients and private Syncthing service.

readonly desktop_user="yakultbottle"
readonly lan_cidr="192.168.0.0/24"

if [[ ${EUID} -ne 0 ]]; then
  echo "ERROR: run this script with sudo." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y syncthing smbclient gvfs-backends

systemctl enable --now tailscaled.service
tailscale set --operator="${desktop_user}"

if /usr/sbin/ufw status 2>/dev/null | grep -q '^Status: active'; then
  for interface in enp8s0 wlp7s0; do
    ufw allow in on "${interface}" from "${lan_cidr}" to any port 22000 proto tcp comment 'Syncthing LAN TCP'
    ufw allow in on "${interface}" from "${lan_cidr}" to any port 22000 proto udp comment 'Syncthing LAN QUIC'
    ufw allow in on "${interface}" from "${lan_cidr}" to any port 21027 proto udp comment 'Syncthing LAN discovery'
  done
  ufw allow in on tailscale0 to any port 22000 proto tcp comment 'Syncthing Tailscale TCP'
  ufw allow in on tailscale0 to any port 22000 proto udp comment 'Syncthing Tailscale QUIC'
  ufw reload
fi

loginctl enable-linger "${desktop_user}"
uid="$(id -u "${desktop_user}")"
runtime_dir="/run/user/${uid}"
if [[ ! -S ${runtime_dir}/bus ]]; then
  echo "ERROR: ${desktop_user}'s user bus is not available; cannot enable Syncthing safely." >&2
  exit 1
fi
runuser -u "${desktop_user}" -- env \
  XDG_RUNTIME_DIR="${runtime_dir}" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=${runtime_dir}/bus" \
  systemctl --user enable --now syncthing.service

sleep 2
runuser -u "${desktop_user}" -- env \
  XDG_RUNTIME_DIR="${runtime_dir}" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=${runtime_dir}/bus" \
  systemctl --user --no-pager --full status syncthing.service | sed -n '1,18p'
echo "Ubuntu services installed. Tailscale login is intentionally not configured yet."
