# Versões do Clover GNU/Linux

| Versão | Nome | Situação | Novidades |
|---|---|---|---|
| **27** | **Alfa** | **Atual** | Base completa, escolha do init (`clover-init`: SysVinit, OpenRC ou runit; ISOs separadas SysVinit e OpenRC), loja KDE Discover (APT; Flatpak opcional), ferramentas em GTK 3 com tema nativo, KDE Plasma 6 original (Breeze, SDDM original) só com o logo Clover nos menus, temas GTK (Raspberry, Clover, Pop; claro e escuro), papéis de parede da comunidade em pacote extra, ajustes para PCs de 10 a 15 anos (zram lz4 75%, sysctl, zswap desligado, nowatchdog) e suporte a MacBooks e notebooks atuais (initramfs com applespi, bcm5974, hid-apple e apple-gmux, mais firmware MediaTek) |
| 28 | Beta | Próxima | A planejar |

## 27 "Alfa"

- `os-release`, `lsb-release`, `issue`, `issue.net` e `motd`: `Clover GNU/Linux 27 (Alfa)`; a próxima já é anunciada como `28 (Beta)`.
- Pacotes `.deb` com `Version: 27.0.0`.
- Identidade do Calamares: `Clover GNU/Linux 27 (Alfa)`. A chave `slideshow` (`show.qml`, `slideshowAPI: 2`) é obrigatória no Calamares 3.3 e mostra só o logo do Clover, sem imagens de slideshow e sem papel de parede durante a instalação.
- Central Clover, Ajuda, Boas-vindas, Serviços e Recuperação em Python + GTK 3, com o tema GTK nativo.
- KDE Plasma 6 original: Breeze e Breeze Dark do próprio KDE, SDDM original com tema Breeze. As mudanças no KDE são o logo `clover-logo.png` nos menus Kickoff, Kicker e Dashboard (os SVGs `start-here*` e os ícones dos applets do Breeze saem do caminho) e o papel de parede padrão (foto da comunidade Eduardo Bresciani) no desktop e na tela de login do SDDM (Breeze e Breeze Dark originais patcheados com `dpkg-divert`).
- Base diária do KDE: Dolphin, Konsole, Kate, Spectacle (`kde-spectacle`), Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, `kde-config-sddm`, miniaturas e impressão.
- Módulos do Sistema (KCM): `kscreen` (monitores), `powerdevil` (energia e bateria), `bluedevil` (Bluetooth), `kde-config-updates` (atualizações), `kgamma` (gamma/cor dos monitores) e `kde-config-gtk-style-preview`; `kde-config-flatpak` e `plasma-firewall` nas ações Flatpak e Firewall. As ações da Central apontam para os nomes certos (`kcm_kscreen`, `kcm_powerdevilprofilesconfig`, `kcm_updates`, `kcm_kgamma`).
- Loja de aplicativos: KDE Discover (`plasma-discover`, APT via PackageKit; `plasma-discover-backend-flatpak` junto com a ação Flatpak + Flathub). Atalho Clover Store na área de trabalho, ação na Central Clover e nas Boas-vindas, tópico na Ajuda e verificação no `clover-doctor`.
- Tema Breeze para GTK 3: `breeze-gtk-theme` no ISO, `settings.ini` e `gtkrc` do skel em Breeze, `clover-look breeze/breeze-dark` e ações Breeze/Breeze Dark na Central Clover.
- Brasil no dia a dia: metapacotes `clover-brasil`, `clover-trabalho` e `clover-financas` no repositório (português pt-BR, LibreOffice, fontes compatíveis com Word, HomeBank, KeePassXC, PDF Arranger, qpdf, OCRmyPDF, Simple Scan), ação OnlyOffice + Zoom por Flatpak e pasta de favoritos Brasil no Firefox ESR (`policies.json`).
- Base Debian/Devuan: `apt-listchanges`, `intel-microcode` e `amd64-microcode`.
- Temas: Raspberry e Raspberry Dark (estilo Pixel), Clover e Clover Dark (estilo Mint-Y), Pop e Pop Dark (estilo Pop!_OS), só GTK 3. O `clover-look` usa Breeze ou Breeze Dark do KDE (cores, Plasma e ícones).
- Escolha do init: duas ISOs separadas (`clover-sysvinit-amd64.iso` e `clover-openrc-amd64.iso`) e `clover-init status | list | set sysvinit|openrc|runit`.
- Logo: `clover-logo.png` e SVG simbólico dinâmico. Papel de parede padrão: `clover-eduardo-bresciani-N-S75zDzW2c.jpg`, no Plasma e no SDDM (tema Breeze). Papéis de parede da comunidade no pacote extra `clover-wallpapers` (`clover-main.jpg` e 20 fotos do Unsplash).

## Como preparar a próxima versão (28 Beta)

1. Atualize o `VERSION`: `CLOVER_VERSION="28"`, `CLOVER_CODENAME="Beta"` e os campos da próxima versão.
2. Atualize `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd` e `etc/lsb-release` em `packaging/clover-base-config`.
3. Atualize `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc`.
4. Aumente o `Version:` em todos os `packaging/*/DEBIAN/control`.
5. Atualize o texto da versão em `central-clover`, `clover-help`, `clover-welcome` e `clover-doctor`.
6. Rode `bash scripts/verify-repo.sh --no-iso`.
