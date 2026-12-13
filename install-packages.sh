#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
    echo "Run as your normal user (not with sudo); sudo will be prompted when needed." >&2
    exit 1
fi

echo "==> Installing Hyprland & ecosystem packages via ppa:cppiber/hyprland..."
sudo add-apt-repository -y ppa:cppiber/hyprland
sudo apt-get update
sudo apt-get install -y \
    hyprland \
    xdg-desktop-portal-hyprland \
    hyprpaper \
    hyprlock \
    hypridle \
    hyprlauncher \
    hyprpolkitagent \
    hyprshutdown \
    hyprpicker \
    waybar \
    mako-notifier \
    slurp \
    grim \
    wl-clipboard \
    pavucontrol \
    playerctl \
    brightnessctl \
    qt6-wayland \
    jq \
    btop

echo "==> Installing Quickshell 0.3.2 AppImage into ~/.local/bin..."
mkdir -p "$HOME/.local/bin"
curl -fL "https://github.com/pkgforge-dev/Quickshell-AppImage/releases/download/0.3.2-1%402026-12-02_1796197413/quickshell-0.3.2-1-anylinux-x86_64.AppImage" \
    -o "$HOME/.local/bin/quickshell"
chmod +x "$HOME/.local/bin/quickshell"
ln -sf "$HOME/.local/bin/quickshell" "$HOME/.local/bin/qs"

echo "==> Installing Fastfetch 2.72.0 into ~/.local/bin..."
tmpd="$(mktemp -d)"
curl -fL "https://github.com/fastfetch-cli/fastfetch/releases/download/2.72.0/fastfetch-linux-amd64.tar.gz" -o "$tmpd/ff.tar.gz"
tar -xzf "$tmpd/ff.tar.gz" -C "$tmpd"
mkdir -p "$HOME/.local/share/fastfetch"
cp "$tmpd/fastfetch-linux-amd64/usr/bin/fastfetch" "$HOME/.local/bin/fastfetch"
cp -r "$tmpd/fastfetch-linux-amd64/usr/share/fastfetch/"* "$HOME/.local/share/fastfetch/"
chmod +x "$HOME/.local/bin/fastfetch"
rm -rf "$tmpd"

echo
echo "Packages installed! Now run ./install.sh to link dotfiles."
