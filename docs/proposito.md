# Purpose and philosophy

Clover GNU/Linux is a **universal, friendly Linux distribution** for every person: easy to try, easy to install and easy to configure, with its own identity and the freedom to choose how the system boots.

It is built on **Devuan Excalibur 6** (Debian 13 Trixie rebuilt without systemd) and **walks with upstream**: the base stays Debian/Devuan (security updates, kernels, KDE Plasma 6, Firefox ESR, PipeWire), while Clover adds an **own signed APT repository** with identity packages, usability tools and **binary rebuilds of upstream packages with patches** (`+cloverN`).

## Principles

1. **Init freedom:** SysVinit by default, OpenRC and runit one command away (`clover-init`). No lock-in: the GRUB entry without an init parameter always boots SysVinit. systemd is never required.
2. **Work with upstream, without breaking:** no mixing `testing`/`sid`, no `curl | sh`, no unsigned repositories. Official sources + signed Clover repository.
3. **Nothing destructive outside APT:** customizations are local `.deb` packages tracked by dpkg. The only unavoidable conflict (`/etc/os-release`) uses `dpkg-divert`.
4. **Easy for everyone:** configure everything from the Control Center, in plain language, with big targets and live theme switching (Raspberry, Clover, Pop; light and dark). Tools are Python + GTK 3 with the native GTK theme, and always show the exact command before running it.
5. **Hardware support:** firmware and drivers (NVIDIA, Broadcom, Mesa/Vulkan, printers, Bluetooth, scanners, laptop battery) installed on demand from the Control Center.
6. **Light and private:** KDE Plasma 6 vanilla enxuto (upstream Breeze, Breeze SDDM, only the Clover logo in the menus; Spectacle and daily KDE apps), without the PIM suite, no snap, no telemetry, no pre-installed Flatpak. Optimized for 10-15 year old PCs and modest laptops: zram with lz4 at 75% of RAM, low-RAM sysctl, `zswap.enabled=0 nowatchdog`, Baloo off, old-GPU drivers and MacBook keyboard/trackpad modules in the initramfs.
7. **Universal:** neutral defaults (English, US keyboard, UTC), locale choice in the installer and in Settings, no region-specific lock-in.

## What Clover is not

- Not a Debian fork: packages still come from Devuan/Debian.
- Not a rolling release: it follows Excalibur stable and its backports (pin 100, opt-in).
- It does not force an init system, snap or a heavy app store.
- The private signing key never lives in the repository (GitHub Actions secret).
