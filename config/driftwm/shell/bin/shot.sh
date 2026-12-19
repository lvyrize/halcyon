#!/usr/bin/env bash
# Screenshots and recordings.
#   shot.sh screen            the whole screen, right away
#   shot.sh area              pick an area with slurp (fallback; Super+Shift+S uses the shell's own tool)
#   shot.sh freeze            grab the screen to the freeze file the capture tool shows
#   shot.sh crop X Y W H      cut that part (in pixels) out of the freeze file
#   shot.sh done FILE         a recording finished: copy it, make its preview, tell the dock
#   shot.sh edit X Y W H      cut it out and open it in satty to draw on (saved when you close it)
#   shot.sh text X Y W H      read the text in that part (tesseract) and copy it
#   shot.sh qr X Y W H        read a QR or bar code in that part (zbarimg) and copy it
#   shot.sh colour X Y        copy the colour of that pixel as #rrggbb
# A picture is copied, saved in ~/Pictures/Screenshots and shown in the dock (Edit, Folder, Delete).
mode=${1:-area}
shell=$(cd "$(dirname "$0")/.." && pwd)
# Settings → Screenshot: the folder, the language text is read in, and the dock's preview
set_() { jq -r ".$1 // empty" "$shell/settings.json" 2>/dev/null; }
pics=$(xdg-user-dir PICTURES 2>/dev/null); [ -d "$pics" ] || pics=$HOME/Pictures
dir=$(set_ shotDir); dir=${dir/#\~/$HOME}; [ -n "$dir" ] || dir=$pics/Screenshots
lang=$(set_ ocrLang); [ -n "$lang" ] || lang=eng
preview=$(set_ shotPreview)
cache=$HOME/.cache/driftwm-shell
freeze=$cache/freeze.png
mkdir -p "$dir" "$cache"
f=$dir/Screenshot_$(date +%Y-%m-%d-%H%M%S).png

tell() { if [ "$preview" = false ]; then say "Saved" "$(basename "$1")" camera; else qs -p "$shell" ipc call island shot "$1"; fi; }
say() { notify-send -a Capture -i "${3:-camera}" "$1" "$2"; }
part=$cache/part.png
cutout() { magick "$freeze" -crop "${3}x${4}+${1}+${2}" +repage "$part"; }

case $mode in
  freeze) exec grim "$freeze" ;;
  done)
    v=$2; [ -s "$v" ] || exit 1
    printf 'file://%s\n' "$v" | wl-copy --type text/uri-list
    ffmpeg -loglevel error -y -ss 0.3 -i "$v" -frames:v 1 -vf "scale=224:126:force_original_aspect_ratio=increase,crop=224:126" "$cache/shot.png" \
      || ffmpeg -loglevel error -y -i "$v" -frames:v 1 -vf "scale=224:126:force_original_aspect_ratio=increase,crop=224:126" "$cache/shot.png"
    tell "$v"; exit 0 ;;
  text)
    cutout "$2" "$3" "$4" "$5" || exit 1
    # small text reads better a little bigger
    t=$(magick "$part" -resize 200% -colorspace gray - | tesseract -l "$lang" - - 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed '/./,$!d')
    if [ -z "$t" ]; then say "No text found" "Try a larger area, or one with sharper text."; exit 0; fi
    printf '%s' "$t" | wl-copy
    say "Text copied" "$(printf '%s' "$t" | head -c 160)"; exit 0 ;;
  qr)
    cutout "$2" "$3" "$4" "$5" || exit 1
    t=$(zbarimg -q --raw "$part" 2>/dev/null || zbarimg -q --raw <(magick "$part" -resize 300% png:-) 2>/dev/null)
    if [ -z "$t" ]; then say "No code found" "Pick an area with the whole QR code or bar code in it."; exit 0; fi
    printf '%s' "$t" | wl-copy
    say "Code copied" "$(printf '%s' "$t" | head -c 160)"; exit 0 ;;
  colour)
    hex=$(magick "$freeze" -format '%[hex:p{'"$2,$3"'}]' info: 2>/dev/null | cut -c1-6 | tr 'A-F' 'a-f')
    [ -n "$hex" ] || exit 1
    printf '#%s' "$hex" | wl-copy
    magick -size 96x96 "xc:#$hex" "$cache/swatch.png"
    say "#$hex copied" "The colour under the pointer." "$cache/swatch.png"; exit 0 ;;
  edit)
    magick "$freeze" -crop "${4}x${5}+${2}+${3}" +repage "$f" || exit 1
    satty -f "$f" -o "$f" --copy-command wl-copy --early-exit --initial-tool arrow
    [ -s "$f" ] || exit 0 ;;
  crop) magick "$freeze" -crop "${4}x${5}+${2}+${3}" +repage "$f" || exit 1 ;;
  area) g=$(slurp -d) || exit 0; grim -g "$g" "$f" || exit 1 ;;
  *) grim "$f" || exit 1 ;;
esac

wl-copy --type image/png < "$f"
magick "$f" -thumbnail 224x126^ -gravity center -extent 224x126 "$cache/shot.png"
tell "$f"
