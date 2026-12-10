#!/bin/sh
# The "driftwm-dotfiles" login session: driftwm or Hyprland, whichever Settings → Windows
# says. Flipping that switch runs bin/switch.sh, which leaves a note and closes the
# compositor; this loop then starts the other one straight away, so there's no login
# screen in between. Started by /usr/local/bin/driftwm-dotfiles-session.
SHELLDIR="$HOME/.config/driftwm/shell"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
FLAG="$RUN/driftwm-dotfiles-switch"
export DRIFTWM_DOTFILES_SESSION=1   # tells the shell that switching is possible here

mode() {
    python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("wm", "drift"))' \
        "$SHELLDIR/settings.json" 2>/dev/null || echo drift
}
set_mode() {
    python3 -c 'import json,sys
p = sys.argv[1]
try: s = json.load(open(p))
except Exception: s = {}
s["wm"] = sys.argv[2]
json.dump(s, open(p, "w"), indent=4)' "$SHELLDIR/settings.json" "$1"
}

# Portals and other per-desktop services talk to one compositor: stop them before the next.
between() {
    systemctl --user stop xdg-desktop-portal.service xdg-desktop-portal-hyprland.service \
        xdg-desktop-portal-gtk.service xdg-desktop-portal-gnome.service \
        xdg-desktop-portal-wlr.service 2>/dev/null
    systemctl --user unset-environment WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE \
        XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP 2>/dev/null
}

quick=0
while :; do
    rm -f "$FLAG"
    m=$(mode)
    started=$(date +%s)
    if [ "$m" = hypr ]; then
        export XDG_CURRENT_DESKTOP=Hyprland XDG_SESSION_DESKTOP=Hyprland
        start-hyprland -- --config "$HOME/.config/driftwm/hypr/hyprland.lua"
    else
        # the login shell already ran (SDDM does it), so driftwm-session needn't run it again
        export XDG_CURRENT_DESKTOP=driftwm XDG_SESSION_DESKTOP=driftwm _DRIFTWM_WRAPPER=1
        driftwm-session
    fi
    between
    [ -e "$FLAG" ] && { quick=0; continue; }
    # Closed within seconds without a switch: it didn't start. Try the other one once, so a
    # broken config never locks you out.
    if [ $(( $(date +%s) - started )) -lt 10 ] && [ $quick -eq 0 ]; then
        quick=1
        [ "$m" = hypr ] && set_mode drift || set_mode hypr
        continue
    fi
    break
done
