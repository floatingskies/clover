#!/usr/bin/env bash
# Clover (clover) - build.sh
# ---------------------------------------------------------------------------
# Orquestrador principal: executa as 3 etapas em ordem e garante que nenhuma
# montagem fique presa (trap de desmontagem segura em EXIT/INT/TERM).
#
#   sudo ./scripts/build.sh
#
# Variáveis úteis:
#   CLOVER_DIR=dist            diretório de saída da ISO
#   CLOVER_WORK=/tmp/clover-build  diretório de trabalho
#   CLOVER_SQUASH_COMP=zstd    zstd | xz
#   CLOVER_ZSTD_LEVEL=19       nível de compressão zstd
#   CLOVER_MAX_ISO_MB=2050     limite rígido de tamanho da ISO
#   CLOVER_INIT=sysvinit       sysvinit | openrc (ISOs separadas)
# ---------------------------------------------------------------------------
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

export CLOVER_WORK="${CLOVER_WORK:-/tmp/clover-build}"
export CLOVER_DIST="${CLOVER_DIST:-$REPO_ROOT/dist}"
export CLOVER_MAX_ISO_MB="${CLOVER_MAX_ISO_MB:-2050}"
export CLOVER_INIT="${CLOVER_INIT:-sysvinit}"
case "$CLOVER_INIT" in
    sysvinit|openrc) ;;
    *) echo "ERRO: CLOVER_INIT inválido: $CLOVER_INIT (use sysvinit ou openrc)" >&2; exit 2 ;;
esac
CHROOT_DIR="$CLOVER_WORK/chroot"
LOG_DIR="$CLOVER_WORK/logs"

log() { printf '\033[1;34m[clover]\033[0m %s\n' "$*"; }

# --- Verificação de root ---
if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: o build precisa de root (debootstrap, chroot e montagens)." >&2
    echo "Use: sudo env CLOVER_DIST=$CLOVER_DIST $0" >&2
    exit 1
fi

# --- Trap de desmontagem segura ---
SAFE_UMOUNT() {
    local d tries
    for d in "$CHROOT_DIR/dev/pts" "$CHROOT_DIR/dev" "$CHROOT_DIR/proc" "$CHROOT_DIR/sys" "$CHROOT_DIR/run"; do
        tries=0
        while mountpoint -q "$d" 2>/dev/null && [ "$tries" -lt 3 ]; do
            umount "$d" 2>/dev/null || umount -l "$d" 2>/dev/null || true
            tries=$((tries + 1))
            sleep 0.3
        done
        if mountpoint -q "$d" 2>/dev/null; then
            printf '\033[1;33m[clover]\033[0m AVISO: não foi possível desmontar %s\n' "$d" >&2
        fi
    done
}

on_error() {
    local code=$?
    printf '\033[1;31m[clover] ERRO na linha %s (código %s). Desmontando...\033[0m\n' "${BASH_LINENO[0]:-?}" "$code" >&2
    SAFE_UMOUNT
    exit "$code"
}

trap SAFE_UMOUNT EXIT
trap SAFE_UMOUNT INT TERM
trap on_error ERR

# Garante que não há mounts presos de uma execução anterior.
SAFE_UMOUNT

mkdir -p "$CLOVER_WORK" "$LOG_DIR" "$CLOVER_DIST"

run_step() {
    local script="$1" name
    name="$(basename "$script" .sh)"
    log "=== $name ==="
    # pipefail está ativo: se a etapa falhar, o pipeline falha.
    bash "$script" 2>&1 | tee "$LOG_DIR/$name.log"
}

T0=$(date +%s)
run_step "$SCRIPT_DIR/01-debootstrap.sh"
run_step "$SCRIPT_DIR/02-chroot-setup.sh"
# A etapa 02 já desmonta o chroot; por segurança, garante antes do SquashFS.
SAFE_UMOUNT
run_step "$SCRIPT_DIR/03-build-iso.sh"
SAFE_UMOUNT
T1=$(date +%s)

ISO_FILE="$CLOVER_DIST/${CLOVER_ISO_NAME:-clover-${CLOVER_INIT}-amd64.iso}"
log "Build concluído em $((T1 - T0))s"
if [ -f "$ISO_FILE" ]; then
    log "ISO: $ISO_FILE ($(du -h "$ISO_FILE" | cut -f1))"
    log "Artefatos em $CLOVER_DIST:"
    ls -1 "$CLOVER_DIST" | sed 's/^/  - /'
fi
