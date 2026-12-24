# Build da ISO e testes

## Requisitos

- Debian/Ubuntu (ou derivado) em `amd64`, com acesso root.
- Pacotes do host:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools \
    grub-pc-bin grub-efi-amd64-bin grub-common fdisk parted
# Smoke test em QEMU (opcional): qemu-system-x86
```

- ~10 GB livres em `/tmp` e internet para `deb.devuan.org`.

O `debootstrap` do Devuan e o `devuan-keyring` são baixados e extraídos automaticamente pela etapa 01 em `/tmp/clover-build/`. A chave do Devuan é copiada temporariamente para `/usr/share/keyrings` e removida ao final da etapa.

## Comandos

```bash
sudo make build          # verify + build SysVinit + check-size
sudo make build-sysvinit # ISO SysVinit (padrão)
sudo make build-openrc   # ISO OpenRC separada
sudo make build-all      # constrói as duas ISOs separadas
sudo bash scripts/build.sh   # CLOVER_INIT=sysvinit (padrão) ou openrc
make verify              # verify-repo.sh (lint, .deb, políticas, dry-run, ISO se existir)
make check-size          # limite de 2050 MB + sha256sum -c SHA256SUMS
make smoke-iso           # boot em QEMU até CLOVER_BOOT_OK (SysVinit; use smoke-iso.sh com o nome *openrc* para OpenRC)
make clean               # desmonta o chroot e apaga temporários/artefatos
```

### Variáveis

| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `CLOVER_WORK` | `/tmp/clover-build` | Diretório de trabalho (chroot, logs, `pkgs/`) |
| `CLOVER_DIST` | `./dist` | Diretório de saída dos artefatos |
| `CLOVER_MAX_ISO_MB` | `2050` | Limite rígido de tamanho da ISO (MB decimal); o ISO padrão fica em torno de 1,0–1,1 GB (900+ MB). Extras pesados (LibreOffice Fresh, GIMP, dev) ficam no metapacote `clover-extras` |
| `CLOVER_SQUASH_COMP` | `zstd` | `zstd` ou `xz` (com BCJ x86) |
| `CLOVER_ZSTD_LEVEL` | `19` | Nível de compressão zstd |
| `CLOVER_SQUASH_BLOCK` | `1M` | Bloco do SquashFS |
| `CLOVER_INIT` | `sysvinit` | Variante de init da ISO: `sysvinit` ou `openrc` |
| `CLOVER_ISO_NAME` | `clover-${CLOVER_INIT}-amd64.iso` | Nome da ISO (`clover-sysvinit-amd64.iso` ou `clover-openrc-amd64.iso`) |
| `DEVUAN_MIRROR` | `http://deb.devuan.org/merged` | Espelho Devuan |
| `DEVUAN_SUITE` | `excalibur` | Suíte Devuan |

## Etapas

### `scripts/01-debootstrap.sh`

1. Descobre e baixa `debootstrap` e `devuan-keyring` no índice do Excalibur, extrai em `$CLOVER_WORK`.
2. Executa `debootstrap --variant=minbase --arch=amd64 --components=main excalibur` (o script do Devuan inclui `devuan-keyring` e `sysvinit-core`).
3. Instala `config/sources.list`, `config/excalibur-backports.list` e `config/apt-preferences`.

### `scripts/02-chroot-setup.sh`

1. Monta `/proc`, `/sys`, `/dev`, `/dev/pts`, `/run` com *trap* que desmonta em ordem inversa (`/dev/pts` antes de `/dev`), com `umount` e `umount -l`.
2. Instala os pacotes de `config/packages.list` com `--no-install-recommends` (Plasma 6, Calamares, recuperação, `fastfetch`, kernel LTS). Na variante `CLOVER_INIT=openrc`, instala também `openrc` (mantendo `sysvinit-core` e `live-config-sysvinit` como fallback). LibreOffice Fresh, GIMP, Inkscape e o toolchain de desenvolvimento **não** entram no ISO padrão: ficam no metapacote `clover-extras` do repositório APT.
3. Sobe o **kernel atual** pelo backports (`-t excalibur-backports`) mantendo o **kernel LTS** da base (valida >= 2 kernels em `/boot`).
4. Constrói os `.deb` locais (`make-local-pkgs.sh`) e instala `clover-base-config`, `clover-magic` e `clover-calamares` com `dpkg -i` (glob expandido dentro do chroot), valida `dpkg --audit` e os pacotes `clover-*`.
5. Verifica o init: aborta se `systemd` existir ou faltar `sysvinit-core`/`live-config-sysvinit`.
6. Locales apenas `pt_BR.UTF-8` e `en_US.UTF-8`; teclado `br`.
7. Serviços: `update-rc.d` para `network-manager`, `sddm`, `zramswap`, `clover-bootcheck`, `live-config`, `cron`; remove `networking`. Na variante OpenRC, grava `/etc/clover-init.conf` (`INIT=openrc`), `/etc/default/grub.d/99-clover-init.cfg` (`init=/sbin/openrc-init rw`), ajusta `INIT=openrc` no `os-release`, cria `agetty.tty1..6` e adiciona gettys e serviços essenciais ao runlevel `default` com `rc-update`.
8. Limpeza (APT, docs, man, locales extras, `machine-id`).

### `scripts/03-build-iso.sh`

1. Recusa rodar com mount ativo no chroot; limpeza final.
2. Gera `packages-${CLOVER_INIT}.manifest` e `backports-${CLOVER_INIT}.policy` (em `dist/` e como `packages.manifest`/`backports.policy` em `/.disk/` da ISO).
3. SquashFS com `-comp zstd -Xcompression-level 19`.
4. Kernel/initrd para `/live`; `grub.cfg` com Live normal, `nomodeset` e diagnóstico serial (`console=ttyS0`). Na ISO OpenRC, acrescenta `init=/sbin/openrc-init rw` nas entradas Linux e inclui a entrada extra **SysVinit fallback** (sem `init=`).
5. ISO híbrida com `grub-mkrescue` + `xorriso` (`-volid CLOVER`; não passar `-rock`, já embutido).
6. `SHA256SUMS` (todas as ISOs + manifest + policy presentes em `dist/`) e verificação de `CLOVER_MAX_ISO_MB`.

### `scripts/build.sh`

`set -Eeuo pipefail`; traps em `EXIT`, `INT`, `TERM` e `ERR`; desmontagem segura com até 3 tentativas e `umount -l`; log de cada etapa em `$CLOVER_WORK/logs/`.

## Validação (`scripts/verify-repo.sh`)

```bash
bash scripts/verify-repo.sh                 # tudo (inclui smoke da ISO se existir)
bash scripts/verify-repo.sh --no-iso
bash scripts/verify-repo.sh --iso dist/clover-sysvinit-amd64.iso
bash scripts/verify-repo.sh --iso dist/clover-openrc-amd64.iso
bash scripts/verify-repo.sh --no-iso --repo public
```

Seções:

1. **Lint:** `bash -n`, `sh -n` (init scripts e maintainer scripts), `shellcheck` (falha em erros), YAML dos workflows.
2. **Empacotamento:** `DEBIAN/control` (campos e nome), `conffiles` existentes, permissões (executáveis, ícones da Área de Trabalho, maintainer scripts), builds reais com `dpkg-deb` e inspeção (world-writable, caminhos permitidos, executáveis, metadados).
3. **Políticas:** sem `testing/sid`/Debian puro, fontes Excalibur corretas, backports pin 100, sem `trusted=yes`/insecure, sem `curl | sh`, sem `apt-mark hold`, sem `systemctl`, pacotes proibidos fora (`systemd*`, `snapd`, `flatpak`, PIM), `os-release` com `ID=clover`/`INIT=sysvinit`, `dpkg-divert` presente, sem cópia de `overlay/`, assets visuais presentes (wallpapers e logos).
4. **Dry-run/smoke local:** `central-clover --dry-run` (todas as ações, sem `systemctl`), `clover-magic-cmd --dry-run` (não executa), `clover-doctor --text`, `init.d/zramswap status`.
5. **ISO:** tamanho <= 2050 MB, ISO híbrida BIOS+UEFI (`xorriso -report_el_torito`), kernel/initrd/squashfs/grub.cfg/manifest/policy, `boot=live` + `username=clover`, `sha256sum -c SHA256SUMS`; na ISO OpenRC confere `init=/sbin/openrc-init rw` e a entrada SysVinit fallback; na SysVinit confere que não há `init=` do OpenRC.
6. **Repositório APT (`--repo`):** `Release`/`InRelease`/`Release.gpg`, assinatura verificável com `repo/clover-archive-keyring.gpg`, `Packages(.gz)`, pacotes obrigatórios (inclui `clover-extras` e rebuild `+cloverN`, como `fastfetch`), caminhos de `.deb`.

## Smoke de boot em QEMU (`scripts/smoke-iso.sh`)

Extrai kernel e initrd da ISO, boota com `boot=live components username=clover console=ttyS0,115200n8 nosplash` e espera o serviço `clover-bootcheck` gravar `CLOVER_BOOT_OK init=init ...` (SysVinit) ou `CLOVER_BOOT_OK init=openrc-init ...` (ISO OpenRC, detectada pelo nome `*openrc*`, com `init=/sbin/openrc-init rw`) no serial. Falha em `Kernel panic`, `CLOVER_FAIL` ou timeout. Usa KVM quando `/dev/kvm` está disponível.

```bash
bash scripts/smoke-iso.sh dist/clover-sysvinit-amd64.iso 300
bash scripts/smoke-iso.sh dist/clover-openrc-amd64.iso 300
```

## Verificação manual

```bash
sha256sum -c dist/SHA256SUMS
qemu-system-x86_64 -m 2048 -enable-kvm -cdrom dist/clover-sysvinit-amd64.iso -boot d
qemu-system-x86_64 -m 2048 -enable-kvm -cdrom dist/clover-openrc-amd64.iso -boot d
# no sistema live:
ps -p 1 -o comm=          # "init" (SysVinit) ou "openrc-init" (OpenRC)
clover-doctor --text
```

Gravar em pendrive:

```bash
sudo dd if=dist/clover-sysvinit-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
sudo dd if=dist/clover-openrc-amd64.iso   of=/dev/sdX bs=4M status=progress oflag=sync
```
