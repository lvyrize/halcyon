#!/usr/bin/env bash
# The current wallpaper as a still picture, for Hyprland: prints its path.
# driftwm draws Live wallpapers with a shader (the dithering happens on the GPU), so
# for those this makes the dithered picture once, the same way walls-apply.sh does.
cur="$HOME/.cache/driftwm-walls/current"
{ read -r final; read -r style; read -r live; } < "$cur" 2>/dev/null || exit 1
case $style in cream|teal|theme) ;; *) live= ;; esac   # original or ASCII: the file is already a picture
[ "$live" = live ] || { echo "$final"; exit 0; }

src=$(cat "$HOME/.cache/driftwm-walls/source" 2>/dev/null || echo "$final")
size=$(hyprctl -j monitors 2>/dev/null | python3 -c 'import json,sys
m = [m for m in json.load(sys.stdin) if m.get("focused")] or [None]
print("%dx%d" % (m[0]["width"], m[0]["height"]) if m[0] else "1920x1080")' 2>/dev/null || echo 1920x1080)
case $style in
  cream) dark='#000000'; light='#fdf5c9' ;;
  teal)  dark='#0a1a1a'; light='#5fd4c4' ;;
  theme) read -r dark light < <(python3 -c 'import json,os
t=json.load(open(os.path.expanduser("~/.config/driftwm/shell/theme.json")))
print(*sorted([t["fg"],t["bg"]],key=lambda h:sum(int(h[i:i+2],16) for i in (1,3,5))))' 2>/dev/null || echo "#0c0c0a #fdf5c9") ;;
esac
out="$HOME/.cache/driftwm-walls/still-$(basename "${src%.*}")-$style-$size.png"
# theme colours change: draw those again every time
if [ ! -f "$out" ] || [ "$style" = theme ]; then
  magick "${src}[0]" -resize "$size^" -gravity center -extent "$size" \
      -colorspace Gray -normalize -sigmoidal-contrast 6,50% -ordered-dither o8x8 \
      +level-colors "$dark","$light" "$out" || { echo "$final"; exit 0; }
fi
echo "$out"
