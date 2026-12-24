# Features

## Base system and init freedom

- **Devuan Excalibur** (Debian 13 Trixie without systemd) built from scratch with `debootstrap --variant=minbase`, plus `apt-listchanges` and CPU microcode (`intel-microcode`, `amd64-microcode`) for a solid base.
- **KDE Plasma 6 vanilla enxuto:** upstream `kde-plasma-desktop` plus the daily tools (Dolphin, Konsole, Kate, **Spectacle**, Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, SDDM settings, thumbnailers, printing). No custom KDE configs: only the Clover menu logo icon theme and the Clover desktop shortcuts.
- **Default init: SysVinit** (`sysvinit-core`, `sysv-rc`, `initscripts`, `eudev`, `elogind`, `libpam-elogind`, `polkitd`, `dbus`).
- **Two separate ISOs:** `clover-sysvinit-amd64.iso` (default) and `clover-openrc-amd64.iso`. The OpenRC ISO installs `openrc`, boots with `init=/sbin/openrc-init rw`, sets up the gettys and services in OpenRC runlevels, and keeps a **SysVinit fallback** menu entry without `init=`. The installed system follows the ISO it came from.
- **Init freedom:** `clover-init status | list | set sysvinit|openrc|runit`. The tool installs the chosen package, selects it for the next boot with a GRUB kernel parameter (`/etc/default/grub.d/99-clover-init.cfg`), and for OpenRC also adds gettys/services with `rc-update` and updates `INIT=` in `os-release`. The GRUB entry without the parameter always boots SysVinit, so it is always safe to go back. `clover-apt-guard` blocks systemd and allows OpenRC and runit.
- **No systemd:** build step 02 aborts if `systemd` gets installed; `verify-repo.sh` forbids `systemd*`, `snapd`, `flatpak` pre-install and PIM suites in `packages.list`.
- **Old PCs (10-15 years), modest laptops and current hardware:**
  - zram with **lz4, 75% of RAM**, priority 100 and algorithm fallback (`lz4`/`zstd`); Baloo indexing off.
  - sysctl tuning: `vm.swappiness=180`, `vm.vfs_cache_pressure=50`, `vm.page-cluster=0`, lower dirty ratios, scheduler autogroup and a larger network backlog.
  - kernel parameters `zswap.enabled=0 nowatchdog` in the installed system and the live ISO (no double compression, fewer wakeups); GRUB keeps the LTS kernel and the live ISO has a `nomodeset` compatibility entry.
  - Xorg drivers for old and new GPUs: Intel, `amdgpu`, `nouveau`, classic AMD `radeon`, `vesa`, `fbdev`, plus `libinput` for touchpads.
  - firmware for Intel, Realtek, Atheros, MediaTek and Broadcom Wi-Fi (`firmware-mediatek` added); `lm-sensors` for temperatures and fans.
- **MacBooks:** initramfs hook `/etc/initramfs-tools/hooks/clover-hardware` adds `applespi`, `spi-pxa2xx-platform`, `spi-pxa2xx-pci`, `applesmc`, `hid-apple`, `bcm5974` and `apple-gmux` (only when present in the kernel), and also Intel/AMD/NVIDIA KMS modules. `/etc/modprobe.d/clover-macbook.conf` sets `hid_apple fnmode=2` for media keys. Broadcom Wi-Fi uses `firmware-brcm80211` and the Control Center Broadcom action (`broadcom-sta-dkms`) for models that need `wl`.
- **Backports:** `excalibur-backports` with `/etc/apt/preferences.d/99-backports` (`Pin-Priority: 100`, opt-in).
- **Zero telemetry / zero snap / no Flatpak pre-installed** (Flathub remote available on demand).

## Desktop and tools (Python + GTK 3, native theme)

All graphical Clover tools are **Python 3 + GTK 3** (PyGObject). They use the **native GTK theme** and add no custom CSS, so they follow the Raspberry, Clover or Pop theme chosen by the user. Every tool also has text modes (`--text`, `--dry-run`).

- **Clover Control Center (`central-clover`):** categories Home, Hardware, Software, Appearance, System, Network, Settings and Tools; search (`Ctrl+F`, `Esc`); installed state via `dpkg-query`; each action shows the exact command and can copy it; root actions run in a terminal through `clover-magic-cmd` with logs in `/var/log/clover/`. Settings open desktop pages directly with one click.
- **`clover-welcome`:** first-login window (once); "Install Clover" appears only on Live.
- **`clover-help`:** offline guide (first steps, themes, settings, init freedom, internet, apps, updates, drivers, install, shortcuts).
- **`clover-services`:** service manager for `/etc/init.d` (works with SysVinit, OpenRC and runit): status, start, stop, restart, enable/disable at boot.
- **`clover-rescue`:** GParted, TestDisk, smartctl, ddrescue/fsarchiver instructions, Timeshift, diagnosis pack (`/tmp/clover-diagnostico-*.tar.gz`) and terminal.
- **`clover-init`:** init freedom (see above).
- **`clover-look`:** applies the GTK 3 theme, the Clover icon theme (menu logo) and the upstream Breeze/Breeze Dark colour scheme live (no custom KDE configs).
- **`clover-doctor`:** read-only health check (init freedom, systemd absent, disk, APT, backports pin, zram, GPU, snap/telemetry, services).
- **`clover-install`:** opens Calamares (or the simple zenity+rsync fallback); refuses to run on an installed system.
- **`clover-update`:** updates through the official repositories and repairs the signed Clover repository.
- **`clover-magic-cmd`:** shows the exact command, then runs it in a terminal or only shows it (`zenity` dialogs, GTK 3).
- **`clover-desktop-sync`:** keeps desktop icons right for Live vs installed systems.

## Themes (three families, light and dark)

| Family | Based on | Light | Dark | Accent |
|---|---|---|---|---|
| Raspberry | Raspberry Pi OS Pixel | Raspberry | Raspberry Dark | raspberry red `#c51a4a` / `#e64a6a` |
| Clover | Linux Mint Mint-Y | Clover | Clover Dark | green `#78c878` / `#8ed48e` |
| Pop | Pop!_OS | Pop | Pop Dark | orange `#faa41a` |

Each family provides a GTK 3 theme (`/usr/share/themes`). KDE stays vanilla: the colour scheme is the upstream Breeze or Breeze Dark and the Plasma style is upstream Breeze (`breeze` / `breeze-dark`). `clover-look <name>` applies the GTK theme, the Clover icon theme (menu logo) and the matching Breeze scheme live. Shortcuts: `light` = Clover, `dark` = Clover Dark. No custom KDE colour schemes, Konsole schemes, KWin or Plasma files are shipped.

## Logo, symbolic logo and wallpapers

- **Logo:** `clover-logo.png` (from the project artwork) in hicolor icon sizes and pixmaps, and Calamares. SDDM is vanilla upstream Breeze (no custom theme). The project root keeps only `clover-logo.txt`; stray artwork is not kept there.
- **Start menus (Kickoff, Kicker, Dashboard):** `start-here`, `start-here-kde`, `start-here-kde-symbolic` and Kickoff use `clover-tux` (Tux + Clover).
- **Tool icons:** each tool has its own Clover icon (`clover-center`, `clover-help`, `clover-rescue`, `clover-install`, `clover-doctor`, `clover-services`) on the desktop, applications menu and window title.
- **Logo SVGs:** `clover-logo.svg` and `distributor-logo.svg` embed `clover-logo.png`; `clover-tux.svg` embeds `clover-tux.png`. The PNG is included as base64 inside an `<image>` element, so the SVG always matches the artwork (no hand-drawn or pre-generated path).
- **Symbolic logo:** `clover-logo-symbolic.svg` and `distributor-logo-symbolic.svg` use `currentColor` + `ColorScheme-Text` (Breeze convention), so the desktop recolours them for light and dark themes.
- **Community wallpapers (extra):** `clover-wallpapers` package with `clover-main.jpg` plus 20 Unsplash photos, normalized to 1920x1080, in `/usr/share/backgrounds/clover/` and each in `/usr/share/wallpapers/Clover-*` for the KDE wallpaper selector. Not installed by default (also pulled by `clover-extras`); the default wallpaper is upstream KDE Breeze.
- **fastfetch:** `/etc/xdg/fastfetch/config.jsonc` uses `/usr/share/clover/clover-logo.txt` (ASCII art of the root `clover-logo.txt`) in Clover green; the upstream patch `+clover1` embeds the same art and detects `ID=clover`.

## Hardware, software and settings actions

- **Hardware:** NVIDIA drivers (backports), graphics stack (Mesa/Vulkan/VA-API), extra firmware (Intel, Realtek, Atheros, MediaTek, Broadcom), Broadcom Wi-Fi, current kernel (backports), LTS kernel (6.12), zram (lz4, 75%), TRIM, TLP battery, webcam/microphone test.
- **Software:** LibreOffice Fresh, multimedia codecs, Flatpak + Flathub, Steam/Lutris, `clover-gaming`, `clover-extras`, `clover-devel`, `clover-design`.
- **System:** update, repair APT/dpkg, clean, regenerate GRUB, Timeshift, Clover repository.
- **Network:** network settings, Bluetooth (BlueZ + Blueman), printers and scanners (CUPS + SANE), simple firewall (UFW), Flatpak.
- **Settings (configure everything):** language and region, keyboard, mouse and touchpad, display, sound, users, date and time, power and battery, accessibility, default applications, desktop style, hardware information (KInfoCenter).
- **Tools:** services, init, doctor, recovery, help, installer, logs, about.

## Metapackages and repository

- `clover-desktop`, `clover-extras`, `clover-gaming`, `clover-devel`, `clover-design`, `clover-rescue`.
- Signed APT repository at `https://floatingskies.github.io/clover/debian` (pre-installed in ISO and system with keyring + pin 600 + `Acquire-By-Hash`).
- Upstream rebuilds with patches (`+cloverN`), e.g. `nano`, `fastfetch`.
- `clover-apt-guard` blocks systemd/systemd-sysv/systemd-resolved/libpam-systemd/snapd/kde-full and protects base packages (override: `CLOVER_ALLOW_BREAK=1`).

## Universal and friendly

- Neutral defaults: `en_US.UTF-8`, US keyboard, UTC; locale/keyboard/time zone chosen in Calamares or Settings.
- Tools use plain language, big hit targets, keyboard search, and never block your work: every window closes, every action is safe to repeat and shows its command first.
- Live user `clover` (passwordless sudo, removed on install); XDG folders created as the user at login and after install.
- Installer: Calamares with **any password** accepted (no minimum or maximum length, empty allowed, no dictionary or strength check), BIOS+UEFI GRUB; simple zenity+rsync fallback.
