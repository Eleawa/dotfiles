#!/usr/bin/env bash
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

link_path() {
    local src="$1"
    local dst="$2"

    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        echo "  [ok] $dst"
        return
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        mv "$dst" "${dst}.bak.$(date +%Y%m%d%H%M%S)"
        echo "  [backup] moved existing $dst"
    fi
    ln -s "$src" "$dst"
    echo "  [link] $dst -> $src"
}

echo "==> Linking configuration directories..."
for dir in hypr quickshell mako fastfetch waybar; do
    link_path "$DOT/config/$dir" "$HOME/.config/$dir"
done

echo "==> Linking Ghostty, btop, and GTK configs..."
for f in config config.ghostty; do
    link_path "$DOT/config/ghostty/$f" "$HOME/.config/ghostty/$f"
done

link_path "$DOT/config/btop/btop.conf" "$HOME/.config/btop/btop.conf"
for theme in "$DOT/config/btop/themes/"*.theme; do
    [[ -f "$theme" ]] || continue
    link_path "$theme" "$HOME/.config/btop/themes/$(basename "$theme")"
done

link_path "$DOT/config/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
link_path "$DOT/config/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
link_path "$DOT/config/starship.toml" "$HOME/.config/starship.toml"

echo "==> Linking systemd user units..."
link_path "$DOT/config/systemd/user/quickshell.service" "$HOME/.config/systemd/user/quickshell.service"
for u in waybar mako hyprpaper hypridle hyprpolkitagent; do
    link_path "$DOT/config/systemd/user/${u}.service.d/hyprland-only.conf" \
              "$HOME/.config/systemd/user/${u}.service.d/hyprland-only.conf"
done

echo "==> Installing wallpapers..."
mkdir -p "$HOME/Pictures/wallpapers"
for w in "$DOT/wallpapers/"*; do
    [[ -f "$w" ]] || continue
    cp -n "$w" "$HOME/Pictures/wallpapers/$(basename "$w")"
done

echo "==> Reloading user systemd services..."
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user mask waybar.service 2>/dev/null || true
systemctl --user enable quickshell.service 2>/dev/null || true

echo
echo "Done! All dotfiles are linked."
