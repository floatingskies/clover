# Clover GNU/Linux

Clover é um Linux de mesa para o uso do dia a dia. A base é o Devuan Excalibur (Debian 13 sem systemd) com KDE Plasma 6, ajustes originais do KDE e ferramentas simples para as tarefas comuns.

O sistema continua perto do Devuan. O `apt`, os repositórios do Devuan e as ferramentas do Debian funcionam do jeito normal.

## O que vem nele

- **KDE Plasma 6**, leve e pronto para usar. Dolphin, Konsole, Kate, Spectacle, Gwenview, Okular, Ark, KCalc e os outros aplicativos do dia a dia estão lá. O visual é o Breeze original. As Configurações do Sistema têm todos os módulos: monitores (`kscreen`), energia e bateria (`powerdevil`), Bluetooth (`bluedevil`), atualizações, cor dos monitores, Flatpak e firewall.
- **Loja de aplicativos: KDE Discover.** Buscar, instalar, remover e atualizar programas pelos repositórios do Clover, Devuan e Debian (APT). Atalho na área de trabalho (Clover Store), na Central Clover e no menu de aplicativos. O catálogo AppStream vem do Debian trixie ajustado para o Devuan (`clover-store-catalog`), então a loja mostra os aplicativos. Apps do Flatpak também aparecem na loja depois que você ativa o Flatpak + Flathub.
- **Sessão X11 (kwin-x11), sem Wayland no SDDM.** O `kwin-x11` vem no ISO e o SDDM oferece só a sessão Plasma X11 (`plasmax11`); as sessões Wayland são removidas com `dpkg-divert`.
- **Trabalho e documentos.** A ação **Work and documents** da Central Clover instala LibreOffice (Writer, Calc, Impress e Draw), fontes compatíveis com Word (Carlito, Caladea e Liberation), HomeBank, KeePassXC, PDF Arranger, qpdf, OCRmyPDF com Tesseract, Simple Scan e utilitários Poppler. Funciona offline para qualquer país e idioma: o inglês já vem no LibreOffice e o pacote de português está incluído. O Firefox ESR traz a pasta de favoritos **Work & Study** (Google, Gmail, Drive, Maps, Wikipedia, GitHub, Stack Overflow e YouTube), sem foco em um só país. Apps fora do Debian (ONLYOFFICE e Zoom) entram por Flatpak em um clique.
- **Programar, assistir e ouvir no repositório.** O repositório do Clover traz `clover-devel` (compiladores GCC/G++ e Clang/LLD, make, cmake, ninja, GDB, Rust com `rustc` e `cargo`, Python 3 com headers, Node.js/npm, git, jq, shellcheck), `clover-multimedia` (VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp e plugins do GStreamer), `clover-vscode` (repositório oficial assinado da Microsoft para instalar o VS Code pelo APT) e `clover-vscodium` (repositório oficial assinado do VSCodium para o editor livre, sem telemetria). Tudo aparece na Central Clover e se atualiza com `apt upgrade`.
- **Init SysVinit, com runit opcional.** Uma ISO só (`clover-amd64.iso`), que inicia com SysVinit. Depois de instalar, `clover-init set runit` troca o init para o próximo boot e cria uma entrada no GRUB para ele. A entrada normal do GRUB sempre inicia o SysVinit, então não há risco de ficar sem boot.
- **Tipografia alinhada e papel de parede no login.** Fonte Noto Sans 10 em 96 DPI, hinting leve e RGB subpixel iguais em KDE, GTK 3/4, Konsole e Firefox. O perfil **Clover** do Konsole tem contraste baixo. `clover-wallpaper-sync` copia o papel de parede atual do Plasma para a tela de login do SDDM (tema Breeze).
- **Atualização e migração sem reinstalar.** `clover-migrate` garante o repositório assinado, roda `apt full-upgrade`, sincroniza o fundo do SDDM, aplica tipografia/pastas XDG/perfil do Konsole aos usuários existentes (sem sobrescrever preferências) e confere a versão no final.
- **Central Clover** (`central-clover`). Uma janela para hardware, software e sistema: drivers NVIDIA, pilha gráfica, firmware, Wi-Fi Broadcom, escolha de kernel, zram, TRIM, bateria, LibreOffice, codecs, Flatpak, Steam, atualização e mais. Cada ação mostra o comando antes de rodar e grava log em `/var/log/clover/`.
- **Mais leve em computadores antigos.** Ajustado para PCs e notebooks de 10 a 15 anos: zram com lz4, ajustes de memória, watchdog desligado, Baloo desligado e uma entrada de boot com `nomodeset` para placas antigas. O kernel LTS fica no GRUB.
- **Suporte a muito hardware.** Firmware para Wi-Fi Intel, Realtek, Atheros, MediaTek e Broadcom, e drivers para placas gráficas antigas e novas. Em MacBooks, o teclado, o touchpad, a luz da tela e o vídeo funcionam desde o início do boot. As teclas F1 a F12 funcionam sem segurar `fn`.
- **Primeiro boot fácil.** Teclado US, UTC e `en_US.UTF-8` são o padrão. Você muda o idioma e o teclado no instalador ou depois nas Configurações. O instalador não impõe regra nenhuma de senha.
- **Tema Breeze para GTK 3.** O `breeze-gtk-theme` vem no ISO e os aplicativos GTK 3 (e as ferramentas do Clover) seguem o KDE Breeze ou o Breeze Dark. Três temas extras claros e escuros (Raspberry, Clover e Pop) ficam disponíveis com `clover-look`. O pacote base traz 37 papéis de parede do Clover (fotos do Unsplash, imagens MIUI 12.5 Stock e imagens do projeto como Islands, Forest, Matterhorn 2 e Matterhorn 3 a 6 wide), todos no seletor do Plasma com nome, autor e licença; o padrão é a foto de Dan Lazar, no Plasma e na tela de login do SDDM.
- **Ferramentas do Clover:** `central-clover`, `clover-welcome`, `clover-help`, `clover-services`, `clover-init`, `clover-look`, `clover-doctor`, `clover-rescue`, `clover-install`, `clover-update`, `clover-desktop-sync`, `clover-migrate`, `clover-typography-sync` e `clover-wallpaper-sync`. Todas também funcionam no terminal com `--text` ou `--dry-run`.
- **Repositório APT do Clover**, assinado, em `https://floatingskies.github.io/clover/debian` (`excalibur main`), já configurado no sistema instalado.
- **Versão:** 27.1 "Alfredo". A próxima será a 28 "Beta".

## Baixar

| Arquivo | O que é |
|---|---|
| `clover-amd64.iso` | ISO live e de instalação, SysVinit (runit opcional), BIOS e UEFI |

A ISO inicia em BIOS e UEFI a partir do mesmo arquivo (híbrida). Grave em um pendrive com `dd`, por exemplo:

```bash
sudo dd if=clover-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

## Compilar a ISO

Você precisa de Debian ou Devuan com as ferramentas de build. No próprio Debian ou Devuan:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools grub-pc-bin grub-efi-amd64-bin fdisk parted
sudo make build          # dist/clover-amd64.iso
make verify              # confere pacotes, políticas, ferramentas e a ISO
make smoke-iso           # inicia a ISO no QEMU até o marcador do init
```

## Atualizar uma instalação existente

Para atualizar o Clover sem reinstalar (seus arquivos e programas ficam):

```bash
sudo clover-migrate            # atualiza os pacotes e sincroniza o desktop
clover-migrate --check         # mostra a versão atual e o estado do repositório
clover-migrate --dry-run       # mostra os comandos, sem executar
```

O comando garante o repositório assinado, roda `apt full-upgrade`, mantém o fundo do SDDM com o papel de parede do Plasma e aplica a tipografia, as pastas XDG e o perfil do Konsole aos usuários existentes, sem sobrescrever preferências.

## Configurar o repositório APT em um sistema existente

```bash
sudo wget -O /usr/share/keyrings/clover-archive-keyring.gpg \
  https://floatingskies.github.io/clover/clover-archive-keyring.gpg
sudo wget -O /etc/apt/sources.list.d/clover.list \
  https://floatingskies.github.io/clover/clover.list
sudo apt update
sudo apt install clover-repo clover-apt-guard
```

## Organização do projeto

```text
config/      lista de pacotes, fontes do Devuan e backports, pinning
packaging/   pacotes .deb do Clover e metapacotes (desktop, extras, gaming, devel, design, multimedia, vscode, vscodium, rescue)
repo/        chave pública e clover.list do repositório APT
upstream/    regras e patches para pacotes do upstream (nano, fastfetch, htop, tmux, tree)
scripts/     build da ISO, dos pacotes e do repositório, verificação e smoke test
docs/        documentação
.github/     workflows do GitHub Actions
Makefile     build, verify, check-size, smoke-iso, repo, clean
```

## Documentação

- [Propósito e filosofia](docs/proposito.md)
- [Recursos](docs/features.md)
- [Versões](docs/versoes.md)
- [Arquitetura e pacotes](docs/arquitetura.md)
- [Build da ISO e testes](docs/build.md)
- [Repositório APT e rebuilds upstream](docs/repositorio-apt.md)
- [CI/CD](docs/ci-cd.md)
- [Solução de problemas](docs/solucao-de-problemas.md)

## Licença e créditos

Projeto da comunidade, inspirado no Kurumin (Carlos E. Morimoto) e no trabalho das comunidades Devuan, Debian, Linux Mint e Pop!_OS. Base: Devuan GNU+Linux (Excalibur, derivado do Debian Trixie). Valem as licenças dos pacotes distribuídos. Os logos e papéis de parede do Clover são do autor do projeto. As fotos extras vêm do Unsplash, sob a Unsplash License, e as imagens MIUI vêm do MIUI 12.5 Stock, sob a licença MIUI Stock.
