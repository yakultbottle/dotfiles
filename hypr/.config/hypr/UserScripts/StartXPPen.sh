#!/usr/bin/env bash

# XP-Pen's Qt single-instance helper leaves its socket behind when the tray
# process disappears.  A stale socket makes every later launch exit cleanly
# without starting the driver, so remove only XP-Pen-owned artifacts before a
# fresh launch.

set -u

if [[ ! -x /usr/lib/pentablet/PenTablet.sh ]]; then
  exit 0
fi

if pgrep -u "$(id -u)" -x PenTablet >/dev/null 2>&1; then
  exit 0
fi

current_uid=$(id -u)
for artifact in /tmp/qtsingleapp-XPPenT-* /tmp/qtsingleapp-Pentab-*; do
  if [[ ! -e "$artifact" && ! -S "$artifact" ]]; then
    continue
  fi

  if [[ $(stat -c '%u' -- "$artifact" 2>/dev/null) == "$current_uid" ]]; then
    rm -f -- "$artifact"
  fi
done

export QT_QPA_PLATFORM=xcb
exec /usr/lib/pentablet/PenTablet.sh
