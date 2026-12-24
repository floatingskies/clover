# Clover GNU/Linux

Clover is a friendly Linux desktop for home users. It is based on Devuan Excalibur (Debian 13 without systemd) and comes with KDE Plasma 6, plain upstream settings and a set of tools with simple names that do common tasks for you.

The system stays close to Devuan. You can still use `apt`, the Devuan repositories and all the usual Debian tools.

## What you get

- **KDE Plasma 6**, slim and ready for daily use. Dolphin, Konsole, Kate, Spectacle, Gwenview, Okular, Ark, KCalc and the other usual apps are there. The look is upstream Breeze.
- **Init of your choice.** Two ISOs: SysVinit (default) and OpenRC. After install, `clover-init set openrc` or `clover-init set runit` switches the init and adds a GRUB entry for it. The normal GRUB entry always boots SysVinit, so you cannot lock yourself out.
- **Clover Control Center** (`central-clover`). One window for hardware, software and system tasks: NVIDIA driver, graphics stack, firmware, Broadcom Wi-Fi, kernel choice, zram, TRIM, laptop battery, LibreOffice, codecs, Flatpak, Steam, system update and more. Every action shows the command before it runs and writes a log to `/var/log/clover/`.
- **Lighter on old computers.** Tuned for PCs and laptops from around 10 to 15 years ago: zram with lz4, lower RAM pressure settings, watchdog off, Baloo indexing off, and a live boot option with `nomodeset` for old graphics cards. The LTS kernel is in GRUB.
- **Wide hardware support.** Firmware for Intel, Realtek, Atheros, MediaTek and Broadcom Wi-Fi, plus graphics drivers for old and new GPUs. On MacBooks, the internal keyboard, trackpad, backlight and video work from early boot; the F1 to F12 keys work without holding `fn`.
- **Easy first boot.** US keyboard, UTC time and `en_US.UTF-8` are the defaults. You can change the language and keyboard in the installer or later in Settings. The installer does not impose any password rules.
- **Three extra themes** in light and dark (Raspberry, Clover and Pop) set with `clover-look`. Wallpapers are an optional package, `clover-wallpapers`.
- **Clover tools:** `central-clover`, `clover-welcome`, `clover-help`, `clover-services`, `clover-init`, `clover-look`, `clover-doctor`, `clover-rescue`, `clover-install`, `clover-update` and `clover-desktop-sync`. All of them also work in the terminal with `--text` or `--dry-run`.
- **Signed Clover APT repository** at `https://floatingskies.github.io/clover/debian` (`excalibur main`), already set up on the installed system.
- **Version:** 27 "Alfa". The next release will be 28 "Beta".

## Download

| File | What it is |
|---|---|
| `clover-sysvinit-amd64.iso` | Live and install ISO, SysVinit (default) |
| `clover-openrc-amd64.iso` | Live and install ISO, OpenRC |

Both ISOs boot on BIOS and UEFI from the same file (hybrid). Write one to a USB stick with `dd`, for example:

```bash
sudo dd if=clover-sysvinit-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

## Build the ISO

You need Debian or Devuan with the build tools. On Debian or Devuan itself:

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools grub-pc-bin grub-efi-amd64-bin fdisk parted
sudo make build          # dist/clover-sysvinit-amd64.iso
sudo make build-openrc   # dist/clover-openrc-amd64.iso
sudo make build-all      # both ISOs
make verify              # checks packages, policies, tools and the ISO
make smoke-iso           # boots the ISO in QEMU up to the init marker
```

## Set up the APT repository on an existing system

```bash
sudo wget -O /usr/share/keyrings/clover-archive-keyring.gpg \
  https://floatingskies.github.io/clover/clover-archive-keyring.gpg
sudo wget -O /etc/apt/sources.list.d/clover.list \
  https://floatingskies.github.io/clover/clover.list
sudo apt update
sudo apt install clover-repo clover-apt-guard
```

## Project layout

```text
config/      package list, Devuan and backports sources, pinning
packaging/   Clover .deb packages and metapackages (desktop, extras, gaming, devel, design, rescue)
repo/        public key and clover.list for the APT repository
upstream/    rebuild rules and patches for upstream packages (nano, fastfetch)
scripts/     ISO build, package build, repo build, verification and smoke test
docs/        documentation
.github/     GitHub Actions workflows
Makefile     build, verify, check-size, smoke-iso, repo, clean
```

## Documentation

- [Purpose and philosophy](docs/proposito.md)
- [Features](docs/features.md)
- [Versions](docs/versoes.md)
- [Architecture and packages](docs/arquitetura.md)
- [ISO build and tests](docs/build.md)
- [APT repository and upstream rebuilds](docs/repositorio-apt.md)
- [CI/CD](docs/ci-cd.md)
- [Troubleshooting](docs/solucao-de-problemas.md)

## License and credits

A community project inspired by Kurumin (Carlos E. Morimoto) and by the Devuan, Debian, Linux Mint and Pop!_OS communities. Base: Devuan GNU+Linux (Excalibur, derived from Debian Trixie). The licenses of the distributed packages apply. Clover logos and wallpapers are from the project author. Extra wallpapers come from Unsplash under the Unsplash License.
