#!/bin/sh
# Settings (the dock's gear, Super+H): open it, or close it if it's open.
# settings.sh <tab> opens it on that tab (general, theme, ntf, idle…), or switches to it.
d=$(cd "$(dirname "$0")/.." && pwd)
if [ -n "$1" ]; then
  qs -p "$d/settings.qml" ipc call settings go "$1" 2>/dev/null && exit 0
else
  qs -p "$d/settings.qml" ipc call settings close 2>/dev/null && exit 0
fi
SETTINGS_TAB="$1" exec qs -n -p "$d/settings.qml"
