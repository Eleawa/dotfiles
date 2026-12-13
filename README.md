# dotfiles

Minimalist `#1e1e1e` monochrome gray & off-white **Hyprland 0.57+ (Lua)** desktop configuration for Ubuntu 24.04 LTS (NVIDIA Wayland).

## Stack

| Component | Tool | Config |
| :--- | :--- | :--- |
| Compositor | Hyprland 0.57+ (Lua) | `config/hypr/hyprland.lua` |
| Status Bar & Overlays | Quickshell 0.3.2 (QML) | `config/quickshell/` |
| Shell Prompt | Starship | `config/starship.toml` |
| Wallpaper | Hyprpaper 0.8+ | `config/hypr/hyprpaper.conf` |
| Lock / Idle | Hyprlock & Hypridle | `config/hypr/hyprlock.conf`, `hypridle.conf` |
| Notifications | Mako | `config/mako/config` |
| Terminal | Ghostty | `config/ghostty/` |
| System Info | Fastfetch & btop | `config/fastfetch/`, `config/btop/` |
| Alt Bar (optional) | Waybar | `config/waybar/` |

## Highlights

- **Native Hyprland 0.57 Lua config** with NVIDIA Wayland env vars, smooth spring/slide animations, sharp `0px` window corners, off-white `#e4e4e7` active borders, `us,ara` (`Alt+Shift`) keyboard switching, and auto-floating Picture-in-Picture.
- **Custom Quickshell shell** — top bar with native system tray & live `US`/`AR` IPC layout indicator, Spotlight-style app launcher (`Super + Space` with fuzzy apps, `=math`, `>run`), native Power Menu (`Super + Esc` / `⏻`), monochrome Volume OSD, and click-to-open Calendar & live CPU/RAM/RTX 3060 System popouts.
- **Minimal monochrome Starship prompt & Fastfetch card** (`coffee.txt`) matching the `#161616` / `#1e1e1e` palette.
- **GNOME / i3 safe:** Hyprland user services include `ConditionEnvironment=XDG_CURRENT_DESKTOP=Hyprland` drop-ins so they don't launch in other desktop sessions.

## Keybindings

| Shortcut | Action |
| :--- | :--- |
| `Super + Q` / `Super + Return` | Terminal (`ghostty`) |
| `Super + Space` / `Super + R` | Quickshell App Launcher (`=math`, `>run`) |
| `Super + C` | Close window |
| `Super + E` / `Super + B` | Files (`nautilus`) / Browser (`brave-origin`) |
| `Super + Shift + M` | Floating `btop` system monitor |
| `Super + F` / `Super + M` / `Super + V` | Fullscreen / Maximize / Float |
| `Super + Arrows` / `Shift` / `Ctrl` | Focus / Swap / Resize |
| `Super + 1..0` / `Shift + 1..0` | Switch / Move workspace |
| `Super + S` / `Shift + S` | Toggle / Move to scratchpad |
| `Print` / `Shift + Print` | Region screenshot / Full screenshot |
| `Super + L` / `Super + Esc` | Lock screen / Power menu |
| `Alt + Shift` | Toggle US / Arabic keyboard layout |

## Install

```bash
git clone git@github.com:Eleawa/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install-packages.sh   # Ubuntu 24.04 packages + Quickshell + Fastfetch
./install.sh            # Symlink all configs & wallpapers
```
