#!/bin/sh
# Clover GNU/Linux - Calamares post-install
# Runs inside the installed system's chroot (shellprocess, dontChroot: false).
# Removes live leftovers, disables live autologin and enables services with
# update-rc.d (works with SysVinit, OpenRC and runit on Devuan).
set -e

export PATH=/usr/sbin:/usr/bin:/sbin:/bin

# --- Live system leftovers ---
rm -f /etc/sudoers.d/clover-live
rm -rf /etc/live
rm -f /etc/apt/sources.list.d/live.list 2>/dev/null || true

# --- SDDM: remove live autologin, keep Breeze theme ---
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-clover.conf <<'EOF'
[General]
Numlock=on
EOF
chmod 0644 /etc/sddm.conf.d/10-clover.conf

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

# --- Services enabled at boot ---
for s in network-manager sddm zramswap clover-bootcheck cron; do
    if [ -x "/etc/init.d/$s" ]; then
        update-rc.d "$s" defaults >/dev/null 2>&1 || true
    fi
done
update-rc.d -f live-config remove >/dev/null 2>&1 || true
rm -f /etc/rc*.d/*live-config* /etc/rc*.d/*live-boot* 2>/dev/null || true
rm -f /etc/init.d/live-config /etc/init.d/live-boot 2>/dev/null || true
update-rc.d -f networking remove >/dev/null 2>&1 || true

# --- Marker of installed system (hides installer on desktop/Control Center) ---
mkdir -p /etc/clover
date -Is > /etc/clover/installed 2>/dev/null || echo "installed" > /etc/clover/installed

# --- Locale: keep the one chosen in Calamares; neutral English default if empty ---
if [ ! -s /etc/default/locale ] || ! grep -q '^LANG=' /etc/default/locale 2>/dev/null; then
    cat > /etc/default/locale <<'EOF'
LANG=en_US.UTF-8
LANGUAGE=en_US
EOF
    chmod 0644 /etc/default/locale
fi

# --- Standard XDG folders and dynamic desktop icons (as the user) ---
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

exit 0
