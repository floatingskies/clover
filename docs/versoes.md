# Clover GNU Linux versions

| Version | Codename | Status | Highlights |
|---|---|---|---|
| **1.0** | **Four Leaf** | **Current** | Universal base, init freedom (`clover-init`: SysVinit/OpenRC/runit), GTK 3 tools with native theme, six themes (Raspberry, Clover, Pop; light/dark), Clover logo + symbolic logo, new wallpapers, settings for everything |
| 1.1 | Shamrock | Next | To be planned |

## 1.0 "Four Leaf"

- `os-release` / `lsb-release` / `issue` / `issue.net` / `motd`: `Clover GNU Linux 1.0 (Four Leaf)`; next `1.1 (Shamrock)` announced;
- `.deb` packages with `Version: 1.0.0`;
- Calamares branding `Clover GNU Linux 1.0 (Four Leaf)` and `show.qml`;
- Clover Control Center / Help / Welcome / Services / Rescue in Python + GTK 3 (native GTK theme);
- themes: Raspberry / Raspberry Dark (Pixel style), Clover / Clover Dark (Mint-Y style), Pop / Pop Dark (Pop!_OS style), each as GTK 3 + KDE colour scheme + Konsole scheme;
- init freedom: `clover-init status | list | set sysvinit|openrc|runit`;
- logo: `clover-logo.png` + dynamic symbolic SVG; wallpapers: `clover-main.jpg` + 20 Unsplash photos.

## How to prepare the next version (1.1 Shamrock)

1. Update `VERSION`: `CLOVER_VERSION="1.1"`, `CLOVER_CODENAME="Shamrock"` and set the next fields.
2. Update `etc/os-release`, `usr/lib/os-release`, `etc/issue`, `etc/issue.net`, `etc/motd`, `etc/lsb-release` in `packaging/clover-base-config`.
3. Update `packaging/clover-calamares/etc/calamares/branding/clover/branding.desc` and `show.qml`.
4. Bump `Version:` in all `packaging/*/DEBIAN/control`.
5. Update version text in `central-clover`, `clover-help`, `clover-welcome`, `clover-doctor`.
6. Run `bash scripts/verify-repo.sh --no-iso`.
