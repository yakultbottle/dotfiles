#!/usr/bin/env bash

# BlueZ 5.85 can publish org.bluez.obex before obexd has finished its
# blocking Evolution Data Server initialization. Blueman reacts to the name
# immediately and its synchronous ObjectManager call then crashes after the
# 25-second D-Bus timeout. Probe the method itself, not merely the bus name,
# so the applet starts only when obexd can answer requests.

set -u

if ! command -v blueman-applet >/dev/null 2>&1; then
  exit 0
fi

# Keep this safe if another desktop autostart mechanism already launched it.
if pgrep -u "$(id -u)" -x blueman-applet >/dev/null 2>&1; then
  exit 0
fi

if ! command -v gdbus >/dev/null 2>&1 || ! command -v timeout >/dev/null 2>&1; then
  echo "StartBlueman: gdbus and timeout are required for the OBEX readiness check" >&2
  exit 1
fi

deadline=$((SECONDS + 180))

while ((SECONDS < deadline)); do
  if timeout 3 gdbus call \
    --session \
    --dest org.bluez.obex \
    --object-path / \
    --method org.freedesktop.DBus.ObjectManager.GetManagedObjects \
    >/dev/null 2>&1; then
    exec blueman-applet
  fi

  sleep 1
done

echo "StartBlueman: org.bluez.obex did not become responsive within 180 seconds" >&2
exit 1
