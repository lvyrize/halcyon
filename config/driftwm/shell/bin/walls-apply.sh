#!/usr/bin/env bash
# walls-apply.sh <file> <original|cream|teal|theme|ascii> [live]   set a wallpaper
#   theme and ascii are drawn in the theme's colours (theme.py redraws them when it changes)
#   live: the picture drifts a little as you move around the canvas (see live-drift.glsl)
# walls-apply.sh restore                                      re-start a video wallpaper after login
conf="$HOME/.config/driftwm/config.toml"
state="$HOME/.cache/driftwm-walls/live"
out_dir="$HOME/Pictures/Wallpapers/dithered"
room=48   # extra pixels on each side of a live picture, the room it drifts in

live_start() {
  command -v mpvpaper >/dev/null || { echo "ERR Video wallpapers need mpvpaper (yay -S mpvpaper)"; exit 1; }
  pkill -x mpvpaper
  setsid -f mpvpaper -o "no-audio loop hwdec=auto panscan=1.0" '*' "$1" >/dev/null 2>&1
}

if [ "$1" = restore ]; then
  [ -f "$state" ] && live_start "$(cat "$state")"
  exit 0
fi

src=$1; style=${2:-original}; live=$3
[ "$style" = live ] && { style=theme; live=live; }   # the old "Live" style
# the screen's size, so converted wallpapers match it exactly (1920x1080 if driftwm can't say)
size=$(driftwm msg --json state 2>/dev/null | python3 -c 'import json,sys
s=json.load(sys.stdin)["Ok"]["State"]; o=[o for o in s["outputs"] if o.get("active")] or s["outputs"]
print("%dx%d" % tuple(o[0]["size"]))' 2>/dev/null) || size=1920x1080
[ -n "$size" ] || size=1920x1080
case "${src,,}" in
  *.mp4|*.webm|*.mkv|*.mov|*.gif)
    live_start "$src"; echo "$src" > "$state"; echo "OK $src"; exit 0 ;;
esac

# remember the original picture: wallpaper-coloured themes are taken from it, not from the
# dithered/ASCII copy (which is drawn in the theme's colours and would feed back into it)
mkdir -p "$HOME/.cache/driftwm-walls"; printf '%s' "$src" > "$HOME/.cache/driftwm-walls/source"
# re-theme first, so ASCII is drawn in the new colours (not when theme.py itself asked for this)
[ -n "$WALLS_APPLYING" ] || WALLS_APPLYING=1 "$(dirname "$0")/theme.py" --refresh >/dev/null 2>&1

# a live picture is made a little bigger than the screen, so it has room to drift
tag=""
if [ "$live" = live ]; then
  w=${size%x*}; h=${size#*x}
  size="$((w + 2 * room))x$((h + 2 * room))"
  tag="-live"
fi

case $style in
  cream) dark='#000000'; light='#fdf5c9' ;;
  teal)  dark='#0a1a1a'; light='#5fd4c4' ;;
  theme) read -r dark light < <(python3 -c 'import json,os
t=json.load(open(os.path.expanduser("~/.config/driftwm/shell/theme.json")))
print(*sorted([t["fg"],t["bg"]],key=lambda h:sum(int(h[i:i+2],16) for i in (1,3,5))))' 2>/dev/null || echo "#0c0c0a #fdf5c9")
         rm -f "$out_dir/$(basename "${src%.*}")-theme$([ "$live" = live ] && echo -live).png" ;;   # colours change with the theme
  *)     dark= ;;
esac
n=$(basename "$src")
if [ "$style" = ascii ]; then
  # characters in the current theme's colours (re-rendered each time, the theme may have changed)
  mkdir -p "$out_dir"
  final="$out_dir/${n%.*}-ascii$tag.png"
  read -r fg bg < <(python3 -c 'import json,os;t=json.load(open(os.path.expanduser("~/.config/driftwm/shell/theme.json")));print(t.get("accent") or t["fg"],t["bg"])' 2>/dev/null || echo "#fdf5c9 #0c0c0a")
  # letter size from Settings (ASCII_SIZE overrides it, so the panel can re-render before the file is saved)
  letters=${ASCII_SIZE:-$(python3 -c 'import json,os;print(json.load(open(os.path.expanduser("~/.config/driftwm/shell/settings.json"))).get("asciiSize","fine"))' 2>/dev/null)}
  case $letters in   # letter px, drawn at 2x then shrunk so small letters stay smooth
    small) px=7 ;; medium) px=9 ;; large) px=12 ;; *) px=5 ;;
  esac
  WALL_SIZE=$size python3 -I "$(dirname "$0")/walls-ascii.py" "$src" "$final" "$fg" "$bg" "$px" 2 || { echo "ERR Could not convert this image"; exit 1; }
elif [ -n "$dark" ] && [ -n "$tag" ]; then
  # live and dithered: the GPU dithers the original picture, so nothing to make here
  final=$src
elif [ -n "$dark" ]; then
  mkdir -p "$out_dir"
  final="$out_dir/${n%.*}-$style$tag.png"
  [ -f "$final" ] || magick "${src}[0]" -resize "$size^" -gravity center -extent "$size" \
      -colorspace Gray -normalize -sigmoidal-contrast 6,50% -ordered-dither o8x8 \
      +level-colors "$dark","$light" "$final" || { echo "ERR Could not dither this image"; exit 1; }
elif [ -n "$tag" ]; then
  mkdir -p "$out_dir"
  final="$out_dir/${n%.*}-original$tag.jpg"
  [ -f "$final" ] || magick "${src}[0]" -resize "$size^" -gravity center -extent "$size" -quality 93 "$final" \
      || { echo "ERR Could not prepare this image"; exit 1; }
else
  final=$src
fi

pkill -x mpvpaper; rm -f "$state"
if [ -n "$tag" ]; then
  if [ -n "$dark" ]; then set -- dither "$dark" "$light"
  elif [ "$style" = ascii ]; then set -- drift snap
  else set -- drift; fi
  python3 -I "$(dirname "$0")/walls-live.py" "$final" "$@" || { echo "ERR Could not set the live wallpaper"; exit 1; }
else
  # a plain picture fixed to the screen (this also switches back from the live shader)
  python3 -I - "$conf" "$final" <<'PY'
import re, sys
conf, final = sys.argv[1], sys.argv[2]
s = open(conf).read()
block = '[background]\n# The wallpaper, fixed to the screen (Super+Shift+W to change it).\ntype = "wallpaper"\npath = "%s"  # wallpaper\n\n' % final
s = re.sub(r"^\[background\]\n.*?(?=^\[)", lambda m: block, s, count=1, flags=re.S | re.M)
open(conf, "w").write(s)
PY
  driftwm msg action reload-config >/dev/null
fi
printf '%s\n%s\n%s\n' "$final" "$style" "$live" > "$HOME/.cache/driftwm-walls/current"
echo "OK $final"
