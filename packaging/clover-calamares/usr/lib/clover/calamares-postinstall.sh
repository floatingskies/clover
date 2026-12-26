#!/bin/sh
# Clover GNU/Linux - Calamares post-install
# Runs inside the installed system's chroot (shellprocess, dontChroot: false).
# Removes live leftovers, disables live autologin and enables services with
# update-rc.d (SysVinit, without systemctl).
set -e

export PATH=/usr/sbin:/usr/bin:/sbin:/bin

pkg_installed() {
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'
}

# --- Edition ---
EDITION=desktop
[ -r /etc/clover/edition ] && EDITION="$(cat /etc/clover/edition 2>/dev/null || echo desktop)"

# Netinstall: derive the final edition from the packages the user selected.
if [ "$EDITION" = "netinstall" ]; then
    if pkg_installed clover-server; then
        EDITION=server
    elif pkg_installed plasma-desktop || pkg_installed plasma-workspace || pkg_installed kwin-x11; then
        KERNELS="$(ls /boot/vmlinuz-* 2>/dev/null | wc -l)"
        if [ "$KERNELS" -lt 2 ] && pkg_installed libreoffice-writer; then
            EDITION=summit
        else
            EDITION=desktop
        fi
    else
        EDITION=server
    fi
fi

case "$EDITION" in
    server) EDITION_NAME="Clover Server"; EDITION_KIND="Server" ;;
    summit) EDITION_NAME="Clover Summit"; EDITION_KIND="LTS" ;;
    *) EDITION_NAME="Clover GNU/Linux"; EDITION_KIND="Desktop" ;;
esac

# Update the per-edition identity package data, then apply it to os-release,
# lsb-release and /etc/clover/edition.
mkdir -p /etc/clover /usr/lib/clover
cat > /usr/lib/clover/edition <<EOF
EDITION="$EDITION"
EDITION_NAME="$EDITION_NAME"
EDITION_KIND="$EDITION_KIND"
EOF
if [ -x /usr/lib/clover/apply-edition ]; then
    /usr/lib/clover/apply-edition
else
    ver="$(sed -n 's/^VERSION="\(.*\)"$/\1/p' /usr/lib/os-release 2>/dev/null | head -1)"
    [ -n "$ver" ] || ver="26.12"
    for f in /etc/os-release /usr/lib/os-release; do
        [ -f "$f" ] || continue
        sed -i \
            -e "s|^NAME=.*|NAME=\"$EDITION_NAME\"|" \
            -e "s|^PRETTY_NAME=.*|PRETTY_NAME=\"$EDITION_NAME $ver\"|" \
            -e "s|^CLOVER_EDITION=.*|CLOVER_EDITION=\"$EDITION_KIND\"|" "$f"
        grep -q '^CLOVER_EDITION=' "$f" || printf 'CLOVER_EDITION="%s"\n' "$EDITION_KIND" >> "$f"
    done
    if [ -f /etc/lsb-release ]; then
        sed -i \
            -e "s|^DISTRIB_DESCRIPTION=.*|DISTRIB_DESCRIPTION=\"$EDITION_NAME $ver\"|" \
            -e "s|^DISTRIB_ID=.*|DISTRIB_ID=$EDITION_NAME|" /etc/lsb-release
    fi
    printf '%s\n' "$EDITION" > /etc/clover/edition
    chmod 0644 /etc/clover/edition
fi

# --- Live system leftovers ---
rm -f /etc/sudoers.d/clover-live
rm -f /etc/sddm.conf 2>/dev/null || true
rm -rf /etc/live
rm -f /etc/apt/sources.list.d/live.list 2>/dev/null || true

if [ "$EDITION" = "server" ]; then
    # Clover Server: no desktop environment. The installer (Calamares and its
    # minimal X11 stack) is removed from the installed system.
    export DEBIAN_FRONTEND=noninteractive
    apt-get purge -y calamares clover-calamares \
        xinit openbox xserver-xorg-core xserver-xorg-input-libinput \
        xserver-xorg-video-vesa xserver-xorg-video-fbdev \
        xserver-xorg-video-ati xserver-xorg-video-nouveau >/dev/null 2>&1 || true
    apt-get autoremove --purge -y >/dev/null 2>&1 || true
    rm -rf /etc/calamares /usr/share/calamares 2>/dev/null || true
else
    # --- SDDM: X11 Plasma session and no live autologin ---
    mkdir -p /etc/sddm.conf.d
    cat > /etc/sddm.conf.d/10-clover.conf <<'EOF'
[General]
Numlock=on

[Autologin]
Session=plasmax11.desktop
EOF
    chmod 0644 /etc/sddm.conf.d/10-clover.conf
    # Only the Plasma X11 session (kwin-x11) is offered; wayland sessions are
    # disabled so SDDM never starts a black Wayland screen.
    for f in /usr/share/wayland-sessions/*.desktop; do
        [ -e "$f" ] || continue
        mv "$f" "$f.clover-disabled" 2>/dev/null || true
    done
fi

# Keyboard: keep the layout chosen in Calamares. Only set a neutral default
# when no keyboard file exists (universal: US layout, user can change it).
if [ ! -f /etc/default/keyboard ]; then
    cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="us"
XKBVARIANT=""
XKBOPTIONS=""
EOF
fi
if command -v setupcon >/dev/null 2>&1; then
    setupcon --force >/dev/null 2>&1 || true
fi

# --- machine-id valido (elogind/D-Bus nao iniciam com /etc/machine-id vazio) ---
if [ ! -s /etc/machine-id ]; then
    if [ -s /var/lib/dbus/machine-id ]; then
        cp /var/lib/dbus/machine-id /etc/machine-id
    elif command -v dbus-uuidgen >/dev/null 2>&1; then
        dbus-uuidgen --ensure=/etc/machine-id >/dev/null 2>&1 || true
    else
        _mid="$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')"
        [ "${#_mid}" -eq 32 ] && printf '%s\n' "$_mid" > /etc/machine-id
    fi
fi
[ -s /etc/machine-id ] && chmod 0444 /etc/machine-id 2>/dev/null || true
if [ ! -s /var/lib/dbus/machine-id ] && [ -s /etc/machine-id ]; then
    mkdir -p /var/lib/dbus
    cp /etc/machine-id /var/lib/dbus/machine-id 2>/dev/null || true
fi

# --- Services enabled at boot (SysVinit) ---
if [ "$EDITION" = "server" ]; then
    SERVICES="network-manager ssh ufw fail2ban cron rsyslog zramswap clover-bootcheck elogind dbus chrony"
else
    SERVICES="network-manager sddm zramswap clover-bootcheck cron cups elogind dbus chrony"
fi
for s in $SERVICES; do
    if [ -x "/etc/init.d/$s" ]; then
        update-rc.d "$s" defaults >/dev/null 2>&1 || true
    fi
done
# live-config and live-boot do not exist on the installed system.
update-rc.d -f live-config remove >/dev/null 2>&1 || true
rm -f /etc/rc*.d/*live-config* /etc/rc*.d/*live-boot* 2>/dev/null || true
rm -f /etc/init.d/live-config /etc/init.d/live-boot 2>/dev/null || true

# ifupdown is not needed (NetworkManager manages the network).
update-rc.d -f networking remove >/dev/null 2>&1 || true

# --- Marker of installed system (hides installer on desktop/Control Center) ---
mkdir -p /etc/clover
date -Is > /etc/clover/installed 2>/dev/null || echo "installed" > /etc/clover/installed
# The installer disappears for good on the installed system: Calamares and
# clover-install (binary, menu, skel shortcut and every user's Desktop).
# clover-desktop-sync also hides the menu entry with Hidden=true in case a
# package upgrade restores the .desktop.
rm -f /usr/local/bin/clover-install
rm -f /usr/share/applications/clover-install.desktop
rm -f /etc/skel/Desktop/clover-install.desktop
for home in /home/*; do
    [ -d "$home" ] || continue
    rm -f "$home/Desktop/clover-install.desktop" 2>/dev/null || true
    rm -f "$home/Área de Trabalho/clover-install.desktop" 2>/dev/null || true
done

# --- Locale: keep the one chosen in Calamares; neutral English default if empty ---
if [ ! -s /etc/default/locale ] || ! grep -q '^LANG=' /etc/default/locale 2>/dev/null; then
    cat > /etc/default/locale <<'EOF'
LANG=en_US.UTF-8
LANGUAGE=en_US
EOF
    chmod 0644 /etc/default/locale
fi

# --- Standard XDG folders, Konsole profile, typography and dynamic icons ---
for home in /home/*; do
    [ -d "$home" ] || continue
    u="$(basename "$home")"
    id "$u" >/dev/null 2>&1 || continue
    if command -v runuser >/dev/null 2>&1; then
        runuser -u "$u" -- env HOME="$home" xdg-user-dirs-update --force >/dev/null 2>&1 || true
        if [ -x /usr/local/bin/clover-desktop-sync ]; then
            runuser -u "$u" -- env HOME="$home" /usr/local/bin/clover-desktop-sync >/dev/null 2>&1 || true
        fi
    fi
done

# --- GRUB: Clover name + installed kernels ---
if [ -x /usr/sbin/update-grub ]; then
    /usr/sbin/update-grub >/dev/null 2>&1 || true
fi

rm -f /var/tmp/clover-postinstall.sh 2>/dev/null || true
exit 0
