#!/usr/bin/env bash
# Clover (clover) - 01-debootstrap.sh
# ---------------------------------------------------------------------------
# Cria a raiz do sistema Devuan Excalibur (= Debian 13 Trixie sem systemd,
# SysVinit por padrão) do zero com debootstrap --variant=minbase.
#
# Por que o debootstrap do Devuan?
#   O debootstrap do Debian/Ubuntu não conhece a suíte "excalibur" e o
#   Devuan tem o próprio pacote debootstrap (com os scripts de suíte).
#   Este script baixa esse pacote direto do espelho, extrai em $WORK_DIR
#   e o executa sem precisar instalar nada no host.
#
# Também injeta a configuração do APT (fontes, backports, pinning).
# As customizações do Clover NÃO são copiadas para o chroot aqui: elas viram
# pacotes .deb locais (packaging/) instalados pela etapa 02 via dpkg.
# Deve ser executado como root.
# ---------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# shellcheck source=scripts/edition.sh
. "$SCRIPT_DIR/edition.sh"
clover_load_edition "$REPO_ROOT" || exit 1

WORK_DIR="${CLOVER_WORK:-/tmp/clover-build}"
CHROOT_DIR="$WORK_DIR/chroot"
CACHE_DIR="$WORK_DIR/cache"
DB_DIR="$WORK_DIR/devuan-debootstrap"
KEY_DIR="$WORK_DIR/devuan-keyring"

SUITE="${DEVUAN_SUITE:-excalibur}"
MIRROR="${DEVUAN_MIRROR:-http://deb.devuan.org/merged}"
ARCH="${DEBIAN_ARCH:-amd64}"

HOST_KEYRING="/usr/share/keyrings/devuan-archive-keyring.gpg"
ADDED_KEYRING=0

log() { printf '\033[1;34m[clover]\033[0m %s\n' "$*"; }
die() { echo "ERRO: $*" >&2; exit 1; }

if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: execute como root (sudo $0)." >&2
    exit 1
fi

cleanup() {
    # Remove a chave do Devuan do host apenas se foi este script que a copiou.
    if [ "$ADDED_KEYRING" -eq 1 ]; then
        rm -f "$HOST_KEYRING"
    fi
}
trap cleanup EXIT

# --- Ferramentas necessárias no host ---
for tool in curl dpkg-deb xz gpgv awk; do
    command -v "$tool" >/dev/null 2>&1 || die "'$tool' não encontrado no host."
done

download() {
    # $1 = URL, $2 = destino. Baixa para .part e so troca no fim (atomico):
    # um download interrompido nunca deixa um arquivo valido pela metade no cache.
    local url="$1" out="$2" tmp="$2.part"
    rm -f "$tmp"
    if curl -fsSL --retry 3 --max-time 180 "$url" -o "$tmp" \
        || wget -q -T 60 -O "$tmp" "$url"; then
        mv -f "$tmp" "$out"
        return 0
    fi
    rm -f "$tmp"
    # Fallback: tenta HTTPS no mesmo espelho antes de desistir.
    case "$url" in
        http://deb.devuan.org/*)
            url="https://deb.devuan.org/${url#http://deb.devuan.org/}"
            log "AVISO: HTTP falhou; tentando $url" >&2
            curl -fsSL --retry 3 --max-time 180 "$url" -o "$tmp" \
                || wget -q -T 60 -O "$tmp" "$url" \
                || { rm -f "$tmp"; die "Falha ao baixar $1 (HTTP e HTTPS)"; }
            mv -f "$tmp" "$out"
            ;;
        *) die "Falha ao baixar $1" ;;
    esac
}

# Cache valido: arquivo existe, e um .deb integro e foi baixado da mesma URL
# (o nome do .deb inclui a versao; se o indice mudar, baixa de novo).
cache_valid() {
    local file="$1" url="$2"
    [ -s "$file" ] || return 1
    dpkg-deb -I "$file" >/dev/null 2>&1 || return 1
    [ -f "$file.url" ] && [ "$(cat "$file.url" 2>/dev/null)" = "$url" ] || return 1
    return 0
}

# Descobre o caminho (Filename) de um pacote no indice do Devuan Excalibur.
fetch_pkg_filename() {
    local pkg="$1"
    local index="$CACHE_DIR/Packages-main"

    mkdir -p "$CACHE_DIR"
    # O indice NAO e reaproveitado entre builds: o cache do CI guarda o
    # diretorio inteiro, e um indice antigo apontaria para .deb que ja sairam
    # do espelho. Baixa e descompacta sempre, de forma atomica.
    rm -f "$index" "$index.xz" "$index.xz.part" "$index.part"
    # stderr: esta funcao e chamada dentro de $(...), nao misture log com o retorno.
    log "Baixando indice de pacotes do Devuan Excalibur..." >&2
    download "$MIRROR/dists/$SUITE/main/binary-$ARCH/Packages.xz" "$index.xz"
    xz -dc "$index.xz" > "$index.part" || die "Falha ao descompactar o indice de pacotes."
    mv -f "$index.part" "$index"

    awk -v p="$pkg" '
        BEGIN { RS=""; FS="\n" }
        {
            name=""; fn="";
            for (i = 1; i <= NF; i++) {
                if ($i ~ /^Package: /)  name = substr($i, 10);
                if ($i ~ /^Filename: /) fn   = substr($i, 11);
            }
            if (name == p) { print fn; exit }
        }' "$index"
}

# --- 1. Debootstrap do Devuan (com scripts de suíte) ---
log "Baixando debootstrap e devuan-keyring do espelho Devuan..."
DB_FN="$(fetch_pkg_filename debootstrap)"
KEY_FN="$(fetch_pkg_filename devuan-keyring)"
[[ "$DB_FN"  =~ ^pool/ ]] || die "debootstrap não encontrado no índice do Devuan (retorno: '$DB_FN')."
[[ "$KEY_FN" =~ ^pool/ ]] || die "devuan-keyring não encontrado no índice do Devuan (retorno: '$KEY_FN')."

# Cache: reaproveita os .deb baixados em builds anteriores (CI e local) so
# quando o arquivo e um .deb valido e veio da mesma URL/versao do indice atual.
DB_URL="$MIRROR/$DB_FN"
KEY_URL="$MIRROR/$KEY_FN"
if cache_valid "$CACHE_DIR/debootstrap.deb" "$DB_URL" \
    && cache_valid "$CACHE_DIR/devuan-keyring.deb" "$KEY_URL"; then
    log "Usando debootstrap e devuan-keyring do cache ($CACHE_DIR)."
else
    if ! cache_valid "$CACHE_DIR/debootstrap.deb" "$DB_URL"; then
        download "$DB_URL" "$CACHE_DIR/debootstrap.deb"
        printf '%s\n' "$DB_URL" > "$CACHE_DIR/debootstrap.deb.url"
    fi
    if ! cache_valid "$CACHE_DIR/devuan-keyring.deb" "$KEY_URL"; then
        download "$KEY_URL" "$CACHE_DIR/devuan-keyring.deb"
        printf '%s\n' "$KEY_URL" > "$CACHE_DIR/devuan-keyring.deb.url"
    fi
fi

rm -rf "$DB_DIR" "$KEY_DIR"
mkdir -p "$DB_DIR" "$KEY_DIR"
dpkg-deb -x "$CACHE_DIR/debootstrap.deb"    "$DB_DIR"
dpkg-deb -x "$CACHE_DIR/devuan-keyring.deb" "$KEY_DIR"

# O script de suíte do Devuan verifica a assinatura do Release com a chave
# em /usr/share/keyrings/devuan-archive-keyring.gpg.
mkdir -p /usr/share/keyrings
if [ ! -e "$HOST_KEYRING" ]; then
    cp -L "$KEY_DIR/usr/share/keyrings/devuan-archive-keyring.gpg" "$HOST_KEYRING"
    ADDED_KEYRING=1
fi

# Se já existir uma raiz de um build anterior, recria.
if [ -d "$CHROOT_DIR" ]; then
    log "Removendo chroot anterior em $CHROOT_DIR"
    rm -rf "$CHROOT_DIR"
fi
mkdir -p "$WORK_DIR" "$CHROOT_DIR"

log "Executando debootstrap (suite=$SUITE, arch=$ARCH, variant=minbase)..."
# --variant=minbase: apenas o essencial (apt, dpkg, bash, coreutils...).
# O script do Devuan já inclui devuan-keyring e sysvinit-core no minbase.
# --components=main: pacotes não livres e firmwares entram depois via sources.list.
mkdir -p "$CACHE_DIR/apt"
# Um .deb corrompido deixado por um build interrompido no cache do debootstrap
# quebraria o debootstrap; remove apenas os invalidos antes de comecar.
for deb in "$CACHE_DIR/apt"/*.deb; do
    [ -e "$deb" ] || continue
    dpkg-deb -I "$deb" >/dev/null 2>&1 || rm -f "$deb"
done
DEBOOTSTRAP_DIR="$DB_DIR/usr/share/debootstrap" \
"$DB_DIR/usr/sbin/debootstrap" \
    --variant=minbase \
    --arch="$ARCH" \
    --components=main \
    --cache-dir="$CACHE_DIR/apt" \
    "$SUITE" "$CHROOT_DIR" "$MIRROR"

# --- 2. Configuração do APT (fontes oficiais, sem testing/sid) ---
log "Copiando sources.list, backports e apt-preferences..."
mkdir -p "$CHROOT_DIR/etc/apt/sources.list.d" "$CHROOT_DIR/etc/apt/preferences.d"
install -m 0644 "$REPO_ROOT/config/sources.list"             "$CHROOT_DIR/etc/apt/sources.list"
install -m 0644 "$REPO_ROOT/config/excalibur-backports.list" "$CHROOT_DIR/etc/apt/sources.list.d/excalibur-backports.list"
install -m 0644 "$REPO_ROOT/config/apt-preferences"          "$CHROOT_DIR/etc/apt/preferences.d/99-backports"

# DNS para o apt dentro do chroot.
cp /etc/resolv.conf "$CHROOT_DIR/etc/resolv.conf"

# Lista de pacotes da edição para a etapa 02.
install -m 0644 "$CLOVER_PACKAGES_LIST" "$CHROOT_DIR/tmp/clover-packages.list"

log "Edição: $CLOVER_EDITION_NAME ($CLOVER_EDITION_KIND)"
log "Etapa 01 concluída: $CHROOT_DIR"
