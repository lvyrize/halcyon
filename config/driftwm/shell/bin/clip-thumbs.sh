#!/usr/bin/env bash
# Makes small thumbnails for clipboard pictures: clip-thumbs.sh <cliphist id>...
# Each one is made once, in ~/.cache/driftwm-shell/clip/<id>.png
d=$HOME/.cache/driftwm-shell/clip
mkdir -p "$d"
for id in "$@"; do
  [ -s "$d/$id.png" ] && continue
  cliphist decode "$id" | magick - -thumbnail 128x80^ -gravity center -extent 128x80 "$d/$id.png" 2>/dev/null
done
find "$d" -name '*.png' -mtime +30 -delete
exit 0
