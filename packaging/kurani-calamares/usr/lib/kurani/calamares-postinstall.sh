#!/bin/sh
# Kurani (kurani-next) - pos-instalacao do Calamares
# Executado dentro do chroot do sistema instalado (shellprocess, dontChroot:
# false). Remove residuos do live, desliga o autologin e reativa os servicos
# com SysVinit (update-rc.d), sem systemctl.
set -e

export PATH=/usr/sbin:/usr/bin:/sbin:/bin

# --- Residuos do sistema live ---
rm -f /etc/sudoers.d/kurani-live
rm -rf /etc/live
rm -f /etc/apt/sources.list.d/live.list 2>/dev/null || true

# --- SDDM: remove o autologin do live, mantem o tema Breeze ---
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-kurani.conf <<'EOF'
[General]
Numlock=on
EOF
chmod 0644 /etc/sddm.conf.d/10-kurani.conf

# --- Teclado padrao Brasil (abnt2) se o usuario nao trocou ---
if [ -f /etc/default/keyboard ]; then
    sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="br"/' /etc/default/keyboard 2>/dev/null || true
    sed -i 's/^XKBVARIANT=.*/XKBVARIANT=""/' /etc/default/keyboard 2>/dev/null || true
    if command -v setupcon >/dev/null 2>&1; then
        setupcon --force >/dev/null 2>&1 || true
    fi
fi

# --- Servicos SysVinit do sistema instalado ---
for s in network-manager sddm zramswap kurani-bootcheck cron; do
    if [ -x "/etc/init.d/$s" ]; then
        update-rc.d "$s" defaults >/dev/null 2>&1 || true
    fi
done
# O live-config e o live-boot nao existem mais no sistema instalado.
update-rc.d -f live-config remove >/dev/null 2>&1 || true
rm -f /etc/rc*.d/*live-config* /etc/rc*.d/*live-boot* 2>/dev/null || true
rm -f /etc/init.d/live-config /etc/init.d/live-boot 2>/dev/null || true

# O ifupdown nao e necessario (NetworkManager cuida da rede).
update-rc.d -f networking remove >/dev/null 2>&1 || true

# --- Pastas padrao XDG (Documentos, Downloads, Music, Pictures, Videos...) ---
# O xdg-user-dirs-update cria ~/Documents, ~/Downloads etc. como o usuario.
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    for home in /home/*; do
        [ -d "$home" ] || continue
        u="$(basename "$home")"
        id "$u" >/dev/null 2>&1 || continue
        if command -v runuser >/dev/null 2>&1; then
            runuser -u "$u" -- env HOME="$home" xdg-user-dirs-update --force >/dev/null 2>&1 || true
        fi
    done
fi

# --- GRUB: nome Kurani + kernels instalados (atual do backports e LTS) ---
if [ -x /usr/sbin/update-grub ]; then
    /usr/sbin/update-grub >/dev/null 2>&1 || true
fi

exit 0
