#!/usr/bin/env python3
"""Point driftwm's background at a live (drifting) wallpaper shader.

    walls-live.py <picture> drift [snap]       the picture drifts as you move (it should be a little
                                               bigger than the screen: the extra is its room to move;
                                               snap = in whole pixels, for ASCII)
    walls-live.py <picture> dither <dark> <light>
                                               the picture is dithered on the GPU in two colours, the
                                               dots fixed to the screen while the picture drifts
"""
import json, os, re, subprocess, sys

HOME = os.path.expanduser("~")
SHELL = os.path.join(HOME, ".config/driftwm/shell")
CONF = os.path.join(HOME, ".config/driftwm/config.toml")
CACHE = os.path.join(HOME, ".cache/driftwm-walls")
OUT = os.path.join(CACHE, "live.glsl")


def rgb(h):
    h = h.lstrip("#")
    return ", ".join(f"{int(h[i:i + 2], 16) / 255:.4f}" for i in (0, 2, 4))


def screen():
    """the active output's size in pixels, e.g. "1920.0, 1080.0" """
    try:
        st = json.loads(subprocess.run(["driftwm", "msg", "--json", "state"], capture_output=True, text=True).stdout)["Ok"]["State"]
        o = [o for o in st["outputs"] if o.get("active")] or st["outputs"]
        w, h = o[0]["size"]
    except Exception:
        w, h = 1920, 1080
    return f"{float(w):.1f}, {float(h):.1f}"


def main(a):
    if len(a) < 2:
        return
    pic, kind = a[0], a[1]
    os.makedirs(CACHE, exist_ok=True)
    if kind == "dither":
        glsl = open(os.path.join(SHELL, "live-dither.glsl")).read()
        glsl = glsl.replace("@INK@", rgb(a[2])).replace("@CREAM@", rgb(a[3]))
    else:
        glsl = open(os.path.join(SHELL, "live-drift.glsl")).read()
        glsl = glsl.replace("@SNAP@", "1.0" if a[2:3] == ["snap"] else "0.0")
    open(OUT, "w").write(glsl.replace("@SCREEN@", screen()))
    block = ('[background]\n'
             '# The wallpaper, drifting a little as you move around (Super+Shift+W to change it).\n'
             'type = "shader"\n'
             f'path = "{OUT}"\n'
             f'texture = "{pic}"  # wallpaper\n\n')
    s = open(CONF).read()
    s = re.sub(r"^\[background\]\n.*?(?=^\[)", lambda m: block, s, count=1, flags=re.S | re.M)
    open(CONF, "w").write(s)
    subprocess.run(["driftwm", "msg", "action", "reload-config"], capture_output=True)


main(sys.argv[1:])
