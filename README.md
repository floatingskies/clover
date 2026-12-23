# Kurani (kurani-next)

Imagem ISO bootável (Live/Install) do **Kurani**, herdeiro espiritual do Kurumin.
Base: **Devuan Excalibur 6** (= Debian 13 Trixie **sem systemd**) com **SysVinit como padrão**, **sem systemd**, e **KDE Plasma 6 enxuto**.

- Tamanho alvo: ~1,94 GB (limite rígido configurável: **2050 MB**).
- **SysVinit** (PID 1 = `/sbin/init`), `eudev` e `elogind` — igual ao Devuan e na linha do MX Linux.
- Sem telemetria, sem snap, sem flatpaks pré-instalados. Flatpak/Flathub apenas como suporte (instalação sob demanda).
- "Alma do Kurani": Central Kurani didática, `kurani-doctor`, ajuda rápida, boas-vindas, serviços SysVinit, instalador guiado, visual azul/cinza e otimizações para hardware modesto.
- **Customizações empacotadas em `.deb` locais** (`kurani-base-config` e `kurani-magic`) — nada é copiado por cima de arquivos de pacotes do Debian/Devuan.

---

## Por que Devuan Excalibur?

O Debian 13 Trixie oficial depende do systemd. Para uma distro genuinamente **sem systemd e com SysVinit**, a base correta é o **Devuan Excalibur 6**: é o próprio Debian Trixie reconstruído sem systemd (sysvinit, eudev, elogind, sem `systemd`, `systemd-sysv` ou `libpam-systemd`).
O backports usado é o `excalibur-backports`, o equivalente Devuan do `trixie-backports` (mesmo Trixie, mesmos pacotes reconstruídos sem systemd).

---

## Estrutura do repositório

```text
.
├── .github/workflows/
│   ├── build-iso.yml                   # CI: verify, build da ISO, smoke em QEMU, release
│   └── build-repo.yml                  # CI: verify, rebuild upstream, publica APT assinado no Pages
├── config/
│   ├── packages.list                   # Lista enxuta de pacotes APT (sem systemd/snap/PIM)
│   ├── sources.list                    # Devuan Excalibur + updates + security + non-free-firmware
│   ├── excalibur-backports.list        # Backports (equivalente Devuan do trixie-backports)
│   └── apt-preferences                 # Pinning do backports (prioridade 100, opt-in)
├── packaging/                          # Customizações como pacotes .deb locais
│   ├── kurani-base-config/
│   │   ├── DEBIAN/{control,conffiles,preinst,postinst,postrm}
│   │   ├── etc/os-release + usr/lib/os-release   # branding via dpkg-divert (base-files)
│   │   ├── etc/default/zramswap                  # 50% da RAM, zstd, prioridade 100
│   │   ├── etc/init.d/{zramswap,kurani-bootcheck}# serviços SysVinit
│   │   ├── etc/sysctl.d/99-kurani.conf
│   │   ├── etc/sudoers.d/kurani-live             # 0440, sudo sem senha no live
│   │   ├── etc/live/config.conf.d/10-kurani.conf # usuário live "kurani"
│   │   ├── etc/sddm.conf.d/10-kurani.conf        # autologin live (X11)
│   │   ├── etc/xdg/baloofilerc                   # sem indexação pesada
│   │   ├── etc/flatpak/remotes.d/flathub.flatpakrepo
│   │   ├── etc/skel/                             # área de trabalho, KWin, layout Plasma, autostart
│   │   └── usr/share/
│   │       ├── backgrounds/kurani/               # wallpapers (montanhas, lago, amazônia, praia) + wordmark
│   │       ├── pixmaps/                          # kurani-logo, kurani-tux, wordmark, distributor-logo
│   │       └── icons/hicolor/{256x256,512x512}/apps/  # kurani-logo.png, kurani-tux.png
│   ├── kurani-magic/
│   │   ├── DEBIAN/control
│   │   ├── usr/local/bin/{central-kurani,kurani-magic-cmd,kurani-services,kurani-doctor,kurani-help,kurani-welcome,kurani-install}
│   │   └── usr/share/applications/*.desktop      # atalhos no menu
│   ├── kurani-archive-keyring/         # chave pública do repositório APT
│   ├── kurani-repo/                    # fonte APT assinada + pinning 600 do repositório
│   └── kurani-apt-guard/               # hook APT: bloqueia systemd/snap e remoção da base
├── repo/
│   ├── kurani-archive-keyring.gpg      # chave pública (a privada fica no secret do GitHub)
│   └── kurani.list                     # linha APT para usuários
├── upstream/
│   ├── rebuild.conf                    # pacotes upstream recompilados (pacote|patches|descrição)
│   └── patches/nano/kurani-usability.patch  # exemplo real: nano com padrões amigáveis
├── scripts/
│   ├── 01-debootstrap.sh               # baixa debootstrap Devuan, minbase, fontes APT
│   ├── 02-chroot-setup.sh              # pacotes APT, .deb locais via dpkg, locales, update-rc.d, limpeza
│   ├── 03-build-iso.sh                 # limpeza final, SquashFS zstd, manifest, policy, ISO híbrida, SHA256SUMS
│   ├── make-local-pkgs.sh              # constrói os .deb locais a partir de packaging/
│   ├── build.sh                        # orquestrador (root, trap de umount seguro)
│   ├── verify-repo.sh                  # lint, empacotamento, políticas, dry-run, ISO e repo APT
│   ├── smoke-iso.sh                    # boot da ISO em QEMU até o marcador SysVinit
│   ├── build-repo.sh                   # monta/assina o repositório APT (mini-PPA)
│   └── rebuild-upstream.sh             # recompila upstream com patches (+kuraniN)
├── Makefile                            # build, verify, check-size, smoke-iso, clean, help
└── README.md
```

---

## Auditoria anti-erros do Kurumin: o que foi corrigido

| Problema clássico | Correção no Kurani |
|-------------------|--------------------|
| Sobrescrever arquivos de pacotes "na mão" (overlay copiado por cima) | Tudo vira `.deb` local (`kurani-base-config`, `kurani-magic`) instalado por `dpkg -i`; o `overlay/` foi removido e o build não copia arquivos soltos para o chroot. |
| Conflito com arquivos do `base-files` | `/etc/os-release` e `/usr/lib/os-release` usam `dpkg-divert` no `preinst` (originais preservados como `*.debian`) e são restaurados no `postrm`. |
| Conflito com `zram-tools` (dono de `/etc/default/zramswap`) | `zram-tools` saiu da lista de pacotes; o Kurani é dono de `/etc/default/zramswap` e de `/etc/init.d/zramswap` (SysVinit). |
| `curl | sh` e repositórios misturados | Proibido por política e verificado no CI; fontes só Devuan Excalibur; sem `testing`/`sid`; sem `trusted=yes`. |
| Backports puxando pacotes sem controle | `Pin-Priority: 100` + `Pin: release n=excalibur-backports`; instalação só com `-t excalibur-backports`. |
| Pacotes de telemetria/snap/bloat | `packages.list` sem `systemd*`, `snapd`, `flatpak`, PIM suite; `verify-repo.sh` falha se algum entrar. `02` aborta se `systemd` for instalado. |
| Comandos não idempotentes | Ações da Central Kurani verificam o estado antes (ex.: `dpkg -s nvidia-driver`) e usam `--if-not-exists`, `--or-update`, `update-rc.d defaults`. |
| Scripts que executam sem mostrar o que fazem | `kurani-magic-cmd` mostra o comando exato no Konsole antes de executar e grava logs em `/var/log/kurani/central-kurani.log`. |
| Build que deixa mounts presos | `build.sh` usa `set -Eeuo pipefail` e `trap` de desmontagem em `EXIT/INT/TERM/ERR`, com `umount` e `umount -l`; a etapa 03 recusa rodar com mount ativo dentro do chroot. |

---

## Requisitos

- Debian/Ubuntu (ou derivado) em `amd64`, com acesso root.
- Pacotes do host:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools \
    grub-pc-bin grub-efi-amd64-bin grub-common fdisk parted
# Para smoke test em QEMU (opcional): qemu-system-x86
```

- Espaço em disco: ~10 GB livres em `/tmp` (diretório de trabalho padrão).
- Internet para baixar os pacotes do espelho Devuan (`deb.devuan.org`).

> O `debootstrap` do Devuan é baixado e extraído automaticamente pela etapa 01 em `/tmp/kurani-build/devuan-debootstrap`. A chave `devuan-archive-keyring` é copiada temporariamente para `/usr/share/keyrings` e removida ao final da etapa.

---

## Como construir

```bash
# Valida o repositório e constrói a ISO completa (root necessário)
sudo make build
# ou
sudo bash scripts/build.sh
```

Artefatos gerados em `dist/`:

| Arquivo | Descrição |
|---------|-----------|
| `kurani-amd64.iso` | ISO híbrida BIOS+UEFI (alvo ~1,94 GB, limite 2050 MB) |
| `SHA256SUMS` | Checksums da ISO, do manifest e da política de backports |
| `packages.manifest` | Lista de pacotes instalados com versões e arquitetura |
| `backports.policy` | Fontes, pinning 100 e regras de backports (também dentro da ISO em `/.disk/`) |

Dentro da ISO: `/live/vmlinuz`, `/live/initrd.img`, `/live/filesystem.squashfs`, `/boot/grub/grub.cfg`, `/.disk/packages.manifest`, `/.disk/backports.policy`.

### Atalhos do Makefile

| Alvo | O que faz |
|------|-----------|
| `make verify` | Roda `scripts/verify-repo.sh` (lint, `.deb`, políticas, dry-run e ISO se existir) |
| `make build` | `verify` + build completo + `check-size` |
| `make check-size` | Verifica limite de 2050 MB e valida `SHA256SUMS` |
| `make smoke-iso` | Boota a ISO em QEMU e espera `KURANI_BOOT_OK` (SysVinit) |
| `make clean` | Desmonta o chroot e apaga `/tmp/kurani-build`, ISOs e artefatos |
| `make help` | Lista os alvos |

### Variáveis de ambiente

| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `KURANI_WORK` | `/tmp/kurani-build` | Diretório de trabalho (chroot, ISO temporária, logs, `pkgs/`) |
| `KURANI_DIST` | `./dist` | Diretório de saída dos artefatos |
| `KURANI_MAX_ISO_MB` | `2050` | Limite rígido de tamanho da ISO em MB (decimal) |
| `KURANI_SQUASH_COMP` | `zstd` | Compressão do SquashFS: `zstd` ou `xz` (com BCJ x86) |
| `KURANI_ZSTD_LEVEL` | `19` | Nível de compressão zstd |
| `KURANI_SQUASH_BLOCK` | `1M` | Tamanho de bloco do SquashFS |
| `DEVUAN_MIRROR` | `http://deb.devuan.org/merged` | Espelho Devuan |
| `DEVUAN_SUITE` | `excalibur` | Suíte Devuan (base Trixie) |

Exemplo com `xz -Xbcj x86`:

```bash
sudo KURANI_SQUASH_COMP=xz make build
```

---

## O que cada etapa faz

### `scripts/01-debootstrap.sh`
1. Baixa do espelho Devuan o `debootstrap` (com scripts de suíte) e o `devuan-keyring`; extrai em `$KURANI_WORK`.
2. Roda `debootstrap --variant=minbase --arch=amd64 --components=main excalibur` (o script do Devuan já inclui `devuan-keyring` e `sysvinit-core`).
3. Copia `config/sources.list`, `config/excalibur-backports.list` e `config/apt-preferences` (pin 100).

### `scripts/02-chroot-setup.sh`
1. Monta `/proc`, `/sys`, `/dev`, `/dev/pts`, `/run` (desmontagem garantida com `trap`).
2. Instala os pacotes de `config/packages.list` com `--no-install-recommends`.
3. Constrói os `.deb` locais (`scripts/make-local-pkgs.sh`) e instala com `dpkg -i`; valida `dpkg --audit` e o status dos pacotes `kurani-base-config`/`kurani-magic`.
4. **Verifica o init:** aborta se `systemd` existir ou se faltar `sysvinit-core`/`live-config-sysvinit`.
5. Configura locales apenas `pt_BR.UTF-8` e `en_US.UTF-8`, teclado `br`.
6. Habilita serviços com `update-rc.d`: `network-manager`, `sddm`, `zramswap`, `kurani-bootcheck`, `live-config`; desativa `networking`.
7. Remove `snapd`/`flatpak` se existirem.
8. Limpa caches do APT, listas, logs, man pages, docs (mantém `copyright`), locales extras e `machine-id`.

### `scripts/03-build-iso.sh`
1. Recusa rodar com mount ativo dentro do chroot; faz limpeza final (`apt` caches/listas, `/tmp`, `/var/tmp`, man, docs, locales extras).
2. Gera `packages.manifest` (dpkg-query ordenado) e `backports.policy`.
3. Gera `live/filesystem.squashfs` com `-comp zstd -Xcompression-level 19`.
4. Copia kernel/initrd e cria `grub.cfg` (Live normal, `nomodeset`, diagnóstico serial `console=ttyS0`).
5. Empacota com `grub-mkrescue` + `xorriso` → ISO híbrida BIOS+UEFI.
6. Gera `SHA256SUMS` (ISO + manifest + policy) e verifica o limite de 2050 MB.

---

## Central Kurani, Doctor e usabilidade

### Central Kurani (`central-kurani`)
Ícone na Área de Trabalho e no menu. Cada ação abre três escolhas: **Ver no terminal e executar**, **Apenas ver o comando** ou **Cancelar**.

| Ação | Comando real (resumo) |
|------|------------------------|
| Drivers NVIDIA | instala `nvidia-driver` via `-t excalibur-backports` (pula se já instalado) |
| Firmwares extras | `apt-get install -y firmware-linux firmware-linux-nonfree firmware-misc-nonfree firmware-iwlwifi firmware-realtek firmware-atheros` |
| Codecs de multimídia | `ffmpeg`, `vlc`, plugins GStreamer |
| zram | reescreve `/etc/default/zramswap`, `update-rc.d zramswap defaults`, `/etc/init.d/zramswap restart` |
| Flatpak + Flathub | `apt-get install -y flatpak` + `flatpak remote-add --if-not-exists flathub ...` |
| Steam e Lutris | Flatpak com `--noninteractive --or-update` (Steam não está nos repositórios Debian/Devuan) |
| Kernel do backports | `apt-get install -y -t excalibur-backports linux-image-amd64 linux-headers-amd64 firmware-linux` + `update-grub` |
| Atualizar / Limpar | `apt update/upgrade/autoremove/clean` |
| Doctor | abre o `kurani-doctor` |
| Serviços (SysVinit) | abre o `kurani-services` |

Modo linha de comando (usado no CI):
```bash
central-kurani --dry-run            # lista os comandos de todas as ações
central-kurani --dry-run nvidia     # mostra o comando exato de uma ação
```

### `kurani-magic-cmd`
- Mostra o **comando exato** no Konsole antes/durante a execução.
- `--dry-run` (e `--text`) mostram o comando sem executar.
- Logs: `/var/log/kurani/central-kurani.log` (fallback: `~/.local/state/kurani/central-kurani.log` quando o usuário não pode escrever em `/var/log`).

### `kurani-doctor`
Checagem local **somente leitura** (geralmente não precisa de root), com `--text` para terminal/CI:
espaço em disco, assinaturas/APT (`apt-get check`, sem `trusted=yes`, chaveiros), pin do backports em 100, init SysVinit e ausência de `systemd`, zram/swap, GPU/DRM (inclui dica de `nvidia-driver`), ausência de snap/telemetria/PIM e serviços SysVinit habilitados.

### Outros utilitários
- `kurani-help`: ajuda rápida em PT-BR (internet, programas, atualizações, serviços SysVinit, hardware, instalação, dicas).
- `kurani-services`: gerenciador gráfico de `/etc/init.d` (status, start, stop, restart, `update-rc.d defaults/remove`).
- `kurani-welcome`: janela de boas-vindas no primeiro login (marcador `~/.config/kurani-welcome.done`).
- `kurani-install`: instalador guiado (GPT + ESP + ext4, rsync, fstab por UUID, GRUB UEFI/BIOS, remove resíduos do live e reativa serviços com `update-rc.d`).

---

## SysVinit (sem systemd): o que muda

| systemd (não existe aqui) | SysVinit (Kurani) |
|---------------------------|-------------------|
| `systemctl start sddm` | `/etc/init.d/sddm start` |
| `systemctl enable zramswap` | `update-rc.d zramswap defaults` |
| `systemctl status NetworkManager` | `/etc/init.d/network-manager status` |
| `journalctl -xe` | `tail -f /var/log/syslog` ou `dmesg` |
| `systemd-resolved` | NetworkManager gera `/etc/resolv.conf` |
| `logind` | `elogind` (+ `libpam-elogind`) |
| `udev` | `eudev` |
| `systemctl poweroff` | `poweroff` / `shutdown -h now` |

- `zramswap` e `kurani-bootcheck` (marcador de boot em `/run/kurani-boot-ok` e `ttyS0`) são serviços SysVinit do pacote `kurani-base-config`.
- `sddm`, `network-manager` e `live-config` (backend `live-config-sysvinit`) já trazem scripts `/etc/init.d/`.

---

## Repositório APT no GitHub (mini-PPA)

Um "quase Fedora do Debian/Devuan": o Kurani acompanha o upstream (Devuan Excalibur = Trixie) e publica por cima um repositório próprio, assinado, no GitHub Pages:

- URL: `https://floatingskies.github.io/kurani-next/debian` (suíte `excalibur`, componente `main`, `amd64`)
- Publicação automática na branch `gh-pages` pelo workflow `.github/workflows/build-repo.yml`.
- Pacotes locais publicados: `kurani-base-config`, `kurani-magic`, `kurani-archive-keyring`, `kurani-repo`, `kurani-apt-guard`.
- Rebuilds de upstream: cada linha de `upstream/rebuild.conf` gera um pacote `<versão>+kurani1` com patches de `upstream/patches/<pacote>/` (exemplo real: `nano`, com números de linha, mouse, autoindentação, softwrap e barra de status por padrão).
- Assinatura: `Release` + `InRelease` + `Release.gpg` com a chave `Kurani Archive Signing Key` (fingerprint público em `repo/kurani-archive-keyring.gpg`; a chave privada fica no secret `KURANI_GPG_PRIVATE_KEY` do GitHub Actions).
- `kurani-archive-keyring` instala `/usr/share/keyrings/kurani-archive-keyring.gpg`; `kurani-repo` instala `/etc/apt/sources.list.d/kurani.list` com `signed-by` e o pin de origem 600 (`/etc/apt/preferences.d/99-kurani-repo`).

### Como instalar o repositório no sistema

```bash
# chave pública
sudo wget -O /usr/share/keyrings/kurani-archive-keyring.gpg \
  https://floatingskies.github.io/kurani-next/kurani-archive-keyring.gpg
# fonte APT
sudo wget -O /etc/apt/sources.list.d/kurani.list \
  https://floatingskies.github.io/kurani-next/kurani.list
sudo apt update
sudo apt install kurani-repo kurani-apt-guard   # opcional: pacotes do Kurani
```

### Evitar quebras e melhorar usabilidade (além do upstream)

- **kurani-apt-guard**: hook `DPkg::Pre-Install-Pkgs` que bloqueia instalar `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd` ou `kde-full`, e bloquear remover `sysvinit-core`, `initscripts`, `sysv-rc`, `eudev`, `elogind`, `libpam-elogind`, `live-config-sysvinit`, `kurani-base-config`, `kurani-magic` ou `kurani-archive-keyring`. Override consciente: `sudo KURANI_ALLOW_BREAK=1 apt ...`.
- **kurani-repo**: pinning de origem 600 — pacotes do Kurani e rebuilds `+kuraniN` entram como atualização sem misturar com `testing`/`sid`; o backports continua em prioridade 100 (opt-in).
- **Rebuilds upstream controlados**: `scripts/rebuild-upstream.sh <pacote>` usa `deb-src` temporário (Excalibur/updates/security), instala `build-dep`, baixa fonte, aplica patches, adiciona `+kurani1` no changelog e compila só binários (`nocheck`).

### Rodando localmente

```bash
make repo                              # gera repo-out/ (sem assinatura, para teste)
make repo GPG_KEY=<KEYID>              # assinado (chave secreta já importada no gpg)
make upstream-rebuild PKG=nano         # gera upstream-pool/nano_*+kurani1_amd64.deb
bash scripts/verify-repo.sh --no-iso --repo repo-out
```

### Workflow `.github/workflows/build-repo.yml`

1. **verify**: lint, empacotamento e políticas (`verify-repo.sh --no-iso`).
2. **upstream**: instala ferramentas de compilação e recompila cada entrada de `upstream/rebuild.conf`; salva os `.deb` como artefato `upstream-debs`.
3. **publish**: importa `KURANI_GPG_PRIVATE_KEY`, roda `build-repo.sh --pool-extra upstream-pool --gpg-key`, valida com `verify-repo.sh --repo public` e publica no GitHub Pages (branch `gh-pages`).

> Para adicionar outro pacote upstream: crie `upstream/patches/<pacote>/`, adicione a linha `<pacote>|upstream/patches/<pacote>|descrição` em `upstream/rebuild.conf` e faça push. O CI compila e publica como `+kurani1`.

## Visual e identidade visual

- Wallpapers em `/usr/share/backgrounds/kurani/` (pacote `kurani-base-config`), todos em 1920x1080 ou no tamanho original:
  - `kurani-montanhas.jpg` — **padrão** do Plasma (em `plasma-org.kde.plasma.desktop-appletsrc`)
  - `kurani-lago-e-floresta.jpg`, `kurani-amazonia.jpg`, `kurani-praia.jpg` — artes da distro
  - 19 papéis de parede extras do Unsplash, normalizados em 1920x1080 JPEG (qualidade 86):
    `kurani-alfian-dimas.jpg`, `kurani-anagha-varrier.jpg`, `kurani-aniket-deole.jpg`, `kurani-bahador-LE.jpg`,
    `kurani-brice-cooper.jpg`, `kurani-christian-costa.jpg`, `kurani-danilo-batista.jpg`, `kurani-diego-allen.jpg`,
    `kurani-eduardo-bresciani.jpg`, `kurani-eduardo-bresciani-2.jpg`, `kurani-fernando-dantas.jpg`, `kurani-renting-c.jpg`,
    `kurani-ricardo-frantz.jpg`, `kurani-roberto-huczek.jpg`, `kurani-rohit-tandon.jpg`, `kurani-rohit-tandon-2.jpg`,
    `kurani-spencer-demera.jpg`, `kurani-victor-rutka.jpg`, `kurani-yang-song.jpg`
    (créditos aos fotógrafos no nome do arquivo; imagens do Unsplash sob a Unsplash License)
  - `kurani-wordmark.png` — assinatura "Kurani" em alta resolução
- Logos:
  - `kurani-logo.png` (marca "K", 256/512 px e pixmaps) — ícone do sistema e da Central Kurani
  - `kurani-tux.png` (Tux + Kurani) — ícone do Instalador e das Boas-vindas
  - `kurani-wordmark.png` (pixmaps) e `distributor-logo.png` (logo de distribuidor para SDDM/Plasma)
- Layout do Plasma em `packaging/kurani-base-config/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc`:
  barra inferior, menu Kickoff à esquerda, gerenciador de tarefas, bandeja e relógio.
- SDDM com tema Breeze e login automático do usuário live `kurani` (X11: `plasmax11.desktop`).

## Hardware modesto

- **zram**: `/etc/default/zramswap` com `ALGO=zstd`, `PERCENT=50`, `PRIORITY=100`; ativado por `/etc/init.d/zramswap` e habilitado por `update-rc.d`.
- **sysctl**: `vm.swappiness=100` (swap é zram, comprimida na RAM), `vm.vfs_cache_pressure=50`.
- **KWin**: sem blur, sem transparência, sem animações lentas (`etc/skel/.config/kwinrc` no pacote).
- **Baloo**: indexação desligada (`etc/xdg/baloofilerc`).

## Testes automatizados (`scripts/verify-repo.sh`)

Execute com `make verify` ou `bash scripts/verify-repo.sh [--iso CAMINHO] [--no-iso]`.

1. **Lint estático:** `bash -n` em scripts e binários, `sh -n` em init scripts e maintainer scripts, `shellcheck` (falha em erros; avisos são reportados), validação YAML do workflow (PyYAML/Ruby; fallback estrutural).
2. **Empacotamento:** valida `DEBIAN/control` (campos obrigatórios e nome), `conffiles` existentes, permissões (executáveis, ícones da Área de Trabalho, maintainer scripts), constrói os `.deb` de verdade com `dpkg-deb`, checa world-writable, caminhos permitidos, executáveis e metadados.
3. **Políticas:** sem `testing/sid`/mistura com Debian puro, fontes Devuan Excalibur corretas, backports com `Pin-Priority: 100`, sem `trusted=yes`/insecure, sem `curl | sh`, sem `apt-mark hold`, sem `systemctl`, sem pacotes proibidos (`systemd*`, `snapd`, `flatpak`, PIM), `os-release` com `ID=kurani`/`INIT=sysvinit`, `dpkg-divert` presente, sem cópia de `overlay/`.
4. **Dry-run/smoke local:** `central-kurani --dry-run`, `kurani-magic-cmd --dry-run` (não executa), `kurani-doctor --text`, `init.d/zramswap status`.
5. **Smoke da ISO (se existir):** tamanho <= 2050 MB, ISO híbrida BIOS+UEFI (`xorriso -report_el_torito`), presença de kernel/initrd/squashfs/grub.cfg/manifest/policy, parâmetros `boot=live` e `username=kurani`, `sha256sum -c SHA256SUMS`.

### Smoke de boot em QEMU (`scripts/smoke-iso.sh`)

Extrai kernel e initrd da ISO e boota com `console=ttyS0`; espera o serviço SysVinit `kurani-bootcheck` gravar `KURANI_BOOT_OK init=init ...` no console serial. Falha em `Kernel panic`, em `KURANI_FAIL` (systemd como PID 1) ou em timeout. Usa KVM quando `/dev/kvm` está disponível.

---

## CI/CD (GitHub Actions)

Além do workflow do repositório APT citado acima, o arquivo `.github/workflows/build-iso.yml` cuida da ISO — jobs:

1. **verify** (`ubuntu-24.04`): instala `shellcheck`, `python3-yaml`, `dpkg-dev` e roda `scripts/verify-repo.sh --no-iso`.
2. **build-iso** (depende de `verify`): instala dependências do host, executa `scripts/build.sh`, confere tamanho (`make check-size MAX_ISO_MB=2050`), roda `verify-repo.sh --iso dist/kurani-amd64.iso`, publica os artefatos `kurani-amd64.iso`, `SHA256SUMS`, `packages.manifest`, `backports.policy` e os logs; em tags `v*` cria a GitHub Release.
3. **smoke-iso** (depende de `build-iso`): baixa a ISO e roda `scripts/smoke-iso.sh` em QEMU/KVM.

Dispara em `push` (main e tags `v*`), `pull_request` e `workflow_dispatch` (com opções `squash_comp` e `zstd_level`).

---

## Verificação local depois do build

```bash
sha256sum -c dist/SHA256SUMS
make smoke-iso
# ou manualmente:
qemu-system-x86_64 -m 2048 -enable-kvm -cdrom dist/kurani-amd64.iso -boot d
```

Dentro do sistema live:

```bash
ps -p 1 -o comm=          # deve mostrar "init" (SysVinit)
kurani-doctor --text
/etc/init.d/zramswap status
free -h
```

Gravar em pendrive:

```bash
sudo dd if=dist/kurani-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

---

## Solução de problemas

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| Falha ao baixar debootstrap/keyring | Espelho Devuan fora | Tente `DEVUAN_MIRROR=http://deb.devuan.org/merged` de novo |
| `debootstrap` reclama da chave | `gpgv` ausente no host | Instale `gpgv` |
| `dpkg -i` dos pacotes locais falha | Conflito de arquivo com pacote da lista | Veja o log da etapa 02; o dono do arquivo deve virar `dpkg-divert` ou sair da lista |
| Aborta com "systemd foi instalado" | Algum pacote puxou systemd | Remova o pacote de `config/packages.list` |
| ISO não dá boot em UEFI | Falta `grub-efi-amd64-bin`/`mtools` no host | Instale os pacotes e rode de novo |
| Sem rede no live | `network-manager` parado | `sudo /etc/init.d/network-manager start` |
| Login gráfico não aparece | Serviço `sddm` parado | `sudo /etc/init.d/sddm start`; veja `tail -f /var/log/syslog` |
| ISO > 2050 MB | Docs/locales não limpos ou pacote grande novo | Veja o log da etapa 03 e rode `make clean` |
| Desktop não abre a Central Kurani | `.desktop` sem execução | `chmod +x ~/Desktop/central-kurani.desktop` |
| Autologin não entra no Plasma | Sessão Wayland em vez de X11 | Ajuste `Session=` em `/etc/sddm.conf.d/10-kurani.conf` |

---

## Licença e créditos

Kurani (`kurani-next`) é um projeto comunitário inspirado no Kurumin (Carlos E. Morimoto).
Base Devuan GNU+Linux (Excalibur, derivada do Debian Trixie) — respeite as licenças dos pacotes distribuídos (GPL, BSD, etc.).
Wallpapers e logos do Kurani fornecidos pelo autor do projeto; confira as licenças antes de redistribuir.
