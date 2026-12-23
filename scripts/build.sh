#!/usr/bin/env bash
# Kurani (kurani-next) - build.sh
# ---------------------------------------------------------------------------
# Orquestrador principal: executa as 3 etapas em ordem.
#   ./scripts/build.sh          (precisa de root)
# Variáveis úteis:
#   KURANI_DIR=dist            diretório de saída da ISO
#   KURANI_WORK=/tmp/kurani-build  diretório de trabalho
#   KURANI_SQUASH_COMP=zstd    zstd | xz
#   KURANI_ZSTD_LEVEL=19       nível de compressão zstd
# ---------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

export KURANI_WORK="${KURANI_WORK:-/tmp/kurani-build}"
export KURANI_DIST="${KURANI_DIST:-$REPO_ROOT/dist}"
CHROOT_DIR="$KURANI_WORK/chroot"
LOG_DIR="$KURANI_WORK/logs"

log() { printf '\033[1;34m[kurani]\033[0m %s\n' "$*"; }

# --- Verificação de root ---
if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: o build precisa de root (debootstrap, chroot e montagens)." >&2
    echo "Use: sudo env KURANI_DIST=$KURANI_DIST $0" >&2
    exit 1
fi

# --- Trap de desmontagem segura ---
SAFE_UMOUNT() {
    local d
    for d in "$CHROOT_DIR/dev/pts" "$CHROOT_DIR/dev" "$CHROOT_DIR/proc" "$CHROOT_DIR/sys" "$CHROOT_DIR/run"; do
        if mountpoint -q "$d" 2>/dev/null; then
            umount "$d" 2>/dev/null || umount -l "$d" 2>/dev/null || true
        fi
    done
}
trap SAFE_UMOUNT EXIT INT TERM

mkdir -p "$KURANI_WORK" "$LOG_DIR" "$KURANI_DIST"

run_step() {
    local script="$1" name
    name="$(basename "$script" .sh)"
    log "=== $name ==="
    # Cada etapa roda em um subshell com log em arquivo + saída na tela.
    bash "$script" 2>&1 | tee "$LOG_DIR/$name.log"
    # pipefail está ativo: se o script falhar, o pipeline também falha.
}

T0=$(date +%s)
run_step "$SCRIPT_DIR/01-debootstrap.sh"
run_step "$SCRIPT_DIR/02-chroot-setup.sh"
run_step "$SCRIPT_DIR/03-build-iso.sh"
SAFE_UMOUNT
T1=$(date +%s)

ISO_FILE="$(ls -1 "$KURANI_DIST"/*.iso 2>/dev/null | head -1 || true)"
log "Build concluído em $((T1 - T0))s"
if [ -n "$ISO_FILE" ]; then
    log "ISO: $ISO_FILE ($(du -h "$ISO_FILE" | cut -f1))"
fi
