#!/usr/bin/env bash
# Clover (clover) - 02-chroot-setup.sh
# ---------------------------------------------------------------------------
# Entra no chroot e:
#   - monta /proc, /sys, /dev, /dev/pts e /run
#   - instala os pacotes da lista enxuta (--no-install-recommends), SEM systemd
#     (extras como LibreOffice Fresh, GIMP e toolchain ficam no metapacote
#     clover-extras do repositório APT; o ISO padrão fica em ~1 GB)
#   - constrói e instala via dpkg os pacotes locais clover-base-config e clover-magic
#   - confirma que o init é o SysVinit (sysvinit-core) e que não há systemd
#   - configura locales (apenas pt_BR.UTF-8 e en_US.UTF-8)
#   - habilita serviços com update-rc.d (sddm, network-manager, zramswap, live-config)
#   - limpa caches, docs, man e locales extras para reduzir a ISO
#   - desmonta tudo ao final (inclusive em caso de erro)
# ---------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

WORK_DIR="${CLOVER_WORK:-/tmp/clover-build}"
CHROOT_DIR="$WORK_DIR/chroot"

log() { printf '\033[1;34m[clover]\033[0m %s\n' "$*"; }
die() { echo "ERRO: $*" >&2; exit 1; }

if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: execute como root (sudo $0)." >&2
    exit 1
fi
[ -d "$CHROOT_DIR" ] || die "chroot não existe. Rode 01-debootstrap.sh antes."

# --- Monta sistemas virtuais com desmontagem garantida ---
MOUNTED=()
cleanup() {
    set +e
    # Ordem inversa: /dev/pts antes de /dev, /run por último (evita "target is busy").
    local i
    for (( i=${#MOUNTED[@]}-1; i>=0; i-- )); do
        d="${MOUNTED[$i]}"
        if mountpoint -q "$d"; then
            umount "$d" 2>/dev/null || umount -l "$d" 2>/dev/null || true
        fi
    done
}
trap cleanup EXIT

mount_chroot() {
    mkdir -p "$CHROOT_DIR/proc" "$CHROOT_DIR/sys" "$CHROOT_DIR/dev/pts" "$CHROOT_DIR/run"
    mount -t proc  proc  "$CHROOT_DIR/proc";       MOUNTED+=("$CHROOT_DIR/proc")
    mount -t sysfs sys   "$CHROOT_DIR/sys";        MOUNTED+=("$CHROOT_DIR/sys")
    mount --bind   /dev  "$CHROOT_DIR/dev";        MOUNTED+=("$CHROOT_DIR/dev")
    mount --bind   /dev/pts "$CHROOT_DIR/dev/pts"; MOUNTED+=("$CHROOT_DIR/dev/pts")
    mount --bind   /run  "$CHROOT_DIR/run";        MOUNTED+=("$CHROOT_DIR/run")
}

log "Montando sistemas virtuais no chroot..."
mount_chroot

cp /etc/resolv.conf "$CHROOT_DIR/etc/resolv.conf" 2>/dev/null || true

# Evita perguntas do debconf durante a instalação.
export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C

in_chroot() {
    chroot "$CHROOT_DIR" env DEBIAN_FRONTEND=noninteractive HOME=/root "$@"
}

# --- Atualiza índices do APT ---
log "Atualizando índices do APT..."
in_chroot apt-get update

# --- Pacotes base necessários antes do resto ---
log "Instalando pacotes base (locales, sudo, ca-certificates)..."
in_chroot apt-get install -y --no-install-recommends \
    locales sudo ca-certificates apt-utils kmod bc

# --- Instala a lista enxuta de pacotes ---
# Lê config/packages.list direto do repositório (comentários e linhas vazias ignorados).
mapfile -t PACKAGES < <(grep -vE '^\s*(#|$)' "$REPO_ROOT/config/packages.list" | sed 's/#.*//' | awk '{$1=$1};1')
log "Instalando ${#PACKAGES[@]} pacotes com --no-install-recommends..."
in_chroot apt-get install -y --no-install-recommends "${PACKAGES[@]}"

# Extras (LibreOffice Fresh, GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio,
# git/build-essential/cmake/gdb/python3-pip/venv): NÃO entram no ISO padrão.
# Ficam no metapacote clover-extras do repositório APT (ou na Central Clover).

# --- Kernel ATUAL via backports, mantendo o kernel LTS da base (6.12) ---
# A lista acima já instalou o linux-image-amd64 LTS (main, 6.12.x). Agora o
# metapacote sobe para a série mais nova do excalibur-backports (ex.: 7.x);
# o pacote linux-image-6.12.x continua instalado como opção LTS no GRUB.
log "Instalando kernel atual do backports (mantendo o kernel LTS da base)..."
in_chroot apt-get install -y --no-install-recommends -t excalibur-backports \
    linux-image-amd64 linux-headers-amd64 \
    || die "Falha ao instalar o kernel do backports."
KERNELS="$(find "$CHROOT_DIR/boot" -maxdepth 1 -type f -name 'vmlinuz-*' 2>/dev/null | wc -l)"
log "Kernels no /boot: $(find "$CHROOT_DIR/boot" -maxdepth 1 -type f -name 'vmlinuz-*' -printf '%f ' 2>/dev/null)"
[ "$KERNELS" -ge 2 ] || die "Esperados 2 kernels (atual do backports + LTS da base), encontrei $KERNELS."

# --- Pacotes locais do Clover (.deb construídos a partir de packaging/) ---
# Nenhuma customização é copiada "na mão" para dentro do chroot: branding,
# sysctl, zram, skel, atalhos e as ferramentas da Central Clover pertencem a
# pacotes registrados no dpkg (clover-base-config e clover-magic).
log "Construindo os pacotes locais do Clover (.deb)..."
bash "$SCRIPT_DIR/make-local-pkgs.sh" "$WORK_DIR/pkgs"
rm -f "$CHROOT_DIR"/tmp/clover-*.deb "$CHROOT_DIR"/tmp/yogurt_*.deb
cp "$WORK_DIR"/pkgs/clover-*.deb "$WORK_DIR"/pkgs/yogurt_*.deb "$CHROOT_DIR/tmp/"

log "Instalando clover-base-config, clover-magic, clover-calamares e yogurt via dpkg -i..."
# --force-confnew: /etc/issue, /etc/issue.net, /etc/motd e /etc/lsb-release
# são conffiles do base-files desviados no preinst (dpkg os vê como "apagados
# por um script"); sem isso o dpkg abre prompt interativo e o dpkg -i falha.
# Com a opção, a versão nova do Clover é usada sem perguntar.
# O glob precisa ser expandido DENTRO do chroot (no host os .deb estão em $WORK_DIR/pkgs).
in_chroot sh -c 'dpkg --force-confnew -i /tmp/clover-archive-keyring_*.deb /tmp/clover-repo_*.deb /tmp/clover-base-config_*.deb /tmp/clover-magic_*.deb /tmp/clover-calamares_*.deb /tmp/yogurt_*.deb' \
    || die "Falha ao instalar os pacotes locais do Clover (dpkg -i)."
# dpkg sem apt: garante que dependências declaradas não ficaram pendentes.
in_chroot dpkg --audit | grep -q . && die "dpkg --audit reportou problemas após os pacotes locais." || true
# O hook do initramfs do clover-base-config inclui modulos de MacBooks
# (teclado/touchpad/backlight) e GPUs Intel/AMD/NVIDIA; regenera todos os initrds.
log "Atualizando initramfs (modulos MacBook e GPUs antigas)..."
in_chroot update-initramfs -u -k all >/dev/null 2>&1 \
    || die "Falha ao atualizar o initramfs com o hook de hardware do Clover."
for p in clover-archive-keyring clover-repo clover-base-config clover-magic clover-calamares yogurt; do
    in_chroot dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "install ok installed" \
        || die "Pacote local $p não ficou instalado corretamente."
done
# Catalogo AppStream da Loja (Discover): o Devuan nao publica os dados DEP-11.
log "Baixando o catalogo AppStream da Loja (Discover)..."
in_chroot /usr/local/bin/clover-store-catalog >/dev/null 2>&1 \
    || log "AVISO: catalogo da Loja nao baixado agora (o clover-store-catalog tenta de novo depois)."
rm -f "$CHROOT_DIR"/tmp/clover-*.deb "$CHROOT_DIR"/tmp/yogurt_*.deb

# --- Repositorio APT do Clover pre-instalado no ISO e no sistema instalado ---
log "Validando o repositorio APT do Clover (lista + chave assinada)..."
[ -s "$CHROOT_DIR/etc/apt/sources.list.d/clover.list" ] \
    || die "Repositorio do Clover ausente (/etc/apt/sources.list.d/clover.list) no ISO."
[ -s "$CHROOT_DIR/usr/share/keyrings/clover-archive-keyring.gpg" ] \
    || die "Chave do repositorio do Clover ausente no ISO."
grep -q 'signed-by=/usr/share/keyrings/clover-archive-keyring.gpg' "$CHROOT_DIR/etc/apt/sources.list.d/clover.list" \
    || die "clover.list sem signed-by da chave do Clover."
grep -q 'floatingskies.github.io/clover/debian' "$CHROOT_DIR/etc/apt/sources.list.d/clover.list" \
    || die "clover.list sem a URL do repositorio oficial."
[ -s "$CHROOT_DIR/etc/apt/preferences.d/99-clover-repo" ] \
    || die "Pinning do repositorio do Clover ausente no ISO."
log "Repositorio do Clover pre-instalado: /etc/apt/sources.list.d/clover.list + chave + pin 600."

# --- Confirma a ausência de systemd e a presença do SysVinit ---
log "Verificando init: SysVinit presente, systemd ausente..."
if in_chroot dpkg-query -W -f='${Status}\n' systemd 2>/dev/null | grep -q "install ok installed"; then
    die "O pacote systemd foi instalado! Algo puxou systemd como dependência. Abortando."
fi
in_chroot dpkg-query -W -f='${Status}\n' sysvinit-core 2>/dev/null | grep -q "install ok installed" \
    || die "sysvinit-core NÃO está instalado! O Clover precisa do SysVinit."
in_chroot dpkg-query -W -f='${Status}\n' live-config-sysvinit 2>/dev/null | grep -q "install ok installed" \
    || die "live-config-sysvinit NÃO está instalado!"
log "Init confirmado: $(in_chroot dpkg-query -W -f='${Package} ${Version}' sysvinit-core)"

# --- Locales: en_US.UTF-8 default, pt_BR.UTF-8 available (universal) ---
log "Configuring locales (en_US.UTF-8 default, pt_BR.UTF-8 available)..."
cat > "$CHROOT_DIR/etc/locale.gen" <<'EOF'
pt_BR.UTF-8 UTF-8
en_US.UTF-8 UTF-8
EOF
in_chroot locale-gen
cat > "$CHROOT_DIR/etc/default/locale" <<'EOF'
LANG=en_US.UTF-8
LANGUAGE=en_US
EOF
# Universal keyboard default (US). The user changes it in Calamares or Settings.
if [ -f "$CHROOT_DIR/etc/default/keyboard" ]; then
    sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="us"/' "$CHROOT_DIR/etc/default/keyboard" || true
    sed -i 's/^XKBVARIANT=.*/XKBVARIANT=""/' "$CHROOT_DIR/etc/default/keyboard" || true
fi

# --- Serviços (SysVinit: update-rc.d, sem systemctl) ---
log "Habilitando serviços com update-rc.d (sddm, network-manager, zramswap, live-config)..."
in_chroot update-rc.d network-manager defaults || true
in_chroot update-rc.d sddm defaults || true
in_chroot update-rc.d zramswap defaults || true
in_chroot update-rc.d clover-bootcheck defaults || true
in_chroot update-rc.d live-config defaults || true
in_chroot update-rc.d cron defaults || true
in_chroot update-rc.d cups defaults || true
in_chroot update-rc.d elogind defaults || true
in_chroot update-rc.d dbus defaults || true
# No sistema live, o network-manager cuida da rede; o ifupdown não é necessário.
in_chroot update-rc.d -f networking remove 2>/dev/null || true

# --- Init padrão: SysVinit (o clover-init permite escolher runit depois) ---
printf '# Clover GNU/Linux - init selecionado nesta ISO/sistema\nINIT=sysvinit\n' \
    > "$CHROOT_DIR/etc/clover-init.conf"

# --- Remover qualquer resquício de telemetria / pacotes proibidos ---
log "Garantindo ausência de snap/flatpak pré-instalados..."
in_chroot apt-get purge -y snapd flatpak 2>/dev/null || true

# --- Limpeza rigorosa para reduzir a ISO ---
log "Limpando caches, documentação, man pages e locales extras..."
in_chroot apt-get autoremove --purge -y
in_chroot apt-get clean

# Caches e listas do APT.
rm -rf "$CHROOT_DIR"/var/cache/apt/* \
       "$CHROOT_DIR"/var/cache/apt/archives/partial/* \
       "$CHROOT_DIR"/var/lib/apt/lists/* \
       "$CHROOT_DIR"/var/lib/apt/lists/partial/* \
       "$CHROOT_DIR"/var/cache/debconf/*-old \
       "$CHROOT_DIR"/var/cache/ldconfig/aux-cache \
       "$CHROOT_DIR"/var/cache/fontconfig/* \
       "$CHROOT_DIR"/var/tmp/* \
       "$CHROOT_DIR"/tmp/* \
       "$CHROOT_DIR"/root/.bash_history \
       "$CHROOT_DIR"/home/*/.bash_history 2>/dev/null || true

# Documentação: remove tudo, mantém apenas copyright dos pacotes.
if [ -d "$CHROOT_DIR/usr/share/doc" ]; then
    # Mantém apenas o arquivo copyright de cada pacote (sem {} aninhado no find).
    while IFS= read -r docdir; do
        find "$docdir" -mindepth 1 -maxdepth 1 ! -name copyright -exec rm -rf {} +
    done < <(find "$CHROOT_DIR/usr/share/doc" -mindepth 1 -maxdepth 1 -type d)
fi

# Man pages e info.
rm -rf "$CHROOT_DIR"/usr/share/man/* \
       "$CHROOT_DIR"/usr/share/info/* \
       "$CHROOT_DIR"/usr/share/groff/* \
       "$CHROOT_DIR"/usr/share/lintian/* \
       "$CHROOT_DIR"/usr/share/bash-completion/completions 2>/dev/null || true

# Locales de mensagens: mantém apenas pt_BR, en_US e o container "en"/"C".
if [ -d "$CHROOT_DIR/usr/share/locale" ]; then
    find "$CHROOT_DIR/usr/share/locale" -mindepth 1 -maxdepth 1 -type d \
        ! -name 'pt_BR' ! -name 'pt' ! -name 'en' ! -name 'en_US' ! -name 'C' \
        -exec rm -rf {} +
fi

# Limpa logs e arquivos específicos da máquina de build.
find "$CHROOT_DIR/var/log" -type f -exec truncate -s 0 {} + 2>/dev/null || true
rm -f "$CHROOT_DIR/etc/machine-id" \
      "$CHROOT_DIR/var/lib/dbus/machine-id" \
      "$CHROOT_DIR/etc/ssh/ssh_host_"* \
      "$CHROOT_DIR/etc/resolv.conf" \
      "$CHROOT_DIR/tmp/clover-packages.list" 2>/dev/null || true
: > "$CHROOT_DIR/etc/machine-id"

# Garante que o usuário live não fica com histórico ou cache.
rm -rf "$CHROOT_DIR"/root/.cache "$CHROOT_DIR"/root/.local/share/* 2>/dev/null || true

log "Etapa 02 concluída. Tamanho atual do chroot: $(du -sh "$CHROOT_DIR" | cut -f1)"
