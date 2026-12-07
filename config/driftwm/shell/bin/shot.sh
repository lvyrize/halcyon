#!/usr/bin/env bash
# Screenshot: shot.sh [area|screen]
# Copies it, saves it in ~/Pictures/Screenshots and shows a preview in the dock (Edit, Folder, Delete).
mode=${1:-area}
pics=$(xdg-user-dir PICTURES 2>/dev/null); [ -d "$pics" ] || pics=$HOME/Pictures
dir=$pics/Screenshots
mkdir -p "$dir" "$HOME/.cache/driftwm-shell"
f=$dir/Screenshot_$(date +%Y-%m-%d-%H%M%S).png

case $mode in
  area) g=$(slurp -d) || exit 0; grim -g "$g" "$f" || exit 1 ;;
  *) grim "$f" || exit 1 ;;
esac

wl-copy --type image/png < "$f"
magick "$f" -thumbnail 224x126^ -gravity center -extent 224x126 "$HOME/.cache/driftwm-shell/shot.png"
qs -p "$HOME/.config/driftwm/shell" ipc call island shot "$f"
