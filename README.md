# driftwm-dotfiles

A small desktop for [driftwm](https://github.com/malbiruk/driftwm), the Wayland compositor where every window lives on one endless canvas. There are no workspaces. You move the view around the canvas, and a little dock at the top holds your apps, sound, clock, settings and notifications.

The dock is written in [Quickshell](https://quickshell.org) and uses about 100 MB of RAM. The wallpaper picker and the Welcome guide are separate windows that only run while they're open.

## What you get

- A dock that grows into a panel when you click it: running apps with their menus, sound for each device and app, a calendar with the weather, a music player, settings and notifications with Do Not Disturb.
- Nine spots on the canvas, one screen apart, that you jump between with Super+1 to Super+9.
- A wallpaper picker (Super+Shift+W). Each picture can stay as it is, be dithered in cream or teal, or be redrawn as ASCII art in tiny letters that keep the picture's colors.
- Colors from a set of presets, or taken from your wallpaper with matugen.
- Maximize that keeps the gaps and leaves the dock clear (Super+M).
- A Welcome guide that opens on your first login and lists every key. Super+/ opens it again.

## Install

You need Arch Linux or an Arch-based distro (CachyOS, EndeavourOS, Manjaro and so on). Run this in a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/lvyrize/driftwm-dotfiles/main/install.sh | bash
```

It downloads the repo to `~/.local/share/driftwm-dotfiles` and runs the installer from there. If you'd rather read the script first, clone the repo and run it yourself:

```bash
git clone https://github.com/lvyrize/driftwm-dotfiles.git
cd driftwm-dotfiles
./install.sh
```

The installer shows what it's going to do and asks once before it starts. Then it:

1. installs driftwm from the AUR if you don't have it, with paru or yay if you have one, or with makepkg if you don't;
2. installs the packages the shell needs with pacman;
3. moves your current `~/.config/driftwm` to a dated backup folder and puts the new config in its place;
4. adds a starter wallpaper to `~/Pictures/Wallpapers`.

When it's done, log out and pick driftwm on the login screen. Without a login screen, run `driftwm-session` from a TTY. Other desktops you have installed, like Hyprland or GNOME, aren't touched.

| Option | What it does |
|---|---|
| `--yes` | Answers yes to everything |
| `--no-packages` | Only installs the config, for when you've installed the packages yourself |
| `--dry-run` | Shows what would happen without changing anything |

On a distro that isn't Arch-based, install driftwm and Quickshell yourself, plus the packages listed at the top of `install.sh`, then run `./install.sh --no-packages`.

## Keys

Super is the Windows key. These are the ones you'll use most. The Welcome guide (Super+/) has the full list, and all of them are in `~/.config/driftwm/config.toml`.

| Keys | What they do |
|---|---|
| Super+Q | Terminal |
| Super+R | Launcher: apps, open windows, sums, Lock and Shut down |
| Super+C | Close the window |
| Super+Tab | See every window, then click one to fly to it |
| Alt+Tab | Next window, Alt+Shift+Tab goes back |
| Super+arrow keys | Jump to the nearest window in that direction |
| Super+1 to 9 | Go to a spot and centre its app. Again to switch between apps there |
| Super+Shift+1 to 9 | Put the window at a spot. That app opens there from now on |
| Super+M | Fill the screen with gaps, again to undo |
| Super+Shift+W | Wallpaper picker |
| Super+N | Notifications |
| Super+V | Clipboard history |
| Super+B | System: CPU, memory, Bluetooth, power |
| Super+L | Lock the screen |
| Super+Shift+S | Screenshot an area: copied, saved, with Edit in the dock |
| Super+/ | The Welcome guide |
| Super+Alt+R | Reload the config after editing it |

With a mouse, drag empty space to move around and scroll over empty space to zoom. Super+left drag moves a window and Super+right drag resizes it. On a trackpad, swipe with three fingers to move and pinch to zoom.

## Wallpapers and colors

Put pictures in `~/Pictures/Wallpapers` and the picker finds them. Videos work as live wallpapers if you install `mpvpaper` from the AUR.

Colors are in Settings, the gear on the right of the dock. Pick a preset, or the sparkle button to take colors from your wallpaper. In that mode you can also switch between dark and light and choose how colorful it gets. ASCII wallpapers have a letter size option in the same panel.

## Changing things

Everything lives in `~/.config/driftwm`:

- `config.toml` is driftwm's own config: keys, gaps, spots, window rules. Every option is described in `/etc/driftwm/config.reference.toml`.
- `shell/` is the dock. `Bar.qml` is the dock itself, `welcome.qml` is the guide and `picker.qml` is the wallpaper picker. The dock reloads by itself when you save a file in it.
- `shell/bin/` holds the helper scripts for themes, wallpapers, maximize and spots.

Settings you change in the dock are saved in `shell/settings.json`.

## Going back

The installer never deletes your old config. To restore it:

```bash
rm -rf ~/.config/driftwm
mv ~/.config/driftwm.backup-<date> ~/.config/driftwm
```

To remove driftwm itself, run `sudo pacman -R driftwm`.

## Credits

[driftwm](https://github.com/malbiruk/driftwm) by malbiruk, [Quickshell](https://quickshell.org), [matugen](https://github.com/InioX/matugen) for the wallpaper colors, and [Lucide](https://lucide.dev) for the icons (ISC license).
