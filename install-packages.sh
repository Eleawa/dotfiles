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
    hyprsunset \
    papirus-icon-theme \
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

echo "==> Applying grey folders to Papirus-Dark..."
curl -fsSL "https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders" | sudo sh -s -- -C grey --theme Papirus-Dark || true

echo "==> Installing Bibata-Modern-Classic (XCursor + native Hyprcursor) into ~/.local/share/icons..."
mkdir -p "$HOME/.local/share/icons" "$HOME/.icons/default"
tmpb="$(mktemp -d)"
curl -fL "https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic.tar.xz" -o "$tmpb/bibata.tar.xz"
tar -xf "$tmpb/bibata.tar.xz" -C "$HOME/.local/share/icons/"
curl -fL "https://github.com/rtgiskard/bibata_cursor/releases/download/v1.1.0/Bibata-Modern-Classic.hypr.tar.zst" -o "$tmpb/bibata.hypr.tar.zst"
tar --zstd -xf "$tmpb/bibata.hypr.tar.zst" -C "$tmpb"
cp "$tmpb/Bibata-Modern-Classic/manifest.hl" "$HOME/.local/share/icons/Bibata-Modern-Classic/"
cp -r "$tmpb/Bibata-Modern-Classic/hyprcursors" "$HOME/.local/share/icons/Bibata-Modern-Classic/"
rm -rf "$tmpb"
ln -sfn "$HOME/.local/share/icons/Bibata-Modern-Classic" "$HOME/.icons/Bibata-Modern-Classic"
printf '[Icon Theme]\nName=Default\nComment=Default Cursor Theme\nInherits=Bibata-Modern-Classic\n' > "$HOME/.icons/default/index.theme"

echo "==> Installing Serious Shanns Nerd Font v6.0.0 into ~/.local/share/fonts..."
mkdir -p "$HOME/.local/share/fonts/SeriousShannsNF"
for f in SeriousShannsNerdFont-Regular.otf SeriousShannsNerdFont-Italic.otf SeriousShannsNerdFont-Bold.otf SeriousShannsNerdFont-BoldItalic.otf SeriousShannsNerdFont-Light.otf SeriousShannsNerdFont-LightItalic.otf; do
    curl -fsSL "https://github.com/kaBeech/serious-shanns/releases/download/v6.0.0/$f" -o "$HOME/.local/share/fonts/SeriousShannsNF/$f"
done
fc-cache -f "$HOME/.local/share/fonts"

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
