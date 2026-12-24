# Versões do Clover GNU/Linux

| Versão | Nome | Situação | Novidades |
|---|---|---|---|
| **27.1** | **Alfredo** | **Atual** | Base completa, ISO única SysVinit (`clover-amd64.iso`) com runit opcional pelo `clover-init`, loja KDE Discover (APT; Flatpak opcional), AM + AM-GUI para apps AppImage integrados à Central Clover, tema próprio do GRUB 2 com o wallpaper padrão escurecido, ferramentas em GTK 3 com tema nativo, KDE Plasma 6 original (Breeze, SDDM original) só com o logo Clover nos menus, tipografia alinhada (Noto Sans 10, 96 DPI, hinting leve, RGB), perfil Clover do Konsole, contraste discreto no Breeze, papel de parede do Plasma no SDDM (`clover-wallpaper-sync`), atualização sem reinstalar (`clover-migrate`), app Serviços do Brasil e metapacote `clover-cidadao`, temas GTK (Raspberry, Clover, Pop; claro e escuro), papéis de parede da comunidade em pacote extra, ajustes para PCs de 10 a 15 anos (zram lz4 75%, sysctl, zswap desligado, nowatchdog) e suporte a MacBooks e notebooks atuais (initramfs com applespi, bcm5974, hid-apple e apple-gmux, mais firmware MediaTek) |
| 28 | Beta | Próxima | A planejar |

## 27.1 "Alfredo"

- `os-release`, `lsb-release`, `issue`, `issue.net` e `motd`: `Clover GNU/Linux 27.1 (Alfredo)`; a próxima já é anunciada como `28 (Beta)`.
- Pacotes `.deb` com `Version: 27.1.0`.
- Identidade do Calamares: `Clover GNU/Linux 27.1 (Alfredo)`. A chave `slideshow` (`show.qml`, `slideshowAPI: 2`) traz 6 slides com o `clovertextlogo.png` e a fonte Zilla Slab (Google Fonts, OFL 1.1) apresentando a distro: init freedom (SysVinit/runit), KDE Plasma 6 e loja Discover, Central Clover, PCs antigos e notebooks atuais, e repositório assinado com `+clover1`.
- Som no SysVinit: `clover-base-config` instala `/etc/xdg/autostart/clover-audio.desktop` e `/usr/lib/clover/clover-audio-session`, que iniciam `pipewire`, `wireplumber` e `pipewire-pulse` na sessão do usuário (os pacotes só trazem unidades `systemd --user`). O applet de volume do Plasma (`plasma-pa`) e o `kcm_pulseaudio` passam a funcionar no boot.
- AM + AM-GUI: núcleo do AM (ivan-hc/AM, GPL-3.0-or-later; commit fixado em `opt/am/UPSTREAM`) no `clover-magic`, wrapper `/usr/local/bin/am` com `AMSYNC=1`, ferramenta `clover-am` (Python + GTK 3) e ação **Apps AppImage (AM + AM-GUI)** na Central Clover: instalar/atualizar e abrir o AM-GUI, atualizar todos os apps AppImage, abrir o AM no terminal e remover o AM-GUI. Dependências `libfuse2t64`, `file`, `xz-utils` e `desktop-file-utils` na ISO.
- Tema do GRUB 2: wallpaper padrão escurecido (`background.jpg` 1920x1080), logo do Clover, fontes Zilla Slab `.pf2`, menu/seleção/terminal em verde Clover, barra de timeout, `GRUB_DEFAULT=saved` (lembra a última entrada), `GRUB_DISABLE_OS_PROBER=false` e o mesmo tema na ISO live (`03-build-iso.sh`).
- Central Clover, Ajuda, Boas-vindas, Serviços, Recuperação e AM em Python + GTK 3, com o tema GTK nativo.
- KDE Plasma 6 original: Breeze e Breeze Dark do próprio KDE, SDDM original com tema Breeze. As mudanças no KDE são o logo `clover-logo.png` nos menus Kickoff, Kicker e Dashboard (os SVGs `start-here*` e os ícones dos applets do Breeze saem do caminho) e o papel de parede padrão (foto da comunidade Eduardo Bresciani) no desktop e na tela de login do SDDM (Breeze e Breeze Dark originais patcheados com `dpkg-divert`).
- Base diária do KDE: Dolphin, Konsole, Kate, Spectacle (`kde-spectacle`), Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, `kde-config-sddm`, miniaturas e impressão.
- Módulos do Sistema (KCM): `kscreen` (monitores), `powerdevil` (energia e bateria), `bluedevil` (Bluetooth), `kde-config-updates` (atualizações), `kgamma` (gamma/cor dos monitores) e `kde-config-gtk-style-preview`; `kde-config-flatpak` e `plasma-firewall` nas ações Flatpak e Firewall. As ações da Central apontam para os nomes certos (`kcm_kscreen`, `kcm_powerdevilprofilesconfig`, `kcm_updates`, `kcm_kgamma`).
- Loja de aplicativos: KDE Discover (`plasma-discover`, APT via PackageKit; `plasma-discover-backend-flatpak` junto com a ação Flatpak + Flathub). Atalho Clover Store na área de trabalho, ação na Central Clover e nas Boas-vindas, tópico na Ajuda e verificação no `clover-doctor`. Catálogo AppStream do Debian trixie com componente `org.devuan.devuan` via `clover-store-catalog` (build da ISO, `clover-migrate`, ação "Atualizar catálogo da Loja" e `clover-doctor`), para a Loja mostrar os aplicativos no Devuan.
- Sessão X11: `kwin-x11` no ISO e SDDM só com `plasmax11.desktop`; as sessões Wayland de `/usr/share/wayland-sessions` são desviadas para `*.clover-disabled` (`preinst`/`postrm` do `clover-base-config`).
- Tema Breeze para GTK 3: `breeze-gtk-theme` no ISO, `settings.ini` e `gtkrc` do skel em Breeze, `clover-look breeze/breeze-dark` e ações Breeze/Breeze Dark na Central Clover.
- Brasil no dia a dia: app Serviços do Brasil (`clover-brasil`) e metapacotes `clover-brasil`, `clover-trabalho`, `clover-financas` e `clover-cidadao` no repositório (português pt-BR, LibreOffice, fontes compatíveis com Word, HomeBank, KeePassXC, Chromium, Java, PDF Arranger, qpdf, OCRmyPDF, Simple Scan), ação OnlyOffice + Zoom por Flatpak e pasta de favoritos Brasil no Firefox ESR (`policies.json`).
- Tipografia e Konsole: fontconfig com hinting leve/RGB, GTK 3/4 globais, `kdeglobals` do skel com Noto Sans 10/96 DPI, perfil `Clover` com `CloverLowContrast` no Konsole, `clover-typography-sync` e `clover-desktop-sync` para perfis existentes.
- Breeze com contraste discreto no papel de parede (`plasmarc` via `dpkg-divert` em `breeze-light`/`breeze-dark`) e `clover-wallpaper-sync` para copiar o papel de parede do Plasma ao SDDM.
- Migração sem reinstalar: `clover-migrate [--check|--dry-run]` atualiza os pacotes, garante o repositório, sincroniza SDDM, tipografia, pastas XDG e perfil do Konsole e confere a versão.
- Base Debian/Devuan: `apt-listchanges`, `intel-microcode` e `amd64-microcode`.
- KDE: a página "Sobre este sistema" mostra o `clover-logo.png` (`/etc/xdg/kcm-about-distrorc` e `LOGO=clover-logo` no `os-release`).
- Repositório ampliado: `clover-devel` agora traz GCC/G++ e Clang/LLD, make, cmake, ninja, GDB, Rust (`rustc` e `cargo`), Python 3 com headers e Node.js/npm; novo `clover-multimedia` (VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp, GStreamer); novos `clover-vscode` e `clover-vscodium` (chave + fonte APT assinada deb822 da Microsoft e do VSCodium, ações na Central para instalar `code` e `codium` pelo APT).
- Editores fora do repositório: o `gh-pages` não guarda os `.deb` do VS Code/VSCodium; `build-repo.sh` recusa `code`/`codium` e qualquer `.deb` acima de 90 MB, e o APT baixa o editor direto dos repositórios oficiais assinados.
- Broadcom no Debian 13: a ação Wi-Fi Broadcom baixa `broadcom-sta-dkms_6.30.223.271-33_amd64.deb` de `deb.debian.org` com SHA256 verificado, instala por APT/DKMS com `linux-headers-amd64` e mantém `firmware-b43-installer` como alternativa.
- Temas: Raspberry e Raspberry Dark (estilo Pixel), Clover e Clover Dark (estilo Mint-Y), Pop e Pop Dark (estilo Pop!_OS), só GTK 3. O `clover-look` usa Breeze ou Breeze Dark do KDE (cores, Plasma e ícones).
- Init: ISO única `clover-amd64.iso` com SysVinit; `clover-init status | list | set sysvinit|runit` (OpenRC removido do projeto).
- Logo: `clover-logo.png` e SVG simbólico dinâmico. Papel de parede padrão: `clover-eduardo-bresciani-N-S75zDzW2c.jpg`, no Plasma e no SDDM (tema Breeze). Papéis de parede da comunidade no pacote extra `clover-wallpapers` (`clover-main.jpg` e 20 fotos do Unsplash).

## Como preparar a próxima versão (28 Beta)

1. Atualize o `VERSION`: `CLOVER_VERSION="28"`, `CLOVER_CODENAME="Beta"` e os campos da próxima versão.
2. Atualize `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd` e `etc/lsb-release` em `packaging/clover-base-config`.
3. Atualize `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc`.
4. Aumente o `Version:` em todos os `packaging/*/DEBIAN/control`.
5. Atualize o texto da versão em `central-clover`, `clover-help`, `clover-welcome` e `clover-doctor`.
6. Rode `bash scripts/verify-repo.sh --no-iso`.
