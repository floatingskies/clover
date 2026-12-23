# Kurani (kurani-next)

Imagem ISO bootável (Live/Install) do **Kurani**, herdeiro espiritual do Kurumin.
Base: **Devuan Excalibur 6** (= Debian 13 Trixie sem systemd) com **SysVinit como padrão**, **sem systemd**, e **KDE Plasma 6 enxuto**.

- Tamanho alvo: ~1,94 GB (limite máximo de **2,0 GB**).
- **SysVinit** (PID 1 = `/sbin/init`), `eudev` e `elogind` — igual ao Devuan e na mesma linha do MX Linux.
- Sem telemetria, sem snap, sem flatpaks pré-instalados.
- Flatpak/Flathub pré-configurado apenas como suporte (instalação sob demanda).
- "Alma do Kurani": **Central Kurani** (Ícones Mágicos didáticos), **Ajuda rápida**, **Central de serviços SysVinit**, **Boas-vindas no primeiro login**, otimizações para hardware modesto, visual azul/cinza e instalador guiado.

---

## Por que Devuan Excalibur?

O Debian 13 Trixie oficial depende do systemd. Para uma distro genuinamente **sem systemd e com SysVinit**, a base correta é o **Devuan Excalibur 6**:
é o próprio Debian Trixie reconstruído sem systemd (sysvinit, eudev, elogind, sem `systemd`, `systemd-sysv` ou `libpam-systemd`).
Assim o Kurani herda os pacotes do Trixie (KDE Plasma 6.3, kernel 6.12 LTS, Firefox ESR, PipeWire) e mantém o init tradicional.

> O backports usado é o `excalibur-backports` (mesmo papel do antigo `trixie-backports`).

---

## Estrutura do repositório

```text
.
├── .github/
│   └── workflows/
│       └── build-iso.yml          # Pipeline completo de build no GitHub Actions
├── config/
│   ├── packages.list              # Lista enxuta de pacotes APT (sem systemd)
│   ├── sources.list               # Devuan Excalibur + non-free-firmware
│   ├── excalibur-backports.list   # Repositório backports (base Trixie)
│   └── apt-preferences            # Pinning do backports (prioridade 100)
├── overlay/
│   ├── etc/
│   │   ├── os-release             # Branding "Kurani" (ID_LIKE devuan debian, INIT=sysvinit)
│   │   ├── sysctl.d/99-kurani.conf
│   │   ├── default/zramswap       # zram com 50% da RAM e zstd
│   │   ├── init.d/zramswap        # Serviço SysVinit do zram (sem systemd)
│   │   ├── sudoers.d/kurani-live  # sudo sem senha no live
│   │   ├── live/config.conf.d/    # usuário live "kurani"
│   │   ├── sddm.conf.d/           # SDDM com login automático do live (X11)
│   │   ├── xdg/baloofilerc        # sem indexação pesada
│   │   ├── flatpak/remotes.d/     # Flathub pré-configurado (sem flatpak instalado)
│   │   └── skel/
│   │       ├── Desktop/central-kurani.desktop
│   │       ├── Desktop/kurani-install.desktop
│   │       ├── Desktop/kurani-help.desktop
│   │       ├── .config/autostart/kurani-welcome.desktop  # boas-vindas (1x)
│   │       ├── .config/kwinrc     # KWin otimizado para baixo consumo
│   │       └── .config/plasma-org.kde.plasma.desktop-appletsrc
│   ├── usr/local/bin/
│   │   ├── central-kurani         # GUI didática dos "Ícones Mágicos"
│   │   ├── kurani-magic-cmd       # Mostra o comando e executa no Konsole
│   │   ├── kurani-services        # Gerenciador de serviços SysVinit (GUI)
│   │   ├── kurani-help            # Ajuda rápida em PT-BR (GUI)
│   │   ├── kurani-welcome         # Boas-vindas do primeiro login
│   │   └── kurani-install         # Instalador guiado (kdialog + parted + rsync + grub)
│   └── usr/share/
│       ├── applications/          # atalhos no menu (Central, Instalar, Ajuda, Serviços)
│       ├── backgrounds/kurani/    # Papel de parede e logotipo em SVG
│       └── icons/hicolor/scalable/apps/kurani-logo.svg
├── scripts/
│   ├── 01-debootstrap.sh          # debootstrap do Devuan Excalibur (minbase, SysVinit)
│   ├── 02-chroot-setup.sh         # APT, locales, pacotes, update-rc.d e limpeza
│   ├── 03-build-iso.sh            # SquashFS zstd + kernel/initrd + ISO híbrida BIOS+UEFI
│   └── build.sh                   # Orquestrador principal (root + trap de umount)
├── Makefile                       # make build, make clean, make check-size
└── README.md
```

---

## Requisitos

- Debian/Ubuntu (ou derivado) em `amd64`, com acesso root.
- Pacotes do host:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv \
    xorriso squashfs-tools zstd mtools dosfstools \
    grub-pc-bin grub-efi-amd64-bin grub-common fdisk parted
```

- Espaço em disco: ~10 GB livres em `/tmp` (diretório de trabalho padrão).
- Internet para baixar os pacotes do espelho Devuan (`deb.devuan.org`).

> O `debootstrap` do Devuan é baixado e extraído automaticamente pela etapa 01 em `/tmp/kurani-build/devuan-debootstrap`. Não é preciso instalá-lo no host. A chave `devuan-archive-keyring` é copiada temporariamente para `/usr/share/keyrings` e removida ao final da etapa.

---

## Como construir

```bash
# Build completo (root necessário)
sudo make build
# ou
sudo bash scripts/build.sh
```

A ISO sai em `dist/kurani-next-1.0-amd64.iso` com o arquivo `.sha256` ao lado.
Os logs de cada etapa ficam em `/tmp/kurani-build/logs/`.

### Atalhos do Makefile

| Alvo | O que faz |
|------|-----------|
| `make build` | Constrói a ISO completa e verifica o tamanho |
| `make clean` | Desmonta o chroot e apaga `/tmp/kurani-build` e `dist/*.iso` |
| `make check-size` | Verifica se a ISO está dentro do limite de 2,0 GB |
| `make shellcheck` | Valida a sintaxe dos scripts (`bash -n`, `sh -n` e shellcheck se instalado) |
| `make help` | Lista os alvos |

### Variáveis de ambiente

| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `KURANI_WORK` | `/tmp/kurani-build` | Diretório de trabalho (chroot, ISO temporária, logs) |
| `KURANI_DIST` | `./dist` | Diretório de saída da ISO |
| `DEVUAN_MIRROR` | `http://deb.devuan.org/merged` | Espelho Devuan |
| `DEVUAN_SUITE` | `excalibur` | Suíte Devuan (base Trixie) |
| `KURANI_SQUASH_COMP` | `zstd` | Compressão do SquashFS: `zstd` ou `xz` (com BCJ x86) |
| `KURANI_ZSTD_LEVEL` | `19` | Nível de compressão zstd |
| `KURANI_SQUASH_BLOCK` | `1M` | Tamanho de bloco do SquashFS |
| `KURANI_ISO_NAME` | `kurani-next-1.0-amd64.iso` | Nome do arquivo ISO |
| `KURANI_MAX_ISO_BYTES` | `2000000000` | Limite máximo em bytes (2,0 GB) |

Exemplo com `xz -Xbcj x86` (mais lento, às vezes um pouco menor):

```bash
sudo KURANI_SQUASH_COMP=xz make build
```

---

## O que cada etapa faz

### `scripts/01-debootstrap.sh`

1. Baixa do espelho Devuan o pacote `debootstrap` (com os scripts de suíte do Devuan) e o `devuan-keyring`; extrai os dois em `$KURANI_WORK`.
2. Executa `debootstrap --variant=minbase --arch=amd64 --components=main excalibur` (o script do Devuan já inclui `devuan-keyring` e `sysvinit-core` no minbase).
3. Copia `config/sources.list` (Excalibur + updates + security + non-free-firmware).
4. Copia `config/excalibur-backports.list` para `/etc/apt/sources.list.d/`.
5. Copia `config/apt-preferences` para `/etc/apt/preferences.d/99-backports` (pin 100, `release n=excalibur-backports`).
6. Aplica o `overlay/` e ajusta permissões (sudoers, `/etc/init.d/zramswap`, scripts e `.desktop`).

### `scripts/02-chroot-setup.sh`

1. Monta `/proc`, `/sys`, `/dev`, `/dev/pts` e `/run` (desmontagem garantida com `trap`).
2. Instala os pacotes de `config/packages.list` com `--no-install-recommends`: **SysVinit, eudev, elogind, polkitd, dbus**, KDE Plasma 6 enxuto, PipeWire, live-boot/live-config-sysvinit, firmwares.
3. **Verifica o init:** aborta se `systemd` estiver instalado ou se faltar `sysvinit-core`/`live-config-sysvinit`.
4. Configura locales **apenas** `pt_BR.UTF-8` e `en_US.UTF-8`, teclado `br`.
5. Habilita serviços com `update-rc.d` (SysVinit): `network-manager`, `sddm`, `zramswap`, `live-config`. Desativa `networking` (o NetworkManager cuida da rede).
6. Remove qualquer resquício de `snapd`/`flatpak`.
7. Limpa: `apt autoremove --purge`, `apt clean`, listas do APT, caches, logs, man pages, docs (mantém apenas `copyright`), locales extras, `machine-id`.

### `scripts/03-build-iso.sh`

1. Gera `live/filesystem.squashfs` com `-comp zstd -Xcompression-level 19`.
2. Copia o kernel e o initrd mais recentes para `/live/vmlinuz` e `/live/initrd.img`.
3. Cria `boot/grub/grub.cfg` com:
   - Kurani Live normal (`boot=live components username=kurani quiet splash`)
   - Modo compatibilidade (`nomodeset`)
   - Modo depuração
4. Empacota com `grub-mkrescue` + `xorriso` → **ISO híbrida BIOS + UEFI**.
5. Gera `SHA256` e verifica o limite de 2,0 GB.

> Para bootar no PC: grave a ISO com `dd` ou use Ventoy. O pendrive aparece como CD/DVD
> e o sistema sobe direto para o KDE Plasma com o usuário live `kurani`.

---

## Usabilidade: o que foi feito para ser fácil

### Central Kurani (Ícones Mágicos)
Acessível pelo ícone na Área de Trabalho e no menu de aplicativos.
Cada ação abre três escolhas: **Ver no terminal e executar**, **Apenas ver o comando** ou **Cancelar**.
O `kurani-magic-cmd` mostra o comando real no Konsole e depois executa com `sudo`, ensinando como o Debian/Devuan funciona.

| Ação | Comando real (resumo) |
|------|------------------------|
| Drivers NVIDIA | `apt-get install -y -t excalibur-backports nvidia-driver firmware-misc-nonfree` (fallback sem backports) |
| Firmwares extras | `apt-get install -y firmware-linux firmware-linux-nonfree firmware-misc-nonfree firmware-iwlwifi firmware-realtek firmware-atheros` |
| Codecs de multimídia | `apt-get install -y ffmpeg vlc gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav gstreamer1.0-alsa` |
| zram | configura `ALGO=zstd PERCENT=50 PRIORITY=100`, `update-rc.d zramswap defaults` e `/etc/init.d/zramswap restart` |
| Flatpak + Flathub | `apt-get install -y flatpak` + `flatpak remote-add --if-not-exists flathub ...` |
| Steam e Lutris | Flatpak: `com.valvesoftware.Steam` e `net.lutris.Lutris` (o Steam não está nos repositórios do Debian/Devuan) |
| Kernel backports | `apt-get install -y -t excalibur-backports linux-image-amd64 linux-headers-amd64 firmware-linux` + `update-grub` |
| Atualizar sistema | `apt update && apt upgrade -y && apt autoremove --purge -y && apt clean` |
| Limpar sistema | `apt autoremove --purge -y && apt clean` + limpeza de listas e temporários |
| Serviços (SysVinit) | abre o `kurani-services` (status/start/stop/restart/habilitar) |
| Sobre / informações | mostra SO, init (SysVinit), desktop, kernel, uptime, memória e disco |

### Ajuda rápida (`kurani-help`)
Ícone na Área de Trabalho e no menu. Explica em PT-BR, sem internet: internet/Wi-Fi, instalar programas, atualizar sistema/kernel, **serviços e init (SysVinit, sem systemd)**, drivers/zram, instalação no disco e atalhos/dicas.

### Boas-vindas (`kurani-welcome`)
Abre uma única vez no primeiro login (autostart) com atalhos: Central Kurani, Instalar Kurani, Ajuda rápida e conectar à internet.
Para mostrar de novo: apague `~/.config/kurani-welcome.done`.

### Central de serviços SysVinit (`kurani-services`)
Lista todos os serviços de `/etc/init.d` com estado (ativo/parado) e se estão habilitados no boot. Permite status, iniciar, parar, reiniciar, ativar/desativar no boot — tudo mostrando o comando real no Konsole. É o "systemctl" clicável do Kurani, sem systemd.

### Extras do desktop
- Ícones na Área de Trabalho: Central Kurani, Instalar Kurani, Ajuda do Kurani.
- Barra inferior com menu à esquerda, ícones fixos (Dolphin, Konsole, Firefox, Configurações), bandeja e relógio.
- Programas úteis já incluídos para uso imediato: Ark (zip), Okular (PDF), KCalc, KFind, Kate, Dolphin, Konsole, Firefox ESR.
- Wi-Fi com `wpasupplicant` + `iw` + `plasma-nm`; rede a cabo automática pelo NetworkManager.
- Som com PipeWire + WirePlumber + `pipewire-alsa` + `plasma-pa`.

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
| `systemd-sysusers` | `adduser` / `useradd` |
| `systemctl poweroff` | `poweroff` / `shutdown -h now` |

- O zram usa o serviço `/etc/init.d/zramswap` do overlay (o pacote `zram-tools` do Debian só traz unidade systemd).
- O `sddm` e o `network-manager` do Devuan Excalibur já trazem scripts `/etc/init.d/`.
- O live usa `live-config-sysvinit` (`/etc/init.d/live-config`).

---

## Hardware modesto

- **zram**: `overlay/etc/default/zramswap` com `ALGO=zstd`, `PERCENT=50`, `PRIORITY=100`; ativado por `/etc/init.d/zramswap` e habilitado no boot por `update-rc.d`.
- **sysctl**: `vm.swappiness=100` (swap é zram, comprimida na RAM), `vm.vfs_cache_pressure=50`.
- **KWin**: sem blur, sem transparência, sem animações lentas (`overlay/etc/skel/.config/kwinrc`).
- **Baloo**: indexação desligada (`overlay/etc/xdg/baloofilerc`).

---

## Visual clássico modernizado

- Papel de parede e logotipo em SVG: `overlay/usr/share/backgrounds/kurani/`.
- Layout do Plasma em `overlay/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc`:
  barra inferior, menu Kickoff à esquerda, gerenciador de tarefas, bandeja e relógio.
- Cores em tons de azul e cinza, remetendo ao Kurumin original.
- SDDM com tema Breeze e login automático do usuário live `kurani` (X11: `plasmax11.desktop`).

---

## Live Boot e instalação

- Pacotes `live-boot`, `live-config`, `live-config-sysvinit` e `live-tools`.
- Usuário live `kurani` (sem senha), com `sudo` sem senha via `/etc/sudoers.d/kurani-live`.
- Instalação no disco pelo ícone **Instalar Kurani** (`kurani-install`):
  1. Escolhe o disco de destino (aviso de apagamento).
  2. GPT + ESP FAT32 (512 MB) + raiz ext4.
  3. Copia o sistema com `rsync -aAXH`.
  4. Gera `/etc/fstab` por UUID.
  5. Remove resíduos do live (sudoers, autologin, config do live-config, `/etc/init.d/live-config`, boas-vindas).
  6. Define hostname e nova senha do usuário `kurani`.
  7. Regera initramfs e reativa serviços com `update-rc.d` (network-manager, sddm, zramswap).
  8. Instala GRUB para UEFI e/ou BIOS e roda `update-grub`.

> O instalador apaga **todo** o disco escolhido. Faça backup antes.

---

## CI/CD (GitHub Actions)

Arquivo: `.github/workflows/build-iso.yml`.

- Roda em `ubuntu-24.04` a cada `push` em `main`, tags `v*`, pull request e `workflow_dispatch`.
- Instala as dependências do host (`curl`, `wget`, `xz-utils`, `gpgv`, `xorriso`, `squashfs-tools`, `zstd`, `mtools`, `grub-*`).
- Valida a sintaxe dos scripts (`make shellcheck`, incluindo os scripts `sh` do SysVinit).
- Constrói a ISO com `scripts/build.sh` (parâmetros `squash_comp` e `zstd_level` via `workflow_dispatch`).
- Verifica o limite de 2,0 GB (`make check-size`).
- Publica:
  - artefato `kurani-next-iso` (ISO + `.sha256`, retenção de 30 dias);
  - artefato `build-logs` (logs das 3 etapas);
  - **GitHub Release** com a ISO quando o push é uma tag `v*`.

Para disparar manualmente: aba **Actions** → **Build Kurani ISO** → **Run workflow**.

---

## Verificação local depois do build

```bash
sha256sum -c dist/kurani-next-1.0-amd64.iso.sha256
isoinfo -i dist/kurani-next-1.0-amd64.iso -d | head    # híbrida: BIOS + UEFI
qemu-system-x86_64 -m 2048 -enable-kvm -cdrom dist/kurani-next-1.0-amd64.iso \
    -boot d -nic user,model=e1000
```

Dentro do sistema live, para confirmar o init:

```bash
ps -p 1 -o comm=          # deve mostrar "init" (SysVinit)
ls /etc/init.d/           # serviços SysVinit
/etc/init.d/zramswap status
free -h
```

Ou grave em um pendrive:

```bash
sudo dd if=dist/kurani-next-1.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

---

## Solução de problemas

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| Falha ao baixar debootstrap/keyring | Espelho Devuan fora ou bloqueado | Tente `DEVUAN_MIRROR=http://deb.devuan.org/merged` de novo ou outro espelho listado em deb.devuan.org |
| `debootstrap` reclama da chave | `gpgv` ausente no host | Instale `gpgv` |
| Erro de pacote não encontrado | Nome de pacote mudou no Excalibur | Ajuste `config/packages.list` |
| Aborta com "systemd foi instalado" | Algum pacote puxou systemd | Veja o log da etapa 02 e remova o pacote da lista |
| ISO não dá boot em UEFI | Falta `grub-efi-amd64-bin`/`mtools` no host | Instale os pacotes e rode de novo |
| Sem rede no live | `network-manager` não habilitado | `sudo /etc/init.d/network-manager start` |
| Login gráfico não aparece | Serviço `sddm` parado | `sudo /etc/init.d/sddm start`; veja `tail -f /var/log/syslog` |
| ISO > 2,0 GB | Docs/locales não limpos | Verifique o log da etapa 02 e rode `make clean` |
| Desktop não abre a Central Kurani | `.desktop` sem permissão de execução | `chmod +x ~/Desktop/central-kurani.desktop` |
| Autologin não entra no Plasma | Sessão Wayland em vez de X11 | Ajuste `Session=` em `/etc/sddm.conf.d/10-kurani.conf` |

---

## Licença e créditos

Kurani (`kurani-next`) é um projeto comunitário inspirado no Kurumin (Carlos E. Morimoto).
Base Devuan GNU+Linux (Excalibur, derivada do Debian Trixie) — respeite as licenças dos pacotes distribuídos (GPL, BSD, etc.).
