#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '\n[dwmtudor-image] %s\n' "$*"; }
warn() { printf '\n[dwmtudor-image][WARN] %s\n' "$*" >&2; }

# Copy optional system_files into the image root.
if [[ -d /ctx/system_files ]]; then
    cp -a /ctx/system_files/. /
fi

log "Installing build-time dependencies for dwm-tudor"
dnf5 install -y --setopt=install_weak_deps=False \
    gcc make pkgconf-pkg-config \
    libX11-devel libXft-devel libXinerama-devel imlib2-devel \
    libxcb-devel xcb-util-devel freetype-devel fontconfig-devel \
    pam-devel cairo-devel gdk-pixbuf2-devel \
    libXext-devel libXScrnSaver-devel \
    xorg-x11-server-Xorg xorg-x11-xinit \
    xorg-x11-drv-libinput \
    xrandr xsetroot xset xprop

# Bazzite 44 (Fedora 44) replaced SDDM with Plasma Login Manager. dwm is an
# X11-only session, so install SDDM with its X11 greeter back.
log "Installing SDDM (X11 greeter)"
dnf5 install -y --setopt=install_weak_deps=False sddm sddm-x11

log "Installing dwm-tudor runtime components"
# These are core to the upstream configuration and are expected to be available
# in the Bazzite/Fedora repositories (including RPM Fusion where applicable).
# Bazzite ships terra-bluez. Do not install Fedora bluez or
# blueman, which requires the conflicting Fedora bluez package.
dnf5 install -y --setopt=install_weak_deps=False \
    rofi picom dunst feh alacritty polybar \
    papirus-icon-theme pamixer dex-autostart mate-polkit alsa-utils \
    git curl unzip xz xclip \
    thunar gvfs tumbler thunar-archive-plugin \
    xdg-user-dirs xdg-utils xdg-desktop-portal-gtk \
    pipewire pavucontrol gnome-keyring \
    NetworkManager network-manager-applet libnotify rsync \
    xdotool setxkbmap python3-gobject gtk3 \
    xinput dconf qt6ct \
    google-noto-color-emoji-fonts

# A few optional integrations are not essential to the WM session. Keep the
# image buildable if a package is unavailable in a particular Bazzite stream.
install_optional() {
    local package
    for package in "$@"; do
        if ! dnf5 install -y --setopt=install_weak_deps=False "$package"; then
            warn "Optional package '$package' was not available; continuing."
        fi
    done
}
# Tools called by the dwm-tudor scripts and hotkeys (screenshots, volume,
# brightness keys, theme reload, lock-before-sleep).
install_optional flameshot xrdb xrefresh xbacklight \
    pulseaudio-utils wireplumber dbus-tools

# Fedora ships dex-autostart with a different executable name than the upstream
# setup expects. Provide the compatibility command used by dwm-tudor scripts.
if command -v dex-autostart >/dev/null 2>&1 && ! command -v dex >/dev/null 2>&1; then
    ln -s "$(command -v dex-autostart)" /usr/bin/dex
fi
SRC_DIR="$(mktemp -d /tmp/dwm-tudor.XXXXXX)"
cleanup() { rm -rf "$SRC_DIR"; }
trap cleanup EXIT

DWMTUDOR_REPO="${DWMTUDOR_REPO:-https://github.com/tudorioan1/dwm-tudor.git}"
DWMTUDOR_REF="${DWMTUDOR_REF:-main}"
log "Cloning dwm-tudor (${DWMTUDOR_REF})"
git init "$SRC_DIR/repo"
git -C "$SRC_DIR/repo" remote add origin "$DWMTUDOR_REPO"
git -C "$SRC_DIR/repo" fetch --depth 1 origin "$DWMTUDOR_REF"
git -C "$SRC_DIR/repo" checkout --detach FETCH_HEAD
cd "$SRC_DIR/repo"

# Upstream config.mk uses -march=native. That would optimize the binary for the
# GitHub runner CPU rather than the eventual PC. Compile for generic x86-64.
sed -i \
    's/^OPTIMISATIONS =.*/OPTIMISATIONS = -march=x86-64 -mtune=generic -O2/' \
    config.mk

# Remove the updater/installer UI and fix paths before anything is installed.
python3 /ctx/patch-dwm-tudor.py
bash -n scripts/dwm-controlcenter
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' scripts/dwm-controlcenter-ui

log "Building and installing dwm, dwm-lock, X session, configs and scripts"
make clean
make
# Makefile supports staging USER_HOME/CFG_DIR/DATA_DIR. Install defaults into
# /etc/skel so each newly-created user receives the upstream dotfiles.
make install \
    PREFIX=/usr \
    MANPREFIX=/usr/share/man \
    USER_HOME=/etc/skel \
    CFG_DIR=/etc/skel/.config \
    DATA_DIR=/etc/skel/.local/share/dwm-tudor \
    OWNER=root

# The Makefile creates absolute symlinks (e.g. polybar/config.ini) that point
# inside /etc/skel. New users would inherit links into the read-only skeleton,
# so make every such link relative.
while IFS= read -r -d '' link; do
    ln -sfnr "$(readlink "$link")" "$link"
done < <(find /etc/skel -type l -lname '/etc/skel/*' -print0)

# The Fedora installer builds this small helper from a pinned upstream release;
# dwm-tudor uses it for the inactivity/sleep timer.
XPRINTIDLE_VERSION="0.4.0"
XPRINTIDLE_TMP="$(mktemp -d /tmp/xprintidle.XXXXXX)"
if curl -fL --retry 3 \
    "https://github.com/g0hl1n/xprintidle/archive/refs/tags/${XPRINTIDLE_VERSION}.tar.gz" \
    -o "$XPRINTIDLE_TMP/xprintidle.tar.gz" &&
    tar -xzf "$XPRINTIDLE_TMP/xprintidle.tar.gz" -C "$XPRINTIDLE_TMP" --strip-components=1 &&
    cc -O2 -std=c99 -DXPRINTIDLE_VERSION="\"${XPRINTIDLE_VERSION}\"" \
       -o "$XPRINTIDLE_TMP/xprintidle" \
       "$XPRINTIDLE_TMP/xprintidle.c" -lXss -lXext -lX11; then
    install -Dm755 "$XPRINTIDLE_TMP/xprintidle" /usr/bin/xprintidle
else
    warn "Could not build xprintidle; dwm-tudor's auto-sleep feature may be unavailable."
fi
rm -rf "$XPRINTIDLE_TMP"

# System-wide Nerd Fonts, matching the upstream Fedora installer's font set.
FONT_DIR=/usr/share/fonts/dwm-tudor
mkdir -p "$FONT_DIR"
FONT_TMP="$(mktemp -d /tmp/dwm-fonts.XXXXXX)"
fetch_font_zip() {
    local archive="$1"
    if curl -fL --retry 3 \
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${archive}" \
        -o "$FONT_TMP/$archive"; then
        return 0
    fi
    warn "Could not download ${archive}; continuing without that Nerd Font."
    return 1
}

if fetch_font_zip JetBrainsMono.zip; then
    mkdir -p "$FONT_DIR/JetBrainsMonoNerdFont"
    unzip -oq "$FONT_TMP/JetBrainsMono.zip" -d "$FONT_DIR/JetBrainsMonoNerdFont" \
        -x 'LICENSE*' 'README*' || warn "Could not extract JetBrainsMono.zip"
fi
if fetch_font_zip Meslo.zip; then
    mkdir -p "$FONT_DIR/MesloLGSNerdFontMono"
    unzip -oqj "$FONT_TMP/Meslo.zip" '*MesloLGSNerdFontMono-*.ttf' \
        -d "$FONT_DIR/MesloLGSNerdFontMono" || warn "Could not extract Meslo font files"
fi
if fetch_font_zip Iosevka.zip; then
    mkdir -p "$FONT_DIR/IosevkaNerdFont"
    unzip -oqj "$FONT_TMP/Iosevka.zip" '*IosevkaNerdFont*.ttf' \
        -d "$FONT_DIR/IosevkaNerdFont" || warn "Could not extract Iosevka font files"
fi
if [[ -d config/polybar/fonts ]]; then
    cp -a config/polybar/fonts/. "$FONT_DIR/"
fi
rm -rf "$FONT_TMP"
fc-cache -f >/dev/null 2>&1 || true

# Seed the same wallpaper collection the lock screen and wallpaper picker expect.
mkdir -p /etc/skel/Pictures
if [[ ! -d /etc/skel/Pictures/backgrounds/.git ]]; then
    BG_TMP="$(mktemp -d /tmp/dwm-backgrounds.XXXXXX)"
    if git clone --depth 1 https://github.com/tudorioan1/backgrounds.git "$BG_TMP/backgrounds"; then
        rm -rf /etc/skel/Pictures/backgrounds
        cp -a "$BG_TMP/backgrounds" /etc/skel/Pictures/backgrounds
        rm -rf /etc/skel/Pictures/backgrounds/.git
    else
        warn "Could not download wallpapers; add images to ~/Pictures/backgrounds later."
    fi
    rm -rf "$BG_TMP"
fi

# Make SDDM the only display manager. dwm-session and the X session entry are
# installed by the upstream Makefile.
systemctl disable plasmalogin.service 2>/dev/null || true
systemctl enable --force sddm.service
systemctl set-default graphical.target

# Refresh font cache and verify the session entry exists.
fc-cache -f >/dev/null 2>&1 || true
test -x /usr/bin/dwm
test -x /usr/bin/dwm-session
test -f /usr/share/xsessions/dwm.desktop
test -x /usr/bin/Xorg
test -x /usr/bin/xprintidle
test ! -e /usr/bin/dwm-update
test -f /usr/share/applications/thunar.desktop
for font in 'JetBrainsMono Nerd Font' 'Iosevka Nerd Font' 'Material Icons' Feather; do
    fc-list | grep -i "$font" >/dev/null
done
test -x /usr/bin/dwm-lock
grep -qx 'Exec=/usr/bin/dwm-session' /usr/share/xsessions/dwm.desktop
test -x /etc/skel/.local/share/dwm-tudor/scripts/autostart.sh
test -x /etc/skel/.config/polybar/launch.sh
test "$(basename "$(readlink -f /etc/systemd/system/display-manager.service)")" = sddm.service
for bin in alacritty thunar picom rofi polybar dunst feh; do
    command -v "$bin" >/dev/null
done
test -e /etc/skel/.config/polybar/config.ini

log "dwm-tudor image layer is ready"
