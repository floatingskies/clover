#!/usr/bin/env bash
# Clover (clover) - smoke-iso.sh
# ---------------------------------------------------------------------------
# Smoke test de boot da ISO em QEMU (opcional no CI; precisa de qemu e xorriso).
#   - Extrai kernel e initrd da ISO
#   - Boota com console serial (console=ttyS0) e boot=live ... username=clover
#   - Espera o marcador CLOVER_BOOT_OK (serviço SysVinit clover-bootcheck)
#   - Falha em Kernel panic, systemd como PID 1 ou timeout
#
# Uso: scripts/smoke-iso.sh [--uefi] [ISO] [timeout_segundos]
#   sem --uefi: extrai kernel/initrd da ISO e inicia direto no QEMU (BIOS)
#   com --uefi: inicia a ISO como CD-ROM pelo OVMF (GRUB + UEFI reais)
# ---------------------------------------------------------------------------
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ISO=""
TIMEOUT="300"
UEFI=0
for arg in "$@"; do
    case "$arg" in
        --uefi) UEFI=1 ;;
        -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
        *) if [ -z "$ISO" ]; then ISO="$arg"; elif [ "$TIMEOUT" = "300" ]; then TIMEOUT="$arg"; fi ;;
    esac
done
ISO="${ISO:-$REPO_ROOT/dist/clover-amd64.iso}"

log() { printf '\033[1;34m[clover-smoke]\033[0m %s\n' "$*"; }
die() { echo "ERRO: $*" >&2; exit 1; }

[ -f "$ISO" ] || die "ISO não encontrada: $ISO"
command -v qemu-system-x86_64 >/dev/null 2>&1 || die "'qemu-system-x86_64' não encontrado."
if [ "$UEFI" -eq 0 ]; then
    command -v xorriso >/dev/null 2>&1 || die "'xorriso' não encontrado."
fi

TMP="$(mktemp -d /tmp/clover-smoke-XXXXXX)"
cleanup() {
    [ -n "${QPID:-}" ] && kill "$QPID" 2>/dev/null || true
    [ -n "${QPID:-}" ] && wait "$QPID" 2>/dev/null || true
    rm -rf "$TMP"
}
trap cleanup EXIT

SERIAL="$TMP/serial.log"
EXPECT_PID1="init"
if [ "$UEFI" -eq 1 ]; then
    # Boot real da ISO pela UEFI (OVMF): testa o GRUB e a entrada híbrida.
    OVMF_CODE=""
    for c in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/ovmf/OVMF.fd; do
        [ -s "$c" ] && { OVMF_CODE="$c"; break; }
    done
    OVMF_VARS=""
    for v in /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/OVMF/OVMF_VARS.fd; do
        [ -s "$v" ] && { OVMF_VARS="$v"; break; }
    done
    [ -n "$OVMF_CODE" ] && [ -n "$OVMF_VARS" ] || die "OVMF não encontrado (instale o pacote ovmf)."
    cp "$OVMF_VARS" "$TMP/OVMF_VARS.fd" || die "Não foi possível copiar OVMF_VARS."
    log "Boot UEFI da ISO pelo OVMF: $OVMF_CODE (vars: $TMP/OVMF_VARS.fd)"
    # q35 + pflash: codigo OVMF somente leitura (unit=0) e variaveis graváveis
    # (unit=1). O marcador clover-bootcheck escreve direto em /dev/ttyS0.
    ARGS=(
        -m 4096 -smp 2 -machine q35 -display none -no-reboot -boot d
        -drive "if=pflash,format=raw,unit=0,readonly=on,file=$OVMF_CODE"
        -drive "if=pflash,format=raw,unit=1,file=$TMP/OVMF_VARS.fd"
        -cdrom "$ISO"
        -serial "file:$SERIAL"
        -monitor none
    )
else
    log "Extraindo kernel/initrd da ISO..."
    xorriso -osirrox on -indev "$ISO" \
        -extract /live/vmlinuz "$TMP/vmlinuz" \
        -extract /live/initrd.img "$TMP/initrd.img" >/dev/null 2>&1 \
        || die "Não foi possível extrair kernel/initrd da ISO."
    ARGS=(
        -m 2048 -smp 2 -display none -no-reboot
        -cdrom "$ISO"
        -kernel "$TMP/vmlinuz" -initrd "$TMP/initrd.img"
        -append "boot=live components username=clover console=ttyS0,115200n8 nosplash"
        -serial "file:$SERIAL"
        -monitor none
    )
fi
if [ -w /dev/kvm ]; then
    log "KVM disponível: usando aceleração."
    ARGS+=(-enable-kvm -cpu host)
else
    log "AVISO: /dev/kvm indisponível; usando emulação TCG (mais lenta)."
fi

log "Iniciando QEMU (timeout ${TIMEOUT}s)..."
qemu-system-x86_64 "${ARGS[@]}" >/dev/null 2>&1 &
QPID=$!

ELAPSED=0
RESULT="timeout"
while [ "$ELAPSED" -lt "$TIMEOUT" ]; do
    sleep 3
    ELAPSED=$((ELAPSED + 3))
    # O console serial pode conter bytes NUL/CR: use -a (texto) para não
    # tratar o log como binário ("binary file matches").
    if grep -aq 'CLOVER_FAIL' "$SERIAL" 2>/dev/null; then RESULT="fail-marker"; break; fi
    if grep -aqi 'Kernel panic' "$SERIAL" 2>/dev/null; then RESULT="panic"; break; fi
    if grep -aq 'CLOVER_BOOT_OK' "$SERIAL" 2>/dev/null; then RESULT="ok"; break; fi
    if ! kill -0 "$QPID" 2>/dev/null; then RESULT="exited"; break; fi
done

kill "$QPID" 2>/dev/null || true
wait "$QPID" 2>/dev/null || true
QPID=""

log "Resultado: $RESULT após ${ELAPSED}s"
echo "----- serial (últimas 40 linhas) -----"
tail -40 "$SERIAL" 2>/dev/null | tr -d '\000' || true
echo "--------------------------------------"

case "$RESULT" in
    ok)
        MARKER="$(grep -a 'CLOVER_BOOT_OK' "$SERIAL" | tr -d '\000\r' | tail -1)"
        echo "$MARKER"
        MODE_LABEL="BIOS"
        [ "$UEFI" -eq 1 ] && MODE_LABEL="UEFI (OVMF)"
        if echo "$MARKER" | grep -qE "CLOVER_BOOT_OK init=${EXPECT_PID1}( |$)"; then
            log "OK ($MODE_LABEL): userspace subiu (PID 1 = ${EXPECT_PID1}) e o marcador de boot foi gravado na serial."
            exit 0
        fi
        die "Boot $MODE_LABEL chegou ao marcador, mas o PID 1 não é ${EXPECT_PID1}: $MARKER"
        ;;
    panic) die "Kernel panic detectado no boot." ;;
    fail-marker) die "Marcador de falha detectado (systemd como PID 1?)." ;;
    exited) die "QEMU encerrou antes do marcador de boot." ;;
    *) die "Timeout: o sistema não chegou ao marcador CLOVER_BOOT_OK em ${TIMEOUT}s." ;;
esac
