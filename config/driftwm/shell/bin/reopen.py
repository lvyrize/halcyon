#!/usr/bin/env python3
"""Open the apps you had open, at login and after switching between driftwm and Hyprland.

Run from both compositors' autostart, after the shell.

After a switch, bin/switch.sh left the list of open apps in $XDG_RUNTIME_DIR. On driftwm,
apps on that list that driftwm restored as placeholders open in their old spots on the
canvas, placeholders for apps you'd closed go away, and the rest open fresh. On Hyprland
they all open fresh, through the shell (it knows each app's desktop entry).

With no list (a normal login): on driftwm every placeholder opens, as before; on
Hyprland nothing happens.
"""
import json
import os
import subprocess
import time

RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
LIST = os.path.join(RUN, "driftwm-dotfiles-apps.json")
SHELL = os.environ.get("DRIFT_SHELL") or os.path.expanduser("~/.config/driftwm/shell")
HYPR = bool(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")) and os.environ.get("XDG_CURRENT_DESKTOP") == "Hyprland"
# opened by the session's own autostart, or games: never reopened
SKIP = ("steam", "steam_app_")


def drift_state():
    out = subprocess.run(["driftwm", "msg", "--json", "state"], capture_output=True, text=True).stdout
    try:
        return json.loads(out)["Ok"]["State"]
    except (ValueError, KeyError):
        return None


def placeholders():
    st = drift_state()
    return [w for w in (st or {}).get("windows", []) if w.get("suspended")]


def open_app(app):
    """Through the shell, which finds the desktop entry. It may still be starting: retry."""
    for _ in range(40):
        r = subprocess.run(["qs", "-p", SHELL, "ipc", "call", "island", "openApp", app],
                           capture_output=True, text=True)
        if r.returncode == 0:
            return
        time.sleep(0.5)


def main():
    try:
        apps = json.load(open(LIST))
        os.unlink(LIST)
    except (OSError, ValueError):
        apps = None
    if apps is not None:
        apps = [a for a in apps if not a.startswith(SKIP)]

    if not HYPR:
        # the restored session can land a moment after autostart runs: wait up to ~10 s
        ph = []
        for _ in range(20):
            ph = placeholders()
            if ph:
                break
            time.sleep(0.5)
        for w in ph:
            if apps is None or w["app_id"] in apps:
                subprocess.run(["driftwm", "msg", "relaunch", "--id", str(w["id"])], capture_output=True)
                if apps is not None:
                    apps.remove(w["app_id"])
                time.sleep(0.3)
            else:
                subprocess.run(["driftwm", "msg", "close", "--id", str(w["id"])], capture_output=True)
    for app in apps or []:
        open_app(app)
        time.sleep(0.3)


if __name__ == "__main__":
    main()
