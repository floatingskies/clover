# Clover GNU/Linux

**A universal, friendly Linux distribution** built on **Devuan Excalibur** (Debian 13 Trixie without systemd), with **init freedom** (SysVinit, OpenRC or runit), **KDE Plasma 6** and a **signed APT repository** on GitHub Pages. Clover adds drivers, easy settings for everything and its own tools. Your work never stops: every tool shows the exact command before it runs and every window can be closed at any time.

| | |
|---|---|
| **Live/Install ISOs** | `clover-sysvinit-amd64.iso` (default) and `clover-openrc-amd64.iso` — separate hybrid BIOS+UEFI ISOs, limit 2050 MB each |
| **APT repository** | `https://floatingskies.github.io/clover/debian` (`excalibur main`, signed) |
| **Init** | SysVinit by default; OpenRC and runit selectable with `clover-init` (init freedom) |
| **Desktop** | KDE Plasma 6 (no PIM suite, no snap, no telemetry) |
| **Documentation** | [`docs/`](docs/README.md) |

## Highlights

- **Init freedom:** two separate ISOs: **SysVinit** (`clover-sysvinit-amd64.iso`, default, PID 1 = `/sbin/init`) and **OpenRC** (`clover-openrc-amd64.iso`, PID 1 = `openrc-init`, with a SysVinit fallback menu entry). On an installed system, `clover-init set openrc` or `clover-init set runit` installs the init and writes a GRUB kernel parameter for the next boot. The GRUB entry without the parameter always boots SysVinit, so a bad choice never locks you out. systemd is never installed or required, and `clover-apt-guard` keeps it out.
- **Universal and easy:** English-neutral defaults (US keyboard, UTC, `en_US.UTF-8`), locale and keyboard selectable in the installer and in Settings. Tools are written in **Python + GTK 3** and use the **native GTK theme** (no custom CSS), with a text/CLI mode for every tool (`--text`, `--dry-run`).
- **Clover Control Center (`central-clover`):**
  - categories: Home, Hardware, Software, Appearance, System, Network, Settings, Tools;
  - instant search (`Ctrl+F`, `Esc` clears) and installed/not-installed state;
  - **Settings** opens every desktop page with one click: language/region, keyboard, mouse/touchpad, display, sound, network, Bluetooth, printers/scanners, users, date/time, power/battery, accessibility, default apps, desktop style and hardware information;
  - hardware actions: NVIDIA driver (backports), graphics stack (Mesa/Vulkan/VA-API), extra firmware, Broadcom Wi-Fi, current kernel (backports) and LTS kernel, zram, TRIM, laptop battery (TLP), webcam/microphone;
  - software actions: LibreOffice Fresh, codecs, Flatpak/Flathub, Steam/Lutris, `clover-gaming`, `clover-extras`, `clover-devel`, `clover-design`;
  - system actions: update, repair APT, clean, regenerate GRUB, Timeshift, signed Clover repository;
  - every action shows the exact command first, can copy it, and logs to `/var/log/clover/`.
- **KDE vanilla (slim, daily-ready):** upstream Plasma 6 Breeze theme and Breeze SDDM. The only KDE change is the Clover menu logo (`clover-tux` in Kickoff, Kicker and Dashboard) through the small Clover icon theme; all other KDE settings stay upstream. The daily base includes Dolphin, Konsole, Kate, Spectacle, Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, SDDM settings, thumbnailers, printing and discovery.
- **Six GTK 3 themes (light and dark):**
  - **Raspberry** / **Raspberry Dark** — based on Raspberry Pi OS Pixel (red accent);
  - **Clover** / **Clover Dark** — based on Mint-Y (green accent);
  - **Pop** / **Pop Dark** — Pop!_OS style (orange accent).
  `clover-look <theme>` (or Control Center > Appearance) sets the GTK 3 theme, the Clover icon theme and the upstream Breeze / Breeze Dark colour scheme live, with no logout.
- **Clover logo and symbolic logo:** `clover-logo.png` and `clover-tux.png` are used everywhere: desktop, Start menu (Clover/CloverDark icon themes), SDDM, Calamares, fastfetch (`clover-logo.txt` ASCII art) and the tools. `clover-logo.svg`, `distributor-logo.svg` and `clover-tux.svg` embed those PNGs as base64 `<image>` instead of a pre-generated path; the `-symbolic.svg` icons stay dynamic (`currentColor` + `ColorScheme-Text`), so they follow light and dark themes.
- **Community wallpapers (extra):** `clover-main.jpg` and 20 Unsplash photos, normalized to 1920x1080 and exposed in the KDE wallpaper selector (`/usr/share/wallpapers/Clover-*`). They are an optional community package (`clover-wallpapers`, also in `clover-extras`), not installed by default: the default wallpaper is upstream KDE Breeze.
- **Tools:** `central-clover`, `clover-welcome`, `clover-help`, `clover-services` (service manager for SysVinit/OpenRC/runit), `clover-init`, `clover-look`, `clover-doctor`, `clover-rescue`, `clover-install`, `clover-update`, `clover-magic-cmd`, `clover-desktop-sync`.
- **Upstream-first:** package changes live in local `.deb` packages (`clover-base-config`, `clover-magic`, `clover-calamares`, `clover-repo`, `clover-archive-keyring`, `clover-apt-guard`) plus metapackages (`clover-desktop`, `clover-extras`, `clover-gaming`, `clover-devel`, `clover-design`, `clover-rescue`) and patches to upstream packages (`+cloverN`, e.g. `nano`, `fastfetch`). `/etc/os-release` and friends use `dpkg-divert` over `base-files`.
- **Base:** Devuan Excalibur with `sysvinit-core`, `eudev`, `elogind`, `polkitd`; backports (`excalibur-backports`) pinned at 100 (opt-in); current kernel from backports plus LTS 6.12; signed Clover repository pre-installed; `apt-listchanges` and CPU microcode (`intel-microcode`/`amd64-microcode`) for a better Debian/Devuan base.
- **Optimized for 10-15 year old PCs and modest laptops:** zram with **lz4 at 75% of RAM** (fast on old CPUs, with algorithm fallback), low-RAM sysctl tuning (swappiness 180, small page cluster, lower dirty ratios), zswap disabled and kernel watchdog off (`zswap.enabled=0 nowatchdog`), Baloo indexing off, and a live **compatibility mode (`nomodeset`)** for old GPUs. The LTS kernel stays available in GRUB.
- **Broad hardware support (old, current and Apple):** Intel/AMD/NVIDIA KMS modules in the initramfs; old AMD `radeon`, VESA and fbdev Xorg drivers; `libinput`; Wi-Fi firmware for Intel, Realtek, Atheros, MediaTek and Broadcom; `lm-sensors` for temperatures and fans. **MacBooks:** an initramfs hook adds `applespi`, `spi-pxa2xx-platform`, `spi-pxa2xx-pci`, `applesmc`, `hid-apple`, `bcm5974` and `apple-gmux`, so the internal keyboard, trackpad, backlight and video work early; `hid_apple fnmode=2` makes F1-F12 media keys work without `fn`. Older Broadcom Wi-Fi can use the existing Broadcom action in the Control Center.
- **Version:** 27 "Alfa" (packages `Version: 27.0.0`); next 28 "Beta".

## Build the ISO

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools grub-pc-bin grub-efi-amd64-bin fdisk parted
sudo make build          # validates the repo and builds dist/clover-sysvinit-amd64.iso
sudo make build-openrc   # builds the separate OpenRC ISO (dist/clover-openrc-amd64.iso)
sudo make build-all      # builds both ISOs
make verify              # lint, .deb, policies, themes, tool dry-runs and ISO smoke test
make smoke-iso           # boot in QEMU up to the init marker (CLOVER_BOOT_OK)
```

## Use the APT repository

```bash
sudo wget -O /usr/share/keyrings/clover-archive-keyring.gpg \
  https://floatingskies.github.io/clover/clover-archive-keyring.gpg
sudo wget -O /etc/apt/sources.list.d/clover.list \
  https://floatingskies.github.io/clover/clover.list
sudo apt update
sudo apt install clover-repo clover-apt-guard
```

## Structure (summary)

```text
config/      package list, Devuan/backports sources, pinning and Devuan keyring
packaging/   local .deb packages (base-config, magic/GTK 3, calamares, repo,
             keyring, apt-guard) + metapackages (desktop, extras, gaming, devel, design, rescue)
repo/        public key and clover.list for the APT repository
upstream/    rebuild.conf + patches/ (e.g. nano and fastfetch +clover1)
clover-logo.txt  official ASCII art (used in fastfetch and the Control Center)
scripts/     01/02/03 ISO build, build.sh, make-local-pkgs.sh, build-repo.sh,
             rebuild-upstream.sh, verify-repo.sh, smoke-iso.sh
docs/        full documentation (purpose, features, versions, build, APT, architecture, CI)
.github/     workflows build-iso.yml and build-repo.yml
Makefile     build, verify, check-size, smoke-iso, repo, upstream-rebuild, clean
```

## Documentation

- [Purpose and philosophy](docs/proposito.md)
- [Features](docs/features.md)
- [Versions (27 Alfa → 28 Beta)](docs/versoes.md)
- [Architecture and packages](docs/arquitetura.md)
- [ISO build and tests](docs/build.md)
- [APT repository and upstream rebuilds](docs/repositorio-apt.md)
- [CI/CD (GitHub Actions)](docs/ci-cd.md)
- [Troubleshooting](docs/solucao-de-problemas.md)

## License and credits

Community project inspired by Kurumin (Carlos E. Morimoto) and the work of the Devuan, Debian, Linux Mint and Pop!_OS communities. Base: Devuan GNU+Linux (Excalibur, derived from Debian Trixie) - respect the licenses of distributed packages. Clover logos and wallpapers are provided by the project author; extra wallpapers from Unsplash under the Unsplash License (credit in each file name).
