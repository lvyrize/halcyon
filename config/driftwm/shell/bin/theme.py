#!/usr/bin/env python3
"""Apply a colour theme to the whole desktop.

    theme.py <preset>                       e.g. cream, paper, nord
    theme.py wallpaper [dark|light] [type]  colours from the wallpaper via matugen
    theme.py --refresh                      re-run if settings say "follow the wallpaper"

Writes shell/theme.json (the shell picks it up live), recolours the icon set,
sets driftwm's window borders, and in wallpaper mode also runs your own
matugen config (~/.config/matugen) so kitty, the fish prompt and fastfetch match.
"""
import json
import os
import re
import subprocess
import sys

HOME = os.path.expanduser("~")
SHELL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# installed on its own for plain Hyprland (install-island.sh): the window borders and the
# wallpaper there are the user's own, so only the shell's colours and icons change
PLAIN = SHELL != os.path.join(HOME, ".config/driftwm/shell")
CONF = os.path.join(HOME, ".config/driftwm/config.toml")
CACHE = os.path.join(HOME, ".cache/driftwm-shell/icons")

# name: (foreground, background, light?)
PRESETS = {
    "cream":   ("#fdf5c9", "#0c0c0a", False),
    "paper":   ("#16150f", "#fdf5c9", True),
    "mono":    ("#f0f0f0", "#0a0a0a", False),
    "sage":    ("#d9e6c6", "#0e120c", False),
    "gruvbox": ("#ebdbb2", "#1d2021", False),
    "nord":    ("#e5e9f0", "#2b303b", False),
    "rose":    ("#e0def4", "#191724", False),
}
BASE_FG, BASE_BG = "#fdf5c9", "#0c0c0a"   # colours baked into the source icons


def mix(a, b, t):
    a = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    b = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(a, b))


SOURCE = os.path.join(HOME, ".cache/driftwm-walls/source")   # the original image behind a dithered/ASCII wallpaper


def wallpaper():
    # colours come from the original picture, never the processed copy (that one is drawn
    # in the theme's own colours, which would feed the theme back into itself)
    try:
        src = open(SOURCE).read().strip()
        if src and os.path.exists(src):
            return src
    except OSError:
        pass
    with open(CONF) as f:
        for line in f:
            m = re.match(r'\s*path\s*=\s*"([^"]+)".*#\s*wallpaper', line)
            if m:
                return os.path.expanduser(m.group(1))
    return ""


def greyish(img):
    """True for (nearly) black-and-white pictures, where matugen would invent a blue."""
    try:
        from PIL import Image, ImageStat
        im = Image.open(img)
        im.seek(0)
        h, sat, val = im.convert("RGB").resize((160, 90)).convert("HSV").split()
        lit = val.point(lambda x: 255 if x > 24 else 0)       # ignore near-black pixels
        return ImageStat.Stat(sat, lit).mean[0] < 26           # average saturation (0-255)
    except Exception:
        return False


def from_matugen(mode, kind):
    img = wallpaper()
    if greyish(img):
        kind = "scheme-monochrome"
    out = subprocess.run(["matugen", "image", img, "-m", mode, "-t", kind, "--source-color-index", "0",
                          "--dry-run", "-j", "hex"], capture_output=True, text=True, timeout=60).stdout
    c = json.loads(out)["colors"]
    pick = lambda k: c[k][mode]["color"]
    # Material roles: neutral text on a surface, the wallpaper colour only for highlights
    return {"fg": pick("on_surface"), "bg": pick("surface_container_lowest"),
            "accent": pick("primary"), "accentText": pick("on_primary")}, img, kind


def icons(fg, dark):
    """c = icons in the text colour, k = icons drawn on a highlighted (accent) button."""
    d = os.path.join(CACHE, f"{fg[1:]}-{dark[1:]}")
    for sub, col in (("c", fg), ("k", dark)):
        os.makedirs(os.path.join(d, sub), exist_ok=True)
        src = os.path.join(SHELL, "icons", sub)
        for n in os.listdir(src):
            if not n.endswith(".svg"):
                continue
            t = open(os.path.join(src, n)).read()
            t = t.replace(BASE_FG if sub == "c" else BASE_BG, col)
            open(os.path.join(d, sub, n), "w").write(t)
    return d


def borders(fg, bg, accent):
    if PLAIN:
        return
    s = open(CONF).read()
    s = re.sub(r'^border_color = "#[0-9a-fA-F]+"', f'border_color = "{mix(bg, fg, 0.25)}"', s, flags=re.M)
    s = re.sub(r'^border_color_focused = "#[0-9a-fA-F]+"', f'border_color_focused = "{accent}"', s, flags=re.M)
    open(CONF, "w").write(s)
    # the same borders for Hypr mode: hypr/hyprland.lua loads this file last
    hypr = os.path.join(HOME, ".config/driftwm/hypr")
    if os.path.isdir(hypr):
        with open(os.path.join(hypr, "theme.lua"), "w") as f:
            f.write("-- written by shell/bin/theme.py: window borders in the theme's colours\n"
                    'hl.config({ general = { col = { active_border = "rgb(%s)", inactive_border = "rgb(%s)" } } })\n'
                    % (accent.lstrip("#"), mix(bg, fg, 0.25).lstrip("#")))
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") and os.environ.get("XDG_CURRENT_DESKTOP") == "Hyprland":
        subprocess.run(["hyprctl", "reload"], capture_output=True)
    else:
        subprocess.run(["driftwm", "msg", "action", "reload-config"], capture_output=True)


def main(argv):
    name = (argv[0] if argv else "cream").lower()
    mode = argv[1] if len(argv) > 1 else "dark"
    kind = argv[2] if len(argv) > 2 else "scheme-tonal-spot"
    if name == "wallpaper":
        cols, img, kind = from_matugen(mode, kind)
        fg, bg, accent, accent_text = cols["fg"], cols["bg"], cols["accent"], cols["accentText"]
        light = mode == "light"
        # the rest of the system (kitty, fish prompt, fastfetch) from your matugen templates
        user_cfg = os.path.join(SHELL, "matugen.toml")   # your templates minus Hyprland
        if os.path.exists(user_cfg) and img:
            subprocess.Popen(["matugen", "-c", user_cfg, "image", img, "-m", mode, "-t", kind,
                              "--source-color-index", "0", "-q", "--continue-on-error"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    else:
        fg, bg, light = PRESETS.get(name, PRESETS["cream"])
        accent, accent_text = fg, bg
    d = icons(fg, accent_text)
    borders(fg, bg, accent)
    theme = {"name": name, "fg": fg, "bg": bg, "accent": accent, "accentText": accent_text,
             "light": light, "iconDir": d}
    tmp = os.path.join(SHELL, ".theme.json.tmp")
    with open(tmp, "w") as f:
        json.dump(theme, f, indent=2)
    os.replace(tmp, os.path.join(SHELL, "theme.json"))
    redraw_wallpaper()
    print(json.dumps(theme))


def redraw_wallpaper():
    """Wallpapers drawn in the theme's colours (Dithered · Theme, ASCII) are redrawn in the new ones."""
    if PLAIN or os.environ.get("WALLS_APPLYING"):
        return                      # walls-apply.sh is already drawing it
    try:
        lines = open(os.path.join(HOME, ".cache/driftwm-walls/current")).read().split("\n")
        src = open(os.path.join(HOME, ".cache/driftwm-walls/source")).read().strip()
    except OSError:
        return
    style = lines[1] if len(lines) > 1 else ""
    live = lines[2] if len(lines) > 2 else ""
    if style == "live":
        style, live = "theme", "live"
    if style in ("theme", "ascii") and src:
        subprocess.Popen([os.path.join(SHELL, "bin", "walls-apply.sh"), src, style, live],
                         env=dict(os.environ, WALLS_APPLYING="1"), stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)


def refresh():
    """After a wallpaper change: re-theme only if the theme follows the wallpaper."""
    try:
        cfg = json.load(open(os.path.join(SHELL, "settings.json")))
    except (OSError, ValueError):
        return
    if cfg.get("theme") == "wallpaper":
        main(["wallpaper", cfg.get("themeMode", "dark"), cfg.get("themeScheme", "scheme-tonal-spot")])


if __name__ == "__main__":
    if sys.argv[1:2] == ["--refresh"]:
        refresh()
    else:
        main(sys.argv[1:])
