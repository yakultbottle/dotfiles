# Pi personal storage and synchronization

This runbook tracks the safe deployment of the Raspberry Pi storage service.
The existing ext4 filesystem is retained in place; it must never be formatted,
bulk-moved, or recursively `chown`ed as part of this setup.

## Fixed storage identity

- Pi: Raspberry Pi 4 Model B, `pi@meijibottle.local`
- USB bridge: Realtek RTL9210, UAS, USB SuperSpeed 5 Gb/s
- SSD: Samsung SSD 980 1 TB, serial `S64ANS0T902661P`
- Filesystem: ext4, label `backup_ubuntu`
- UUID: `e3a1e9d2-c18e-46cd-8047-2c48a133f68a`
- Mount: `/srv/storage`

## Deployment phases

1. Offline filesystem check and UUID-based persistent mount.
2. Tailscale on the Pi and Ubuntu desktop, with MagicDNS and no Funnel or
   public port forwarding.
3. Authenticated Samba on LAN and `tailscale0`, with no guest access.
4. Syncthing only for explicitly selected folder pairs. Test with small files
   before bulk synchronization.
5. Desktop bookmarks, restart/absence checks, and operational verification.

The initial privileged storage action is:

```sh
sudo bash /home/pi/setup-storage-phase1.sh
```

It validates the exact UUID, label, and filesystem type; refuses to proceed if
the volume is mounted; runs `e2fsck -f -p`; adds an idempotent `/etc/fstab`
entry; and mounts the filesystem only when the check succeeds. It does not
format the SSD or change existing data permissions.

After the mounted contents have been inspected, install services with:

```sh
# On the Pi:
sudo bash /home/pi/setup-pi-services.sh

# On the Ubuntu desktop:
sudo bash /home/yakultbottle/dotfiles/system/pi-storage/setup-ubuntu-services.sh
```

The Pi installer uses Tailscale's signed Debian Trixie repository, installs
Samba and the Debian Syncthing package, creates only missing data directories,
adds narrow UFW rules, and enables Syncthing as the unprivileged `pi` user. The
desktop installer uses Ubuntu packages and enables Syncthing as the
unprivileged `yakultbottle` user. Both Syncthing administration interfaces stay
on localhost; use an SSH tunnel when remote administration is required.

## Intended data layout

The initial inspection found only `lost+found`, `backup.img`, and
`backup_ubuntu.img` at the filesystem root. The backup images remain untouched
and are not shared. The service setup creates only missing `Music`, `Documents`,
`Photos`, `Videos`, and `Files` directories. Folder synchronization policy belongs in
Syncthing rather than artificial top-level `sync`, `archive`, or `incoming`
directories.

Samba exposes those five directories as separate authenticated shares. It does
not expose `/srv/storage` itself. Guest access and NetBIOS are disabled; Samba
accepts only direct SMB2+ connections from localhost, `192.168.0.0/24`, and the
Tailscale address ranges, with matching UFW rules. Set the Samba password only
interactively with `sudo smbpasswd -a pi`.

## Synchronization policy

- `Music`: the Ubuntu desktop is authoritative and Send Only. The Pi is
  Receive Only because the library is edited on the desktop. Desktop additions,
  replacements, and deletions propagate to the Pi; Pi-side manual changes do
  not propagate back.
- Working documents: Send & Receive when explicitly selected.
- Central-only folders: Samba/on-demand only, not Syncthing folders.
- Pi-side Syncthing versioning is useful for received changes, but it does not
  protect against SSD failure.

Only Music is currently paired:

- Desktop: `/home/yakultbottle/Music`, Send Only
- Pi: `/srv/storage/Music`, Receive Only
- Pi versioning: staggered, maximum age one year
- Transport: fixed Tailscale addresses only; global discovery, relays, and NAT
  traversal are disabled
- Initial seed verified: 679 files, 6,026,443,250 indexed bytes, zero pending
  items and zero errors

Both services run as unprivileged systemd user services with linger enabled.
Their administration interfaces listen only on `127.0.0.1:8384`. No other
Syncthing folder is configured.

## Daily use

Edit the library in `/home/yakultbottle/Music`. Syncthing's watcher notices
changes and sends them to the Pi automatically. Do not manage the canonical
library through the Pi copy; Receive Only intentionally treats Pi-local edits
as overrides that need to be reverted.

Browse the Pi copy on demand in Thunar with:

```text
smb://meijibottle/Music
```

Use username `pi` and the Samba password set interactively during deployment.
The same bookmark works at home and remotely while Tailscale is connected;
MagicDNS resolves `meijibottle` to its private tailnet address. In Thunar,
opening the URI and choosing **Bookmarks → Add Bookmark** makes it persistent.

Syncthing's `.stfolder` marker prevents it from silently treating an absent SSD
as an empty folder. The `nofail` fstab option lets the Pi boot when the SSD is
absent; the Music folder then reports an error instead of syncing into the Pi's
root filesystem.

## Later mobile phase (not implemented)

Install Tailscale and Möbius Sync on the iPhone. Use iOS Files with the Pi's
MagicDNS SMB address for on-demand access. Pilot one album by granting Möbius
access to CloudBeats' `_import` external folder. Keep the desktop authoritative
and the iPhone Receive Only; the Pi's Receive Only copy can serve blocks that
originated from the desktop. iOS background synchronization is
opportunistic; a Home Screen Shortcut opening Möbius is the reliable manual
reconcile action. If CloudBeats external-folder behavior is unreliable, test a
private WebDAV or CloudBeats personal-server/offline-folder workflow before a
full migration. Retire `/home/yakultbottle/Utils/sync_music` only after that
pilot succeeds.

## Actual backup phase (later)

Choose a physically independent second disk, another machine, or cloud object
storage. Configure encrypted Restic snapshots and retention with systemd, then
perform and verify a restore. Same-SSD Syncthing versions are not a backup.
