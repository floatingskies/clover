# Clover GNU/Linux versions

| Version | Codename | Status | Highlights |
|---|---|---|---|
| **27** | **Alfa** | **Current** | Universal base, init freedom (`clover-init`: SysVinit/OpenRC/runit), GTK 3 tools with native theme, six themes (Raspberry, Clover, Pop; light/dark), Clover logo + symbolic logo, new wallpapers, settings for everything |
| 28 | Beta | Next | To be planned |

## 27 "Alfa"

- `os-release` / `lsb-release` / `issue` / `issue.net` / `motd`: `Clover GNU/Linux 27 (Alfa)`; next `28 (Beta)` announced;
- `.deb` packages with `Version: 27.0.0`;
- Calamares branding `Clover GNU/Linux 27 (Alfa)`, sem slideshow/wallpaper durante a instalação (só a tela final de agradecimento);
- Clover Control Center / Help / Welcome / Services / Rescue in Python + GTK 3 (native GTK theme);
- themes: Raspberry / Raspberry Dark (Pixel style), Clover / Clover Dark (Mint-Y style), Pop / Pop Dark (Pop!_OS style), each as GTK 3 + KDE colour scheme + Konsole scheme;
- init freedom: `clover-init status | list | set sysvinit|openrc|runit`;
- logo: `clover-logo.png` + dynamic symbolic SVG; wallpapers: `clover-main.jpg` + 20 Unsplash photos.

## How to prepare the next version (28 Beta)

1. Update `VERSION`: `CLOVER_VERSION="28"`, `CLOVER_CODENAME="Beta"` and set the next fields.
2. Update `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd`, `etc/lsb-release` in `packaging/clover-base-config`.
3. Update `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc`.
4. Bump `Version:` in all `packaging/*/DEBIAN/control`.
5. Update version text in `central-clover`, `clover-help`, `clover-welcome`, `clover-doctor`.
6. Run `bash scripts/verify-repo.sh --no-iso`.
