# Build da ISO e testes

## Requisitos

- Debian, Ubuntu ou derivado em `amd64`, com acesso root.
- Pacotes no host:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools \
    grub-pc-bin grub-efi-amd64-bin grub-common fdisk parted
# Smoke test em QEMU (opcional): qemu-system-x86
```

- Cerca de 10 GB livres em `/tmp` e internet para `deb.devuan.org`.

A etapa 01 baixa e extrai o `debootstrap` do Devuan e o `devuan-keyring` em `/tmp/clover-build/`. A chave do Devuan é copiada por um tempo para `/usr/share/keyrings` e removida no fim da etapa.

## Comandos

```bash
sudo make build          # verify + build SysVinit + check-size
sudo make build-sysvinit # ISO SysVinit (padrão)
sudo make build-openrc   # ISO OpenRC separada
sudo make build-all      # constrói as duas ISOs
sudo bash scripts/build.sh   # CLOVER_INIT=sysvinit (padrão) ou openrc
make verify              # verify-repo.sh (lint, .deb, políticas, dry-run, ISO se existir)
make check-size          # limite de 2050 MB + sha256sum -c SHA256SUMS
make smoke-iso           # boot em QEMU até CLOVER_BOOT_OK (SysVinit; para OpenRC, use smoke-iso.sh com a ISO *openrc*)
make clean               # desmonta o chroot e apaga temporários e artefatos
```

### Variáveis

| Variável | Padrão | Para que serve |
|---|---|---|
| `CLOVER_WORK` | `/tmp/clover-build` | Diretório de trabalho (chroot, logs, `pkgs/`) |
| `CLOVER_DIST` | `./dist` | Diretório de saída dos arquivos |
| `CLOVER_MAX_ISO_MB` | `2050` | Limite de tamanho da ISO em MB decimais. A ISO padrão fica em torno de 1,0 a 1,1 GB. Os extras pesados (LibreOffice Fresh, GIMP, ferramentas de desenvolvimento) ficam no metapacote `clover-extras` |
| `CLOVER_SQUASH_COMP` | `zstd` | `zstd` ou `xz` (com BCJ x86) |
| `CLOVER_ZSTD_LEVEL` | `19` | Nível de compressão do zstd |
| `CLOVER_SQUASH_BLOCK` | `1M` | Bloco do SquashFS |
| `CLOVER_INIT` | `sysvinit` | Init da ISO: `sysvinit` ou `openrc` |
| `CLOVER_ISO_NAME` | `clover-${CLOVER_INIT}-amd64.iso` | Nome da ISO (`clover-sysvinit-amd64.iso` ou `clover-openrc-amd64.iso`) |
| `DEVUAN_MIRROR` | `http://deb.devuan.org/merged` | Espelho Devuan |
| `DEVUAN_SUITE` | `excalibur` | Suíte Devuan |

## Etapas

### `scripts/01-debootstrap.sh`

1. Procura e baixa `debootstrap` e `devuan-keyring` no índice do Excalibur e extrai em `$CLOVER_WORK`.
2. Roda `debootstrap --variant=minbase --arch=amd64 --components=main excalibur` (o script do Devuan já inclui `devuan-keyring` e `sysvinit-core`).
3. Instala `config/sources.list`, `config/excalibur-backports.list` e `config/apt-preferences`.

### `scripts/02-chroot-setup.sh`

1. Monta `/proc`, `/sys`, `/dev`, `/dev/pts` e `/run` com um *trap* que desmonta na ordem inversa (`/dev/pts` antes de `/dev`), usando `umount` e `umount -l`.
2. Instala os pacotes de `config/packages.list` com `--no-install-recommends` (Plasma 6, Calamares, recuperação, `fastfetch`, kernel LTS). Na variante `CLOVER_INIT=openrc`, instala também o `openrc` e mantém `sysvinit-core` e `live-config-sysvinit` como fallback. LibreOffice Fresh, GIMP, Inkscape e as ferramentas de desenvolvimento não entram na ISO padrão: ficam no metapacote `clover-extras`.
3. Sobe o **kernel atual** pelos backports (`-t excalibur-backports`) e mantém o **kernel LTS** da base (confere que há pelo menos 2 kernels em `/boot`).
4. Constrói os `.deb` locais (`make-local-pkgs.sh`) e instala `clover-base-config`, `clover-magic` e `clover-calamares` com `dpkg -i`. Confere `dpkg --audit` e os pacotes `clover-*`.
5. Confere o init: para se o `systemd` existir ou faltar `sysvinit-core` ou `live-config-sysvinit`.
6. Locales só `pt_BR.UTF-8` e `en_US.UTF-8`; teclado `br`.
7. Serviços: `update-rc.d` para `network-manager`, `sddm`, `zramswap`, `clover-bootcheck`, `live-config` e `cron`; remove `networking`. Na variante OpenRC, grava `/etc/clover-init.conf` (`INIT=openrc`), `/etc/default/grub.d/99-clover-init.cfg` (`init=/sbin/openrc-init rw`), ajusta `INIT=openrc` no `os-release`, cria `agetty.tty1` a `agetty.tty6` e coloca os gettys e os serviços essenciais no runlevel `default` com `rc-update`.
8. Limpeza (APT, docs, man, locales extras, `machine-id`).

### `scripts/03-build-iso.sh`

1. Recusa rodar se houver mount ativo no chroot. Faz a limpeza final.
2. Gera `packages-${CLOVER_INIT}.manifest` e `backports-${CLOVER_INIT}.policy` (em `dist/` e como `packages.manifest` e `backports.policy` em `/.disk/` da ISO).
3. SquashFS com `-comp zstd -Xcompression-level 19`.
4. Kernel e initrd em `/live`; `grub.cfg` com a entrada live normal, `nomodeset` e diagnóstico serial (`console=ttyS0`). Na ISO OpenRC, acrescenta `init=/sbin/openrc-init rw` nas entradas Linux e cria a entrada extra de fallback do SysVinit (sem `init=`).
5. ISO híbrida com `grub-mkrescue` e `xorriso` (`-volid CLOVER`; não passe `-rock`, ele já vai junto).
6. Gera `SHA256SUMS` (todas as ISOs, manifest e policy em `dist/`) e confere `CLOVER_MAX_ISO_MB`.

### `scripts/build.sh`

Usa `set -Eeuo pipefail`, com traps em `EXIT`, `INT`, `TERM` e `ERR`. A desmontagem segura tenta até 3 vezes e usa `umount -l`. Cada etapa grava log em `$CLOVER_WORK/logs/`.

## Verificação (`scripts/verify-repo.sh`)

```bash
bash scripts/verify-repo.sh                 # tudo (inclui smoke da ISO se existir)
bash scripts/verify-repo.sh --no-iso
bash scripts/verify-repo.sh --iso dist/clover-sysvinit-amd64.iso
bash scripts/verify-repo.sh --iso dist/clover-openrc-amd64.iso
bash scripts/verify-repo.sh --no-iso --repo public
```

O que ele confere:

1. **Lint:** `bash -n`, `sh -n` (init scripts e scripts de pacote), `shellcheck` (falha em erros) e o YAML dos workflows.
2. **Empacotamento:** `DEBIAN/control` (campos e nome), `conffiles` que existem, permissões (executáveis, ícones da área de trabalho, scripts de pacote), builds reais com `dpkg-deb` e inspeção (arquivos abertos para todos, caminhos permitidos, executáveis, metadados).
3. **Políticas:** sem `testing`/`sid` nem Debian puro, fontes Excalibur corretas, backports com pin 100, sem `trusted=yes` ou insecure, sem `curl | sh`, sem `apt-mark hold`, sem `systemctl`, pacotes proibidos fora (`systemd*`, `snapd`, `flatpak`, PIM), `os-release` com `ID=clover` e `INIT=sysvinit`, `dpkg-divert` presente, sem cópia de `overlay/`, arquivos visuais presentes (papéis de parede e logos).
4. **Dry-run local:** `central-clover --dry-run` (todas as ações, sem `systemctl`), `clover-magic-cmd --dry-run` (não executa), `clover-doctor --text` e `init.d/zramswap status`.
5. **ISO:** tamanho até 2050 MB, ISO híbrida BIOS+UEFI (`xorriso -report_el_torito`), kernel, initrd, squashfs, grub.cfg, manifest e policy, `boot=live` com `username=clover`, e `sha256sum -c SHA256SUMS`. Na ISO OpenRC confere `init=/sbin/openrc-init rw` e a entrada de fallback do SysVinit. Na ISO SysVinit confere que não existe `init=` do OpenRC.
6. **Repositório APT (`--repo`):** `Release`, `InRelease`, `Release.gpg`, assinatura verificável com `repo/clover-archive-keyring.gpg`, `Packages(.gz)`, pacotes obrigatórios (inclui `clover-extras` e rebuild `+cloverN`, como `fastfetch`) e caminhos dos `.deb`.

## Smoke de boot em QEMU (`scripts/smoke-iso.sh`)

O script extrai o kernel e o initrd da ISO, inicia com `boot=live components username=clover console=ttyS0,115200n8 nosplash` e espera o serviço `clover-bootcheck` gravar `CLOVER_BOOT_OK init=init ...` (SysVinit) ou `CLOVER_BOOT_OK init=openrc-init ...` (ISO OpenRC, detectada pelo nome `*openrc*`, com `init=/sbin/openrc-init rw`) na serial. Falha se aparecer `Kernel panic`, `CLOVER_FAIL` ou se passar do tempo. Usa KVM quando `/dev/kvm` existe.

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
