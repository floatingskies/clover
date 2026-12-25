# Versões do Clover GNU/Linux

| Versão | Nome | Situação | Novidades |
|---|---|---|---|
| **26.12.1** | **Alfredo** | **Atual** | Hotfix do GRUB 2: fundo `Bamboo` editado em JPEG baseline SOF0 4:2:0 (luma 2x2, chroma 1x1), corrigindo `jpeg: sampling method not supported`; tema estilo Manjaro com logo Clover, painel translúcido, seleção teal do Breath, barra de timeout e atalhos. O splash do Breath e o SDDM também usam o `Bamboo` editado, com o logo do Clover maior no splash. Esquemas de cor e estilos Plasma `CloverBreath`/`CloverBreathDark` passam a usar exatamente as cores originais do Manjaro Breath (BreathLight/BreathDark). Ícones de Central, Ajuda, Recuperação e Instalar no desktop/menu trocados para ícones Breeze coloridos; migração de atalhos e esquema de cor pelo `clover-desktop-sync`/`clover-migrate`. Versão 26.12.1 (Alfredo) em pacotes, GRUB, Calamares, ferramentas e docs |
| 26.12.0 | Alfredo | Lançamento base | Base completa, ISO única SysVinit (`clover-amd64.iso`) com runit opcional pelo `clover-init`, loja KDE Discover (APT; Flatpak opcional), AM + AM-GUI para apps AppImage integrados à Central Clover, tema próprio do GRUB 2 com o wallpaper padrão escurecido, ferramentas em GTK 3 com tema nativo, KDE Plasma 6 com o tema Manjaro Breath adaptado (Clover Breath (no 26.12.1 migrado para as cores originais do Breath), ícones Breeze com logo do Clover, decoração Breeze, tema GTK Breath), SDDM original, tipografia alinhada (Noto Sans 10, 96 DPI, hinting leve, RGB), perfil Clover do Konsole, contraste discreto no Breeze, papel de parede do Plasma no SDDM (`clover-wallpaper-sync`), atualização sem reinstalar (`clover-migrate`), 37 papéis de parede do Clover e wallpapers do Manjaro Breath (Bamboo padrão, Bamboo at Night, North, Foreland) no pacote base, temas GTK (Raspberry, Clover, Pop; claro e escuro), ajustes para PCs de 10 a 15 anos (zram lz4 75%, sysctl, zswap desligado, nowatchdog) e suporte a MacBooks e notebooks atuais (initramfs com applespi, bcm5974, hid-apple e apple-gmux, mais firmware MediaTek) |
| 26.12.x | Alfredo | Hotpatches | Correções e ajustes de dezembro de 2026 (`26.12.1`, `26.12.2`, ...) |

## Esquema de versão `AA.MM.x`

O Clover usa versão baseada em ano e mês, com hotpatch:

- `AA` = dois últimos dígitos do ano (2026 -> `26`).
- `MM` = mês de lançamento (dezembro -> `12`).
- `x` = hotpatch: `0` no primeiro lançamento do mês e `1`, `2`, ... nas correções seguintes do mesmo mês.
- Exemplos: `26.12.0` (primeiro lançamento de dezembro de 2026), `26.12.1` (hotpatch de dezembro), `27.01.0` (primeiro lançamento de janeiro de 2027).
- Pacotes `.deb`, `VERSION`, `os-release` e textos usam a mesma versão (`26.12.1`).

## 26.12.1 "Alfredo"

- Hotfix do GRUB 2: corrige `error: jpeg: sampling method not supported`. O `background.jpg` do tema agora é o wallpaper `Bamboo` editado (1920x1080), salvo como JPEG baseline (SOF0) com amostragem 4:2:0 segura para o decodificador do GRUB (luma 2x2, croma 1x1).
- GRUB 2 no estilo Manjaro, com assets do Clover: logo do Clover, fontes Zilla Slab `.pf2`, painel translúcido, seleção teal do Breath, barra de timeout, atalhos de teclado, `GRUB_DEFAULT=saved`, `GRUB_DISABLE_OS_PROBER=false` e o mesmo tema na ISO live.
- Bamboo editado também no SDDM (`/usr/share/sddm/themes/breeze/Bamboo.jpg`) e no fundo do splash do Plasma (`background.png` 1920x1080), com o logo do Clover maior no `Splash.qml` (`gridUnit * 6`).
- Clover Breath usa as cores originais do Manjaro Breath: `CloverBreath` = BreathLight, `CloverBreathDark` = BreathDark (arquivos completos), e os estilos Plasma `CloverBreathLight`/`CloverBreathDark` também usam as cores originais do Breath. O `clover-desktop-sync` reaplica o esquema Clover Breath atual em perfis existentes.
- Ícones do desktop/menu: Central (`preferences-system`), Ajuda (`help-contents`), Recuperação (`drive-harddisk`) e Instalar (`system-software-install`) usam ícones Breeze coloridos; atalhos antigos com o logo do Clover são migrados pelo `clover-desktop-sync`.
- Calamares: branding usa `clover-wordmark.png` (sem Tux), `clover-logo.png` novo, cores teal originais do Breath e apresentação em 6 telas com o wordmark, recursos, Yogurt e dicas úteis.
- Yogurt (`clover-yogurt`): novo gerenciador de pacotes APT com CLI (`yogurt search/info/list/update/upgrade/install/remove/purge/autoremove/clean/doctor`, `--dry-run`) e GUI GTK 3 (`yogurt-gui`), com ação na Central Clover e entrada no menu.
- `os-release`, `lsb-release`, `issue`, `issue.net`, `motd`, `VERSION`, pacotes `.deb`, Calamares, GRUB, ferramentas e docs em `26.12.1 (Alfredo)`; próximo hotpatch: `26.12.2`.

## 26.12.0 "Alfredo"

- `os-release`, `lsb-release`, `issue`, `issue.net` e `motd`: `Clover GNU/Linux 26.12.0 (Alfredo)`; o próximo hotpatch é anunciado como `26.12.1`.
- Pacotes `.deb` com `Version: 26.12.0`.
- Identidade do Calamares: `Clover GNU/Linux 26.12.0 (Alfredo)`. A chave `slideshow` (`show.qml`, `slideshowAPI: 2`) traz 6 slides com o `clovertextlogo.png` e a fonte Zilla Slab (Google Fonts, OFL 1.1) apresentando a distro: init freedom (SysVinit/runit), KDE Plasma 6 e loja Discover, Central Clover, PCs antigos e notebooks atuais, e repositório assinado com `+clover1`.
- Som no SysVinit: `clover-base-config` instala `/etc/xdg/autostart/clover-audio.desktop` e `/usr/lib/clover/clover-audio-session`, que iniciam `pipewire`, `wireplumber` e `pipewire-pulse` na sessão do usuário (os pacotes só trazem unidades `systemd --user`). O applet de volume do Plasma (`plasma-pa`) e o `kcm_pulseaudio` passam a funcionar no boot.
- AM + AM-GUI: núcleo do AM (ivan-hc/AM, GPL-3.0-or-later; commit fixado em `opt/am/UPSTREAM`) no `clover-magic`, wrapper `/usr/local/bin/am` com `AMSYNC=1`, ferramenta `clover-am` (Python + GTK 3) e ação **Apps AppImage (AM + AM-GUI)** na Central Clover: instalar/atualizar e abrir o AM-GUI, atualizar todos os apps AppImage, abrir o AM no terminal e remover o AM-GUI. Dependências `libfuse2t64`, `file`, `xz-utils` e `desktop-file-utils` na ISO.
- Tema do GRUB 2: wallpaper padrão Bamboo escurecido (`background.jpg` 1920x1080), logo do Clover, fontes Zilla Slab `.pf2`, menu/seleção/terminal em verde Clover, barra de timeout, `GRUB_DEFAULT=saved` (lembra a última entrada), `GRUB_DISABLE_OS_PROBER=false` e o mesmo tema na ISO live (`03-build-iso.sh`).
- Central Clover, Ajuda, Boas-vindas, Serviços, Recuperação e AM em Python + GTK 3, com o tema GTK nativo.
- KDE Plasma 6 com **Manjaro Breath adaptado (Clover Breath) como padrão**: esquemas e estilos Plasma `CloverBreath` / `CloverBreathDark` com verde Clover, look-and-feel `org.clover.breath*` e `org.manjaro.breath*`, temas GTK `Breath` / `Breath-Dark`, ícones Breeze/Breeze Dark patcheados com `dpkg-divert` e o logo `clover-logo.png` nos menus Iniciar, decoração Breeze, logo do Clover na tela de abertura e KDE Discover no lugar do Pamac. Os temas Breath originais também ficam instalados. O papel de parede padrão é o Bamboo (Manjaro Breath), no desktop e na tela de login do SDDM.
- Base diária do KDE: Dolphin, Konsole, Kate, Spectacle (`kde-spectacle`), Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, `kde-config-sddm`, miniaturas e impressão.
- Módulos do Sistema (KCM): `kscreen` (monitores), `powerdevil` (energia e bateria), `bluedevil` (Bluetooth), `kde-config-updates` (atualizações), `kgamma` (gamma/cor dos monitores) e `kde-config-gtk-style-preview`; `kde-config-flatpak` e `plasma-firewall` nas ações Flatpak e Firewall. As ações da Central apontam para os nomes certos (`kcm_kscreen`, `kcm_powerdevilprofilesconfig`, `kcm_updates`, `kcm_kgamma`).
- Loja de aplicativos: KDE Discover (`plasma-discover`, APT via PackageKit; `plasma-discover-backend-flatpak` junto com a ação Flatpak + Flathub). Atalho Clover Store na área de trabalho, ação na Central Clover e nas Boas-vindas, tópico na Ajuda e verificação no `clover-doctor`. Catálogo AppStream do Debian trixie com componente `org.devuan.devuan` via `clover-store-catalog` (build da ISO, `clover-migrate`, ação "Atualizar catálogo da Loja" e `clover-doctor`), para a Loja mostrar os aplicativos no Devuan.
- Sessão X11: `kwin-x11` no ISO e SDDM só com `plasmax11.desktop`; as sessões Wayland de `/usr/share/wayland-sessions` são desviadas para `*.clover-disabled` (`preinst`/`postrm` do `clover-base-config`).
- Clover Breath (base Manjaro Breath): esquemas `CloverBreath` e `CloverBreathDark` e esquemas BreathLight/BreathDark + extras (`Bamboo`, `Blender`, `BreathDarkNeutral`, `GimpDark`, `Mojito`, `YouTube`), estilos Plasma `breath*` e `CloverBreath*`, look-and-feel `org.manjaro.breath*` e `org.clover.breath*`, temas GTK `Breath`/`Breath-Dark`, ícones Breeze/Breeze Dark com o logo `clover-logo.png`, `settings.ini`/`gtkrc` do skel em Breath/Breeze, `kdeglobals` com `CloverBreath` e `kwinrc` com `library=org.kde.breeze`; ações Clover Breath (padrão) e Clover Breath Dark na Central Clover. Breeze continua como opção (`clover-look breeze/breeze-dark`, ações Breeze/Breeze Dark).
- Wallpapers Manjaro Breath no pacote base: Bamboo (padrão da distro e do SDDM), Bamboo at Night, North (claro/escuro) e Foreland (claro/escuro), em `/usr/share/backgrounds/breath/` e no seletor do Plasma (`/usr/share/wallpapers/Bamboo`, `Bamboo_at_Night`, `North`, `Foreland`), com créditos em `BREATH-NOTICE`.
- Base Devuan Excalibur (Debian 13 Trixie sem systemd): `sources.list` com `excalibur`, `excalibur-updates`, `excalibur-security` e `excalibur-backports` (pin 100, só sob demanda); `os-release` com `DEVUAN_CODENAME=excalibur`, `DEBIAN_CODENAME=trixie`; repositório Clover na suíte `excalibur`.
- Trabalho e documentos para qualquer país: ação **Trabalho e documentos** na Central Clover (LibreOffice com inglês e português, fontes compatíveis com Word, HomeBank, KeePassXC, PDF Arranger, qpdf, OCRmyPDF, Tesseract, Simple Scan e Poppler), ação OnlyOffice + Zoom por Flatpak e pasta de favoritos **Work & Study** no Firefox ESR (`policies.json`).
- Tipografia e Konsole: fontconfig com hinting leve/RGB, GTK 3/4 globais, `kdeglobals` do skel com Noto Sans 10/96 DPI, perfil `Clover` com `CloverLowContrast` no Konsole, `clover-typography-sync` e `clover-desktop-sync` para perfis existentes.
- Breeze com contraste discreto no papel de parede (`plasmarc` via `dpkg-divert` em `breeze-light`/`breeze-dark`) e `clover-wallpaper-sync` para copiar o papel de parede do Plasma ao SDDM.
- Migração sem reinstalar: `clover-migrate [--check|--dry-run]` atualiza os pacotes, garante o repositório, sincroniza SDDM, tipografia, pastas XDG e perfil do Konsole e confere a versão.
- Base Debian/Devuan: `apt-listchanges`, `intel-microcode` e `amd64-microcode`.
- `os-release` e `/etc/motd` identificam Devuan Excalibur (Debian 13 Trixie, SysVinit).
- KDE: a página "Sobre este sistema" mostra o `clover-logo.png` (`/etc/xdg/kcm-about-distrorc` e `LOGO=clover-logo` no `os-release`).
- Repositório ampliado: `clover-devel` agora traz GCC/G++ e Clang/LLD, make, cmake, ninja, GDB, Rust (`rustc` e `cargo`), Python 3 com headers e Node.js/npm; novo `clover-multimedia` (VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp, GStreamer); novos `clover-vscode` e `clover-vscodium` (chave + fonte APT assinada deb822 da Microsoft e do VSCodium, ações na Central para instalar `code` e `codium` pelo APT).
- Editores fora do repositório: o `gh-pages` não guarda os `.deb` do VS Code/VSCodium; `build-repo.sh` recusa `code`/`codium` e qualquer `.deb` acima de 90 MB, e o APT baixa o editor direto dos repositórios oficiais assinados.
- Broadcom no Debian 13: a ação Wi-Fi Broadcom baixa `broadcom-sta-dkms_6.30.223.271-33_amd64.deb` de `deb.debian.org` com SHA256 verificado, instala por APT/DKMS com `linux-headers-amd64` e mantém `firmware-b43-installer` como alternativa.
- Temas extras: Raspberry e Raspberry Dark (estilo Pixel), Clover e Clover Dark (estilo Mint-Y), Pop e Pop Dark (estilo Pop!_OS), só GTK 3. O `clover-look` usa Clover Breath por padrão e também aceita Breeze, Clover, Raspberry ou Pop (claro e escuro).
- Init: ISO única `clover-amd64.iso` com SysVinit; `clover-init status | list | set sysvinit|runit` (OpenRC removido do projeto).
- Logo: `clover-logo.png` e SVG simbólico dinâmico. Papel de parede padrão: `Bamboo` (Manjaro Breath), no Plasma e no SDDM (tema Breeze). Os 37 papéis de parede do Clover e os wallpapers Breath (Bamboo, Bamboo at Night, North e Foreland) vêm no pacote base e aparecem no seletor do Plasma, cada um com nome, autor e licença no `metadata.json`.

## Como preparar a próxima versão (hotpatch ou novo mês)

1. Escolha a nova versão no esquema `AA.MM.x`: `26.12.1` para um hotpatch do mesmo mês ou `27.01.0` no primeiro lançamento do mês seguinte.
2. Atualize o `VERSION`: `CLOVER_VERSION`, `CLOVER_RELEASE_NAME`, `CLOVER_NEXT_VERSION`, `CLOVER_NEXT_CODENAME` e `CLOVER_NEXT_RELEASE_NAME`.
3. Atualize `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd` e `etc/lsb-release` em `packaging/clover-base-config` (incluindo `CLOVER_NEXT_VERSION`).
4. Atualize `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc`, `show.qml`, o tema do GRUB e o texto da versão em `central-clover`, `clover-help`, `clover-welcome`, `clover-am`, `clover-rescue`, `clover-services`, `yogurt`, `yogurt-gui` e `clover_i18n.py`.
5. Atualize `Version:` em todos os `packaging/*/DEBIAN/control` e em `APP_VERSION`.
6. Atualize `scripts/03-build-iso.sh` (`.disk/info`) e as checagens de versão em `scripts/verify-repo.sh`.
7. Rode `bash scripts/verify-repo.sh --no-iso`.
