#!/usr/bin/env bash
# Kurani (kurani-next) - 03-build-iso.sh
# ---------------------------------------------------------------------------
# Gera a ISO híbrida (BIOS + UEFI) do Kurani (Devuan Excalibur + SysVinit):
#   - SquashFS do chroot com zstd nível 19 (máxima compressão)
#   - Copia kernel e initramfs (live-boot) para /live
#   - Cria grub.cfg com as entradas Live (live-config-sysvinit + usuário kurani)
#   - Empacota com grub-mkrescue (xorriso): híbrida BIOS+UEFI
#   - Gera SHA256 e verifica o limite de tamanho
# ---------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

WORK_DIR="${KURANI_WORK:-/tmp/kurani-build}"
CHROOT_DIR="$WORK_DIR/chroot"
ISO_DIR="$WORK_DIR/iso"
DIST_DIR="${KURANI_DIST:-$REPO_ROOT/dist}"
ISO_NAME="${KURANI_ISO_NAME:-kurani-next-1.0-amd64.iso}"
ISO_PATH="$DIST_DIR/$ISO_NAME"

# Compressão: zstd nível 19 (pode trocar para xz com BCJ x86 se preferir).
SQUASH_COMP="${KURANI_SQUASH_COMP:-zstd}"
ZSTD_LEVEL="${KURANI_ZSTD_LEVEL:-19}"
SQUASH_BLOCK="${KURANI_SQUASH_BLOCK:-1M}"

# Limite duro: 2,0 GB (decimal). Alvo: ~1,94 GB.
MAX_ISO_BYTES="${KURANI_MAX_ISO_BYTES:-2000000000}"

log() { printf '\033[1;34m[kurani]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[kurani]\033[0m %s\n' "$*"; }

if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: execute como root (sudo $0)." >&2
    exit 1
fi
[ -d "$CHROOT_DIR" ] || { echo "ERRO: chroot não existe. Rode as etapas 01 e 02 antes." >&2; exit 1; }

# Verifica dependências do host.
for tool in mksquashfs grub-mkrescue xorriso; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "ERRO: '$tool' não encontrado no host. Instale: sudo apt-get install squashfs-tools grub-pc-bin grub-efi-amd64-bin xorriso mtools" >&2
        exit 1
    }
done

# --- Kernel e initramfs mais recentes ---
VMLINUZ="$(ls -1 "$CHROOT_DIR"/boot/vmlinuz-* 2>/dev/null | sort -V | tail -1 || true)"
INITRD="$(ls -1 "$CHROOT_DIR"/boot/initrd.img-* 2>/dev/null | sort -V | tail -1 || true)"
[ -n "$VMLINUZ" ] && [ -n "$INITRD" ] || {
    echo "ERRO: kernel/initrd não encontrados em $CHROOT_DIR/boot." >&2
    exit 1
}
log "Kernel: $(basename "$VMLINUZ")"
log "Initrd: $(basename "$INITRD")"

# --- Prepara árvore da ISO ---
rm -rf "$ISO_DIR"
mkdir -p "$ISO_DIR/live" "$ISO_DIR/boot/grub" "$ISO_DIR/.disk"

log "Gerando SquashFS ($SQUASH_COMP) — isso pode demorar..."
if [ "$SQUASH_COMP" = "zstd" ]; then
    mksquashfs "$CHROOT_DIR" "$ISO_DIR/live/filesystem.squashfs" \
        -comp zstd -Xcompression-level "$ZSTD_LEVEL" \
        -b "$SQUASH_BLOCK" -noappend -no-progress -processors "$(nproc)"
elif [ "$SQUASH_COMP" = "xz" ]; then
    mksquashfs "$CHROOT_DIR" "$ISO_DIR/live/filesystem.squashfs" \
        -comp xz -Xbcj x86 -b "$SQUASH_BLOCK" -noappend -no-progress -processors "$(nproc)"
else
    echo "ERRO: KURANI_SQUASH_COMP inválido: $SQUASH_COMP (use zstd ou xz)" >&2
    exit 1
fi

log "SquashFS: $(du -h "$ISO_DIR/live/filesystem.squashfs" | cut -f1)"

# --- Kernel, initrd e metadados do live-boot ---
cp "$VMLINUZ" "$ISO_DIR/live/vmlinuz"
cp "$INITRD"  "$ISO_DIR/live/initrd.img"
printf 'Kurani 1.0 (kurani-next) - Devuan Excalibur (Trixie) - SysVinit - KDE Plasma 6\n' > "$ISO_DIR/.disk/info"
printf 'kurani-next\n' > "$ISO_DIR/.disk/base_installable"

# --- Configuração do GRUB (BIOS + UEFI) ---
cat > "$ISO_DIR/boot/grub/grub.cfg" <<'EOF'
# Kurani (kurani-next) - menu de boot da ISO Live
# Base: Devuan Excalibur (Debian Trixie) com SysVinit (sem systemd).
# live-config-sysvinit cria o usuário live "kurani" durante o boot.
set default=0
set timeout=5
insmod all_video

menuentry "Kurani Live (kurani-next) — iniciar" --class kurani --class linux {
    linux /live/vmlinuz boot=live components username=kurani quiet splash
    initrd /live/initrd.img
}

menuentry "Kurani Live — modo compatibilidade (nomodeset)" --class linux {
    linux /live/vmlinuz boot=live components username=kurani nomodeset
    initrd /live/initrd.img
}

menuentry "Kurani Live — depuração (sem splash)" --class linux {
    linux /live/vmlinuz boot=live components username=kurani noapic noacpi nosplash irqpoll
    initrd /live/initrd.img
}

menuentry "Reiniciar" {
    reboot
}

menuentry "Desligar" {
    halt
}
EOF

# --- Empacota ISO híbrida BIOS+UEFI ---
mkdir -p "$DIST_DIR"
log "Empacotando ISO híbrida (BIOS+UEFI) com grub-mkrescue..."
rm -f "$ISO_PATH"
grub-mkrescue \
    -o "$ISO_PATH" \
    "$ISO_DIR" \
    -- -volid "KURANI_NEXT" -joliet -rock \
    -compliance "iso_9660_level=3"

# --- Checksum ---
log "Gerando SHA256..."
( cd "$DIST_DIR" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )

# --- Verificação de tamanho ---
SIZE_BYTES=$(stat -c %s "$ISO_PATH")
SIZE_HUMAN=$(du -h "$ISO_PATH" | cut -f1)
log "ISO gerada: $ISO_PATH ($SIZE_HUMAN / $SIZE_BYTES bytes)"
if [ "$SIZE_BYTES" -gt "$MAX_ISO_BYTES" ]; then
    warn "ATENÇÃO: a ISO passou do limite de 2,0 GB ($SIZE_BYTES > $MAX_ISO_BYTES bytes)!"
    exit 2
fi
log "Tamanho dentro do limite (<= 2,0 GB). Etapa 03 concluída."
