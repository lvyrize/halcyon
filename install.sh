#!/usr/bin/env bash
# Installs the driftwm desktop from this repo: driftwm itself (if missing), the packages the
# shell needs, and the config in ~/.config/driftwm. Arch Linux and Arch-based distros only.
#
#   ./install.sh            asks once, then does everything
#   ./install.sh --yes      no questions
#   ./install.sh --help     all options
set -euo pipefail

REPO_URL="https://github.com/lvyrize/driftwood.git"
CLONE_DIR="$HOME/.local/share/driftwood"

# packages from the official Arch repos
PACKAGES=(
  quickshell          # the dock, panels and notifications
  hyprland            # Hyprland mode (dock → Settings → Windows)
  matugen             # colors from your wallpaper
  kitty               # terminal (Super+Q)
  fuzzel              # wallpaper search
  swaylock            # backup lock screen
  grim slurp wl-clipboard satty   # screenshots, and Edit in the preview
  wf-recorder ffmpeg  # screen recording (Super+Shift+S, Video)
  tesseract tesseract-data-eng zbar libnotify  # capture tools: copy text, read QR codes; notices
  cliphist            # clipboard history (Super+V)
  libqalculate        # sums in the launcher
  bluez bluez-utils   # Bluetooth in the System panel
  playerctl           # music controls
  cava                # Settings → Island → Real visualizer
  sound-theme-freedesktop  # Settings → Sounds
  wireplumber         # sound (devices and per-app volume live in the island)
  xwayland-satellite  # X11 apps and games
  imagemagick python python-pillow python-numpy   # wallpaper styles
  ttf-iosevka-nerd    # the font
  curl git
)

YES=0
SKIP_PACKAGES=0
DRY=0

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
run()  { if [ "$DRY" = 1 ]; then note "would run: $*"; else "$@"; fi; }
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
Install the driftwm desktop.

Usage: ./install.sh [options]

  -y, --yes          don't ask anything, answer yes
      --no-packages  only install the config, skip pacman and the AUR
      --dry-run      show what would happen without changing anything
  -h, --help         show this help

Your current ~/.config/driftwm, if you have one, is moved to a backup folder first.
EOF
}

for a in "$@"; do
  case $a in
    -y|--yes) YES=1 ;;
    --no-packages) SKIP_PACKAGES=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "unknown option: $a" ;;
  esac
done

# ---------- where the files are ----------
# Run from a clone, the files sit next to this script. Piped from curl, we clone the repo first.
SRC=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)
if [ -z "$SRC" ] || [ ! -d "$SRC/config/driftwm" ]; then
  command -v git >/dev/null || die "git is needed to download the files: sudo pacman -S git"
  printf 'Downloading Driftwood to %s\n' "$CLONE_DIR"
  if [ -d "$CLONE_DIR/.git" ]; then
    git -C "$CLONE_DIR" pull --ff-only -q || die "couldn't update $CLONE_DIR"
  else
    git clone -q --depth 1 "$REPO_URL" "$CLONE_DIR" || die "couldn't download $REPO_URL"
  fi
  SRC=$CLONE_DIR
fi

# ---------- checks ----------
[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not root. It asks for your password when it needs it."
command -v pacman >/dev/null || die "this installer is for Arch Linux and Arch-based distros (it uses pacman).
  On other distros, install driftwm and quickshell yourself, then run: ./install.sh --no-packages"

have_driftwm=0; command -v driftwm >/dev/null && have_driftwm=1
missing=()
if [ "$SKIP_PACKAGES" = 0 ]; then
  mapfile -t missing < <(pacman -T "${PACKAGES[@]}" 2>/dev/null || true)
fi
helper=; for h in paru yay; do command -v $h >/dev/null && { helper=$h; break; }; done

# ---------- the plan ----------
printf '\n%sdriftwm desktop installer%s\n' "$B" "$N"
printf 'This will:\n'
if [ "$SKIP_PACKAGES" = 0 ]; then
  if [ "$have_driftwm" = 0 ]; then
    if [ -n "$helper" ]; then printf '  • install driftwm from the AUR with %s\n' "$helper"
    else printf '  • build driftwm from the AUR (takes a few minutes the first time)\n'; fi
  fi
  [ ${#missing[@]} -gt 0 ] && printf '  • install with pacman: %s\n' "${missing[*]}"
fi
[ -e "$HOME/.config/driftwm" ] && printf '  • move your current ~/.config/driftwm to a backup folder\n'
printf '  • put the new config in ~/.config/driftwm\n'
printf '  • add a "Driftwood" login session that can switch between driftwm and Hyprland (asks for sudo)\n'
printf '  • add a starter wallpaper to ~/Pictures/Wallpapers\n'
[ "$DRY" = 1 ] && printf '\n%sDry run: nothing will be changed.%s\n' "$Y" "$N"
echo
ask "Continue?" y || { echo "Nothing was changed."; exit 0; }

# ---------- driftwm ----------
if [ "$SKIP_PACKAGES" = 0 ]; then
  step "driftwm"
  if [ "$have_driftwm" = 1 ]; then
    ok "already installed ($(driftwm --version 2>/dev/null | head -1))"
  elif [ -n "$helper" ]; then
    run "$helper" -S --needed driftwm
    ok "installed"
  else
    note "No AUR helper found, so building it with makepkg."
    run sudo pacman -S --needed --noconfirm base-devel git
    tmp=$(mktemp -d)
    run git clone -q https://aur.archlinux.org/driftwm.git "$tmp/driftwm"
    if [ "$DRY" = 1 ]; then note "would run: makepkg -si in $tmp/driftwm"
    else (cd "$tmp/driftwm" && makepkg -si --noconfirm); fi
    rm -rf "$tmp"
    ok "installed"
  fi

  step "Packages"
  if [ ${#missing[@]} -eq 0 ]; then
    ok "all there"
  else
    run sudo pacman -S --needed "${missing[@]}"
    ok "installed ${missing[*]}"
  fi
fi

# ---------- config ----------
step "Config"
dest="$HOME/.config/driftwm"
if [ -e "$dest" ]; then
  backup="$dest.backup-$(date +%Y%m%d-%H%M%S)"
  run mv "$dest" "$backup"
  ok "old config saved in $backup"
fi
run mkdir -p "$dest"
run cp -r "$SRC/config/driftwm/." "$dest/"
if [ "$DRY" = 0 ]; then
  sed -i "s|@HOME@|$HOME|g" "$dest/config.toml"
  chmod +x "$dest/shell/bin/"* "$dest/shell/sysmon.sh"
fi
ok "installed in $dest"

# colors, icons and window borders for the default Cream theme
if [ "$DRY" = 0 ]; then
  python3 "$dest/shell/bin/theme.py" cream >/dev/null 2>&1 && ok "theme set to Cream" \
    || warn "couldn't set the theme yet. Pick one in Settings once you're logged in."
fi

# ---------- login session ----------
# driftwm or Hyprland, whichever Settings → Windows says. The script in /usr/local/bin only
# hands over to shell/bin/session.sh in your config, so later changes need no root.
step "Login session"
run sudo install -Dm755 "$SRC/session/driftwood-session" /usr/local/bin/driftwood-session
run sudo install -Dm644 "$SRC/session/driftwood.desktop" /usr/local/share/wayland-sessions/driftwood.desktop
ok "added Driftwood to the login screen"

# The island shows notifications. Another notification app that D-Bus can start on demand
# (mako, dunst, swaync) wins the race at login whenever something notifies before the shell
# is up, and then its own boxes show instead of the island's. Keep them from starting.
for unit in mako.service dunst.service swaync.service; do
  if systemctl --user cat "$unit" >/dev/null 2>&1; then
    run systemctl --user mask --now "$unit" 2>/dev/null && ok "$unit won't take over notifications" \
      || warn "couldn't turn off $unit; its boxes may show instead of the island's"
  fi
done

# ---------- wallpaper ----------
step "Wallpaper"
walls="$HOME/Pictures/Wallpapers"
wall="$walls/driftwm-default.png"
run mkdir -p "$walls"
if [ -e "$wall" ]; then
  ok "already there"
elif [ "$DRY" = 1 ]; then
  note "would create $wall"
elif command -v magick >/dev/null; then
  magick -size 1920x1080 -seed 7 plasma:grey30-grey5 -blur 0x40 -colorspace Gray -normalize \
    -evaluate pow 2.2 -evaluate multiply 0.75 -ordered-dither o8x8 \
    +level-colors '#0c0c0a','#fdf5c9' "$wall" && ok "added $wall"
else
  warn "ImageMagick is missing, so there's no starter wallpaper. Add your own pictures to $walls."
fi

# ---------- done ----------
if [ "$DRY" = 1 ]; then printf '\n%sDry run finished. Nothing was changed.%s\n' "$Y" "$N"; exit 0; fi
printf '\n%sAll done.%s\n\n' "$G$B" "$N"
if [ -n "${WAYLAND_DISPLAY:-}" ] && pgrep -x driftwm >/dev/null; then
  echo "You're already in driftwm. Log out, then choose Driftwood on the login screen."
else
  echo "Log out, then choose Driftwood on the login screen."
  echo "No login screen? Run driftwood-session from a TTY."
fi
echo "A short guide opens the first time. Super+/ opens it again later."
[ -n "${backup:-}" ] && echo "Your old config is in $backup if you want anything back."
exit 0
