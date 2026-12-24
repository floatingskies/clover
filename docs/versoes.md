# Clover GNU/Linux versions

| Version | Codename | Status | Highlights |
|---|---|---|---|
| **27** | **Alfa** | **Current** | Base universal, init freedom (`clover-init`: SysVinit/OpenRC/runit; ISOs separadas SysVinit e OpenRC), GTK 3 tools with native theme, KDE Plasma 6 vanilla enxuto (Breeze, SDDM vanilla) com só o logo Clover nos 3 menus, Spectacle e base diária, temas GTK (Raspberry, Clover, Pop; light/dark), wallpapers da comunidade em pacote extra, otimização para PCs de 10-15 anos (zram lz4 75%, sysctl, zswap off, nowatchdog) e suporte a MacBooks/notebooks atuais (initramfs com applespi/bcm5974/hid-apple/apple-gmux e firmware MediaTek) |
| 28 | Beta | Next | To be planned |

## 27 "Alfa"

- `os-release` / `lsb-release` / `issue` / `issue.net` / `motd`: `Clover GNU/Linux 27 (Alfa)`; next `28 (Beta)` announced;
- `.deb` packages with `Version: 27.0.0`;
- Calamares branding `Clover GNU/Linux 27 (Alfa)`, sem slideshow/wallpaper durante a instalação (só a tela final de agradecimento);
- Clover Control Center / Help / Welcome / Services / Rescue in Python + GTK 3 (native GTK theme);
- KDE Plasma 6 vanilla enxuto: Breeze/Breeze Dark upstream, SDDM vanilla com tema Breeze; única alteração KDE é o logo `clover-tux` nos menus Kickoff/Kicker/Dashboard (tema de ícones Clover);
- base diária KDE: Dolphin, Konsole, Kate, Spectacle (`kde-spectacle`), Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, `kde-config-sddm`, miniaturas e impressão;
- base Debian/Devuan: `apt-listchanges`, `intel-microcode` e `amd64-microcode`;
- temas: Raspberry / Raspberry Dark (Pixel style), Clover / Clover Dark (Mint-Y style), Pop / Pop Dark (Pop!_OS style), só GTK 3; `clover-look` usa Breeze/Breeze Dark upstream e o tema de ícones Clover;
- init freedom: duas ISOs separadas (`clover-sysvinit-amd64.iso` e `clover-openrc-amd64.iso`) e `clover-init status | list | set sysvinit|openrc|runit`;
- logo: `clover-logo.png` + dynamic symbolic SVG; wallpapers da comunidade: pacote extra `clover-wallpapers` (`clover-main.jpg` + 20 fotos Unsplash).

## How to prepare the next version (28 Beta)

1. Update `VERSION`: `CLOVER_VERSION="28"`, `CLOVER_CODENAME="Beta"` and set the next fields.
2. Update `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd`, `etc/lsb-release` in `packaging/clover-base-config`.
3. Update `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc`.
4. Bump `Version:` in all `packaging/*/DEBIAN/control`.
5. Update version text in `central-clover`, `clover-help`, `clover-welcome`, `clover-doctor`.
6. Run `bash scripts/verify-repo.sh --no-iso`.
