#!/bin/sh
# Settings → Windows: close this compositor and open the other one (drift or hypr), with
# the same apps. Notes the open apps for bin/reopen.py, then leaves a note for
# bin/session.sh, which starts the other compositor once this one has closed.
to="$1"
case "$to" in drift|hypr) ;; *) echo "usage: switch.sh drift|hypr" >&2; exit 2 ;; esac
RUN="${XDG_RUNTIME_DIR:-/tmp}"
SHELLDIR="$HOME/.config/driftwm/shell"

# only from the driftwm-dotfiles login session: anywhere else nothing would start the other one
[ -n "$DRIFTWM_DOTFILES_SESSION" ] || { echo "switch.sh: not in the driftwm-dotfiles session" >&2; exit 1; }

if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ "$XDG_CURRENT_DESKTOP" = Hyprland ]; then
    apps=$(hyprctl clients -j 2>/dev/null | python3 -c 'import json,sys
for c in json.load(sys.stdin): print(c.get("class") or c.get("initialClass") or "")')
else
    apps=$(driftwm msg --json state 2>/dev/null | python3 -c 'import json,sys
s = json.load(sys.stdin)["Ok"]["State"]
for w in s["windows"] + [x for x in s.get("fullscreen") or [] if isinstance(x, dict)]:
    if not w.get("is_widget"): print(w.get("app_id") or "")')
fi
printf '%s\n' "$apps" | python3 -c 'import json,sys
seen = []
for a in sys.stdin.read().split():
    if a and a not in seen: seen.append(a)
json.dump(seen, open(sys.argv[1], "w"))' "$RUN/driftwm-dotfiles-apps.json"

python3 -c 'import json,sys
p = sys.argv[1]
try: s = json.load(open(p))
except Exception: s = {}
s["wm"] = sys.argv[2]
json.dump(s, open(p, "w"), indent=4)' "$SHELLDIR/settings.json" "$to"
touch "$RUN/driftwm-dotfiles-switch"

if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ "$XDG_CURRENT_DESKTOP" = Hyprland ]; then
    hyprctl dispatch 'hl.dsp.exit()' >/dev/null
else
    driftwm msg action quit
fi
