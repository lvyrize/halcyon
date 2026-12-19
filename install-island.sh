#!/usr/bin/env bash
# Installs the Driftwood island (the dock, its panels, notifications, launcher, clipboard and
# capture tool) on a plain Hyprland, without driftwm. Your Hyprland config, wallpaper and
# window borders stay yours: the installer adds one line that loads its own small file.
#
#   curl -fsSL https://raw.githubusercontent.com/lvyrize/driftwood/main/install-island.sh | bash
#
#   ./install-island.sh              asks a couple of things, then does everything
#   ./install-island.sh --yes        no questions
#   ./install-island.sh --uninstall  takes it out again
set -euo pipefail

REPO_URL="https://github.com/lvyrize/driftwood.git"
CLONE_DIR="$HOME/.local/share/driftwood"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/island"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
IPC="qs -c island ipc call island"
MARK="Driftwood island (install-island.sh)"

# packages from the official Arch repos (other distros: install the same things yourself)
PACKAGES=(
  quickshell          # the island itself
  grim slurp wl-clipboard satty   # screenshots, and Edit in the preview
  wf-recorder ffmpeg  # screen recording
  tesseract tesseract-data-eng zbar libnotify  # capture tools: copy text, read QR codes; notices
  cliphist            # clipboard history
  libqalculate        # sums in the launcher
  bluez bluez-utils   # Bluetooth in the System panel
  playerctl           # music controls
  wireplumber         # sound
  swaylock            # the lock screen's password check (and its backup)
  imagemagick python  # thumbnails, theme colours
  ttf-iosevka-nerd    # the font
  git
)

YES=0
SKIP_PACKAGES=0
UNINSTALL=0

# ---------- output ----------
if [ -t 1 ]; then
  B=$'\e[1m'; D=$'\e[2m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; N=$'\e[0m'
else
  B=; D=; G=; Y=; R=; N=
fi
step() { printf '\n%s==> %s%s\n' "$B" "$1" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$1"; }
note() { printf '  %s%s%s\n' "$D" "$1" "$N"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$1"; }
die()  { printf '\n%sError:%s %s\n' "$R" "$N" "$1" >&2; exit 1; }
ask() {   # ask "Question" default(y/n)
  [ "$YES" = 1 ] && return 0
  local hint=" [Y/n] " a
  [ "$2" = n ] && hint=" [y/N] "
  read -r -p "  $1$hint" a </dev/tty || a=
  a=${a:-$2}
  [[ $a =~ ^[Yy] ]]
}

usage() {
  cat <<EOF
Install the Driftwood island on Hyprland.

Usage: ./install-island.sh [options]

  -y, --yes          don't ask anything, answer yes
      --no-packages  only install the island, skip pacman
      --uninstall    remove the island and the line it added to your Hyprland config
  -h, --help         show this help
EOF
}

for a in "$@"; do
  case $a in
    -y|--yes) YES=1 ;;
    --no-packages) SKIP_PACKAGES=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "unknown option: $a" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not root. It asks for your password when it needs it."

# Hyprland 0.57 and later read hyprland.lua; older ones hyprland.conf
if [ -f "$HYPR/hyprland.lua" ]; then
  KIND=lua; MAIN="$HYPR/hyprland.lua"; OWN="$HYPR/island.lua"; LOAD="require(\"island\")  -- $MARK"
elif [ -f "$HYPR/hyprland.conf" ]; then
  KIND=conf; MAIN="$HYPR/hyprland.conf"; OWN="$HYPR/island.conf"; LOAD="source = $OWN  # $MARK"
else
  die "no Hyprland config in $HYPR (hyprland.lua or hyprland.conf). Start Hyprland once so it writes one, then run this again."
fi

# ---------- uninstall ----------
if [ "$UNINSTALL" = 1 ]; then
  step "Removing the island"
  pkill -f "qs -c island" 2>/dev/null && ok "stopped it" || true
  if grep -qF "$MARK" "$MAIN"; then
    sed -i "\|$MARK|d" "$MAIN"
    ok "took the line out of $MAIN"
  fi
  [ -f "$OWN" ] && rm "$OWN" && ok "removed $OWN"
  if [ -d "$DEST" ]; then
    backup="$DEST.removed-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$backup"
    ok "moved the island to $backup (delete it when you're sure)"
  fi
  echo; echo "Done. Turn your old bar and notification app back on if you had turned them off."
  exit 0
fi

# ---------- where the files are ----------
# Run from a clone, the files sit next to this script. Piped from curl, we clone the repo first.
SRC=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)
if [ -z "$SRC" ] || [ ! -d "$SRC/config/driftwm/shell" ]; then
  command -v git >/dev/null || die "git is needed to download the files (on Arch: sudo pacman -S git)"
  printf 'Downloading Driftwood to %s\n' "$CLONE_DIR"
  if [ -d "$CLONE_DIR/.git" ]; then
    git -C "$CLONE_DIR" pull --ff-only -q || die "couldn't update $CLONE_DIR"
  else
    git clone -q --depth 1 "$REPO_URL" "$CLONE_DIR" || die "couldn't download $REPO_URL"
  fi
  SRC=$CLONE_DIR
fi

# ---------- packages ----------
step "Packages"
if [ "$SKIP_PACKAGES" = 1 ]; then
  note "skipped (--no-packages)"
elif ! command -v pacman >/dev/null; then
  warn "not an Arch-based system, so nothing is installed for you. The island needs:"
  note "${PACKAGES[*]}"
else
  mapfile -t missing < <(pacman -T "${PACKAGES[@]}" 2>/dev/null || true)
  if [ ${#missing[@]} -eq 0 ]; then
    ok "everything is already installed"
  elif ask "Install ${missing[*]} with pacman?" y; then
    sudo pacman -S --needed "${missing[@]}"
  else
    warn "skipped; some panels won't work until these are installed"
  fi
fi
command -v qs >/dev/null || die "Quickshell (qs) isn't installed, and the island runs on it."

# ---------- the island ----------
step "The island"
keep=()
if [ -d "$DEST" ]; then
  old="$DEST.old-$(date +%Y%m%d-%H%M%S)"
  mv "$DEST" "$old"
  for f in settings.json pins.json launches.json theme.json; do [ -f "$old/$f" ] && keep+=("$f"); done
fi
mkdir -p "$DEST"
cp -r "$SRC/config/driftwm/shell/." "$DEST/"
rm -rf "$DEST/bin/__pycache__"
chmod +x "$DEST/bin/"* "$DEST/sysmon.sh"
for f in "${keep[@]}"; do cp "$old/$f" "$DEST/$f"; done
[ -n "${old:-}" ] && ok "updated (your settings kept; the old copy is in $old)" || ok "installed in $DEST"

# colours and icons; on Hyprland it leaves your borders alone
if [ ! -f "$DEST/theme.json" ] || [ ! -d "$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["iconDir"])' "$DEST/theme.json" 2>/dev/null)" ]; then
  python3 "$DEST/bin/theme.py" cream >/dev/null 2>&1 && ok "theme set to Cream (more in Settings)" \
    || warn "couldn't set the theme yet. Pick one in the island's Settings."
fi

# ---------- Hyprland ----------
step "Hyprland ($MAIN)"
binds=0
ask "Add the island's shortcuts (Super+R launcher, Super+V clipboard, Alt+Tab, Super+Shift+S capture…)?" y && binds=1

if [ "$KIND" = lua ]; then
  {
    echo "-- $MARK: the island and its shortcuts. Delete this file and the require line in"
    echo "-- hyprland.lua to take it out (or run install-island.sh --uninstall)."
    echo 'hl.on("hyprland.start", function()'
    echo '  hl.exec_cmd("qs -c island")                      -- the dock, panels, notifications'
    echo '  hl.exec_cmd("wl-paste --watch cliphist store")   -- clipboard history'
    echo 'end)'
    if [ "$binds" = 1 ]; then
      echo
      echo "local function key(k, args, opts) hl.bind(k, hl.dsp.exec_cmd(\"$IPC \" .. args), opts) end"
      echo 'key("SUPER + R", "open run")              -- launcher: apps, windows, emoji, files'
      echo 'key("SUPER + period", "tab emoji")'
      echo 'key("SUPER + V", "open clip")             -- clipboard history'
      echo 'key("SUPER + N", "open ntf")              -- notifications'
      echo 'key("SUPER + B", "open sys")              -- system: stats, Bluetooth'
      echo 'key("SUPER + D", "shelf")                 -- the shelf: note, timer, calculator'
      echo 'key("SUPER + SHIFT + S", "snap")          -- capture: a photo or a video'
      echo 'key("Print", "snap")'
      echo 'key("SUPER + SPACE", "playpause", { locked = true })'
      echo 'key("ALT + Tab", "next")'
      echo 'key("ALT + SHIFT + Tab", "prev")'
      echo "hl.bind(\"SUPER + L\", hl.dsp.exec_cmd(\"$DEST/bin/lock.sh\"), { locked = true })"
    fi
  } > "$OWN"
else
  {
    echo "# $MARK: the island and its shortcuts. Delete this file and the source line in"
    echo "# hyprland.conf to take it out (or run install-island.sh --uninstall)."
    echo 'exec-once = qs -c island                      # the dock, panels, notifications'
    echo 'exec-once = wl-paste --watch cliphist store   # clipboard history'
    if [ "$binds" = 1 ]; then
      echo
      echo "bind = SUPER, R, exec, $IPC open run"
      echo "bind = SUPER, period, exec, $IPC tab emoji"
      echo "bind = SUPER, V, exec, $IPC open clip"
      echo "bind = SUPER, N, exec, $IPC open ntf"
      echo "bind = SUPER, B, exec, $IPC open sys"
      echo "bind = SUPER, D, exec, $IPC shelf"
      echo "bind = SUPER SHIFT, S, exec, $IPC snap"
      echo "bind = , Print, exec, $IPC snap"
      echo "bindl = SUPER, SPACE, exec, $IPC playpause"
      echo "bind = ALT, Tab, exec, $IPC next"
      echo "bind = ALT SHIFT, Tab, exec, $IPC prev"
      echo "bindl = SUPER, L, exec, $DEST/bin/lock.sh"
    fi
  } > "$OWN"
fi
ok "wrote $OWN"
if grep -qF "$MARK" "$MAIN"; then
  ok "$(basename "$MAIN") already loads it"
else
  cp "$MAIN" "$MAIN.before-island"
  printf '\n%s\n' "$LOAD" >> "$MAIN"
  ok "added one line to $(basename "$MAIN") (the old one is in $(basename "$MAIN").before-island)"
fi
[ "$binds" = 1 ] && note "if one of these keys already did something, Hyprland now runs both: change it in $OWN"

# ---------- notifications ----------
# The island shows notifications. Another notification app that D-Bus can start on demand
# (mako, dunst, swaync) wins the race at login, and then its boxes show instead.
for unit in mako.service dunst.service swaync.service; do
  if systemctl --user cat "$unit" >/dev/null 2>&1 && ask "Turn off $unit so notifications show in the island?" y; then
    systemctl --user mask --now "$unit" 2>/dev/null && ok "$unit won't take over notifications" \
      || warn "couldn't turn off $unit"
  fi
done
for app in waybar mako dunst swaync; do
  grep -qE "^[^#]*\b$app\b" "$MAIN" 2>/dev/null && warn "your config still starts $app; take it out if the island replaces it"
done

# ---------- start it ----------
printf '\n%sAll done.%s\n\n' "$G$B" "$N"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  pkill -f "qs -c island" 2>/dev/null || true
  setsid -f qs -c island >/dev/null 2>&1
  [ "$binds" = 1 ] && hyprctl reload >/dev/null 2>&1 || true
  echo "The island is running. It starts by itself whenever you log in to Hyprland."
else
  echo "Log in to Hyprland and the island starts by itself."
fi
echo "Switch workspaces to see the dots. Settings are behind the gear on the island."
exit 0
