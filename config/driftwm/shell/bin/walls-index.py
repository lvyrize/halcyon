#!/usr/bin/env python3
"""Index ~/Pictures/Wallpapers for the picker: thumbnails + main color.
Folders inside it (but not dithered/, the picker's own output) show up as folders in the picker.
Writes ~/.cache/driftwm-walls/index.json. Only new/changed files are processed."""
import colorsys, json, os, subprocess, sys
from PIL import Image

HOME = os.path.expanduser("~")
DIR = os.path.join(HOME, "Pictures/Wallpapers")
CACHE = os.path.join(HOME, ".cache/driftwm-walls")
INDEX = os.path.join(CACHE, "index.json")
PICS = {".png", ".jpg", ".jpeg", ".webp"}
VIDS = {".mp4", ".webm", ".mkv", ".mov", ".gif"}
HUES = [("red", 345, 15), ("orange", 15, 40), ("yellow", 40, 70), ("green", 70, 170),
        ("blue", 170, 260), ("purple", 260, 290), ("pink", 290, 345)]

def thumb(src, dst, video):
    if os.path.exists(dst):
        return True
    try:
        if video:
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", "1", "-i", src, "-frames:v", "1",
                            "-vf", "scale=320:180:force_original_aspect_ratio=increase,crop=320:180", dst],
                           check=True, timeout=30)
        else:
            im = Image.open(src); im.draft("RGB", (640, 360)); im = im.convert("RGB")
            w, h = im.size; s = max(320 / w, 180 / h)
            im = im.resize((max(320, round(w * s)), max(180, round(h * s))), Image.LANCZOS)
            l, t = (im.width - 320) // 2, (im.height - 180) // 2
            im.crop((l, t, l + 320, t + 180)).save(dst)
        return True
    except Exception as e:
        print("thumb failed:", src, e, file=sys.stderr)
        return False

def color(path):
    im = Image.open(path).convert("RGB").resize((48, 27))
    weights = {n: 0.0 for n, _, _ in HUES}
    colorful = 0.0
    px = list(im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata())
    for r, g, b in px:
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if s < 0.25 or v < 0.2:
            continue
        w = s * v; colorful += w; deg = h * 360
        for n, a, z in HUES:
            if (a > z and (deg >= a or deg < z)) or (a <= deg < z):
                weights[n] += w; break
    if colorful / len(px) < 0.08:
        return "mono"
    return max(weights, key=weights.get)

def main():
    os.makedirs(CACHE, exist_ok=True)
    old = {}
    try:
        old = {e["path"]: e for e in json.load(open(INDEX))}
    except Exception:
        pass
    out = []
    for top, dirs, files in os.walk(DIR):
        rel = os.path.relpath(top, DIR)
        rel = "" if rel == "." else rel
        dirs[:] = sorted(d for d in dirs if not d.startswith(".") and not (rel == "" and d == "dithered"))
        for name in files:
            p = os.path.join(top, name)
            ext = os.path.splitext(name)[1].lower()
            if ext not in PICS | VIDS:
                continue
            st = os.stat(p)
            e = old.get(p)
            if e and e.get("mtime") == int(st.st_mtime) and os.path.exists(e["thumb"]):
                e["folder"] = rel
                out.append(e); continue
            video = ext in VIDS
            stem = os.path.splitext(name)[0]
            t = os.path.join(CACHE, (rel.replace("/", "__") + "__" if rel else "") + stem + ".png")
            if not thumb(p, t, video):
                continue
            out.append({"name": name, "path": p, "thumb": t, "kind": "live" if video else "picture",
                        "color": color(t), "mtime": int(st.st_mtime), "folder": rel})
    out.sort(key=lambda e: -e["mtime"])
    tmp = INDEX + ".tmp"
    json.dump(out, open(tmp, "w"))
    os.replace(tmp, INDEX)
    print(len(out))

main()
