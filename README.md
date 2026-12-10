# driftwm-dotfiles

A small desktop for [driftwm](https://github.com/malbiruk/driftwm), the Wayland compositor where every window lives on one endless canvas. There are no workspaces. You move the view around the canvas, and a little dock at the top holds your apps, sound, clock, settings and notifications.

The dock is written in [Quickshell](https://quickshell.org) and uses about 100 MB of RAM. The wallpaper picker and the Welcome guide are separate windows that only run while they're open.

## What you get

- A dock that grows into a panel when you click it: running apps with their menus, sound for each device and app, a calendar with the weather, a music player, settings and notifications with Do Not Disturb.
- Apps by number. Super+1 to Super+9 goes to an app wherever its window is on the canvas and centres it. Open apps take the next free number, and Super+Shift+number pins an app to one for good, so Super+1 can also open it.
- A launcher (Super+R): a small card with tabs for apps, open windows, emoji (Super+.) and files. Sums work, and > runs a command.
- A screenshot tool (Super+Shift+S) that freezes the screen first, so a menu or a video frame is still there while you pick it. It takes photos or records video of an area, a window or the whole screen. Its photo tools can also draw on the picture, copy the text in it, read a QR code or pick a colour with a magnifier.
- The shelf (Super+D, or rest the pointer on any screen edge and point at the tab that peeks out): a live map of the whole canvas to fly around, a note that saves itself, and a focus timer that shows in the island while it runs. The top-left screen corner zooms out over everything.
- A wallpaper picker (Super+Shift+W). Each picture can stay as it is, be dithered in cream, teal or your theme's colors, or be redrawn as ASCII art in tiny letters that keep the picture's colors. Any of them can be Live, which makes the picture drift slightly as you move around the canvas.
- Colors from a set of presets, or taken from your wallpaper with matugen.
- Maximize that keeps the gaps and leaves the dock clear (Super+M).
- Two window managers, one desktop. Settings → Windows switches between driftwm's endless canvas and Hyprland's workspaces and tiling. The same dock, panels, launcher and keys come along, and the apps you had open reopen on the other side. The switch takes a few seconds, with no trip back to the login screen.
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

When it's done, log out and pick driftwm-dotfiles on the login screen. Without a login screen, run `driftwm-dotfiles-session` from a TTY. Other desktops you have installed, like Hyprland or GNOME, aren't touched.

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
| Super+R | Launcher: apps, windows, emoji and files (Tab switches), sums, > runs a command |
| Super+. | Emoji picker |
| Super+D | The shelf: canvas map, note, focus timer (or rest the pointer on any screen edge) |
| Super+C | Close the window |
| Super+Tab | Zoom out over everything, each window labelled with its number. Click one to go to it, Super+Tab again to go back |
| Super+W | Zoom out to see the whole canvas |
| Alt+Tab | Switch apps, most recent first. Hold Alt, tap Tab, let go |
| Super+arrow keys | Jump to the nearest window in that direction |
| Super+1 to 9 | Go to the app with that number and centre it. Again for its next window |
| Super+Shift+1 to 9 | Pin the app you're in to that number. Again to unpin |
| Super+M | Fill the screen with gaps, again to undo |
| Super+Shift+W | Wallpaper picker |
| Super+N | Notifications |
| Super+V | Clipboard history |
| Super+B | System: CPU, GPU, memory, disk, Bluetooth (Lock, Restart and Shut down are in Settings, behind the power icon) |
| Super+L | Lock the screen |
| Super+Shift+S | Freeze the screen, then take a photo or record a video. Again to stop recording |
| Super+/ | The Welcome guide |
| Super+Alt+R | Reload the config after editing it |

On Hyprland (Settings → Windows → Hyprland) these change, the rest stay the same:

| Keys | What they do on Hyprland |
|---|---|
| Super+1 to 9 | Go to that workspace. The dots beside the clock show which ones have windows |
| Super+Shift+1 to 9 | Send the window you're in to that workspace |
| Super+arrow keys | Focus the window in that direction |
| Super+Ctrl+arrow keys | Move the window in that direction |
| Super+Shift+arrow keys | Resize the window |
| Super+Ctrl+F | Float the window over the others, again to tile it |
| Super+J | Turn the split the other way |
| Super+M | Fill the screen, again to undo |
| Super+scroll | Next or previous workspace |

Zooming out, Super+Tab and Live wallpapers need driftwm's canvas, so they're driftwm only. On Hyprland the wallpaper stays still. Switching only works in the driftwm-dotfiles session from the login screen: it closes one window manager and the session opens the other. Hyprland's settings live in `~/.config/driftwm/hypr/hyprland.lua`. Your own `~/.config/hypr` isn't used or touched.

With a mouse, drag empty space to move around and scroll over empty space to zoom. Super+left drag moves a window and Super+right drag resizes it. On a trackpad, swipe with three fingers to move and pinch to zoom.

## Wallpapers and colors

Put pictures in `~/Pictures/Wallpapers` and the picker finds them. Videos work as live wallpapers if you install `mpvpaper` from the AUR.

Colors are in Settings, the gear on the right of the dock. Pick a preset, or the sparkle button to take colors from your wallpaper. In that mode you can also switch between dark and light and choose how colorful it gets. ASCII wallpapers have a letter size option in the same panel.

## Changing things

Everything lives in `~/.config/driftwm`:

- `config.toml` is driftwm's own config: keys, gaps, window rules. Every option is described in `/etc/driftwm/config.reference.toml`.
- `shell/` is the dock. `Bar.qml` is the dock itself, `welcome.qml` is the guide and `picker.qml` is the wallpaper picker. The dock reloads by itself when you save a file in it.
- `shell/bin/` holds the helper scripts for themes, wallpapers, screenshots and maximize.

Settings you change in the dock are saved in `shell/settings.json`, and the apps you pin to numbers in `shell/pins.json`.

## Going back

The installer never deletes your old config. To restore it:

```bash
rm -rf ~/.config/driftwm
mv ~/.config/driftwm.backup-<date> ~/.config/driftwm
```

To remove the driftwm-dotfiles login session:

```bash
sudo rm /usr/local/bin/driftwm-dotfiles-session /usr/local/share/wayland-sessions/driftwm-dotfiles.desktop
```

To remove driftwm itself, run `sudo pacman -R driftwm`.

## Credits

[driftwm](https://github.com/malbiruk/driftwm) by malbiruk, [Quickshell](https://quickshell.org), [matugen](https://github.com/InioX/matugen) for the wallpaper colors, and [Lucide](https://lucide.dev) for the icons (ISC license).
