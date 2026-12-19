#!/usr/bin/env bash
# Locks the screen with the shell's own lock screen (lock.qml), or swaylock if that doesn't start.
# lock.sh --suspend locks first, then suspends.
shell=$(cd "$(dirname "$0")/.." && pwd)   # the shell this script belongs to
if ! pgrep -f "qs -p $shell/lock.qml" >/dev/null; then
  setsid -f qs -p "$shell/lock.qml" >/dev/null 2>&1
  sleep 1.2
  pgrep -f "qs -p $shell/lock.qml" >/dev/null || swaylock -f -c 0c0c0a
fi
[ "$1" = --suspend ] && systemctl suspend
exit 0
