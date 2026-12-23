# Recursos (features)

## Sistema base

- **Devuan Excalibur 6** (Debian 13 Trixie) criado do zero com `debootstrap --variant=minbase`.
- **SysVinit como padrão:** `sysvinit-core`, `sysv-rc`, `initscripts`, `eudev`, `elogind`, `libpam-elogind`, `polkitd`, `dbus`.
- **Sem systemd:** a etapa 02 do build aborta se `systemd` for instalado; `verify-repo.sh` proíbe `systemd*`, `snapd`, `flatpak` e PIM na lista de pacotes.
- **Backports:** `excalibur-backports` com `/etc/apt/preferences.d/99-backports` (`Pin-Priority: 100`, opt-in). Nada é puxado sem `-t excalibur-backports`.
- **Zero telemetria / zero snap / zero flatpak pré-instalado:** o arquivo `flathub.flatpakrepo` vem pronto em `/etc/flatpak/remotes.d/` apenas como suporte.

## KDE Plasma 6 enxuto

Pacotes principais: `kde-plasma-desktop` com `--no-install-recommends`, `sddm`, `plasma-nm`, `plasma-pa`, `polkit-kde-agent-1`, `dolphin`, `konsole`, `kate`, `kdialog`, `ark`, `okular`, `kcalc`, `kfind`, `firefox-esr`, `pipewire`, `wireplumber`, `pipewire-alsa`, `network-manager`, `wpasupplicant`.

Sem `kmail`, `akregator`, `kontact`, `kde-full` ou suíte PIM.

## Central Kurani (Ícones Mágicos)

Ícone na Área de Trabalho e no menu. Cada ação é **idempotente**, mostra o **comando exato** no Konsole antes/durante a execução e grava **logs** em `/var/log/kurani/central-kurani.log` (fallback `~/.local/state/kurani/`).

| Ação | Comando real (resumo) |
|------|------------------------|
| Drivers NVIDIA | instala `nvidia-driver` via `-t excalibur-backports` (pula se já instalado) |
| Firmwares extras | `firmware-linux`, `firmware-linux-nonfree`, `firmware-misc-nonfree`, `firmware-iwlwifi`, `firmware-realtek`, `firmware-atheros` |
| Codecs de multimídia | `ffmpeg`, `vlc`, plugins GStreamer |
| zram | reescreve `/etc/default/zramswap`, `update-rc.d zramswap defaults`, `/etc/init.d/zramswap restart` |
| Flatpak + Flathub | instala `flatpak` e adiciona o remote `flathub` (`--if-not-exists`) |
| Steam e Lutris | Flatpak com `--noninteractive --or-update` (Steam não está nos repositórios Debian/Devuan) |
| Kernel do backports | `apt-get install -y -t excalibur-backports linux-image-amd64 linux-headers-amd64 firmware-linux` + `update-grub` |
| Atualizar / Limpar | `apt update/upgrade/autoremove/clean` |
| Doctor | abre o `kurani-doctor` |
| Serviços (SysVinit) | abre o `kurani-services` |
| Ajuda / Sobre | abre `kurani-help` ou informações do sistema (SO, init, kernel, memória, disco) |

Modo linha de comando:

```bash
central-kurani --dry-run            # lista os comandos de todas as ações
central-kurani --dry-run nvidia     # mostra o comando exato de uma ação
```

### `kurani-magic-cmd`

- Mostra o comando exato no Konsole antes de executar.
- Opções: **Ver no terminal e executar**, **Apenas ver o comando**, **Cancelar**.
- `--dry-run` e `--text` mostram o comando sem executar (usado no CI).
- Registra início/fim/exit em `/var/log/kurani/central-kurani.log`.

### `kurani-doctor`

Checagem local **somente leitura** (`--text` para terminal/CI):

- espaço livre em `/`;
- APT: sem `trusted=yes`/insecure, chaveiros presentes, `apt-get check`;
- pin do backports em 100;
- init SysVinit (PID 1 = `init`) e ausência de `systemd`;
- zram/swap;
- GPU/DRM (`/dev/dri`, `lspci -k`, dica de `nvidia-driver` em GPUs NVIDIA);
- ausência de `snapd`, PIM suite e telemetria; Baloo desligado;
- serviços SysVinit essenciais habilitados (`network-manager`, `sddm`, `zramswap`).

### `kurani-services`

Gerenciador gráfico de serviços `/etc/init.d`: estado (ativo/parado), habilitado no boot, `status`, `start`, `stop`, `restart`, `update-rc.d defaults/remove` — sempre mostrando o comando real no Konsole.

### `kurani-help`

Ajuda rápida em PT-BR, sem internet: internet/Wi-Fi, instalar programas, atualizar sistema e kernel, serviços e init (SysVinit, sem systemd), drivers/zram, instalação no disco, atalhos e dicas.

### `kurani-welcome`

Janela de boas-vindas no primeiro login (autostart, uma única vez; marcador `~/.config/kurani-welcome.done`), com atalhos para Central Kurani, Instalar Kurani, Ajuda e Wi-Fi.

## Hardware modesto

- **zram:** `/etc/default/zramswap` com `ALGO=zstd`, `PERCENT=50`, `PRIORITY=100`; serviço SysVinit próprio `/etc/init.d/zramswap`.
- **sysctl:** `vm.swappiness=100`, `vm.vfs_cache_pressure=50`, `vm.dirty_ratio=20`.
- **KWin:** sem blur, sem transparência, sem animações lentas (`/etc/skel/.config/kwinrc`).
- **Baloo:** indexação desligada (`/etc/xdg/baloofilerc`).

## Visual e identidade visual

- Wallpapers em `/usr/share/backgrounds/kurani/` (23 imagens):
  - `kurani-montanhas.jpg` é o **padrão** do Plasma;
  - artes da distro: `kurani-lago-e-floresta.jpg`, `kurani-amazonia.jpg`, `kurani-praia.jpg`;
  - 19 papéis de parede extras do Unsplash normalizados em 1920x1080 (JPEG qualidade 86), com crédito do fotógrafo no nome do arquivo.
- Logos:
  - `kurani-logo.png` (marca "K", 256/512 px e pixmaps) — ícone do sistema e da Central Kurani;
  - `kurani-tux.png` (Tux + Kurani) — instalador e boas-vindas;
  - `kurani-wordmark.png`, `kurani-tux.png`, `distributor-logo.png` em `/usr/share/pixmaps/`.
- Layout clássico modernizado: barra inferior, menu Kickoff à esquerda com favoritos, gerenciador de tarefas, bandeja e relógio; SDDM Breeze com autologin do live em X11 (`plasmax11.desktop`).
- Ícones na Área de Trabalho: Central Kurani, Instalar Kurani, Ajuda do Kurani.

## Live Boot e instalação

- Pacotes `live-boot`, `live-config`, `live-config-sysvinit`, `live-tools`, `user-setup`.
- Usuário live `kurani` sem senha, `sudo` sem senha via `/etc/sudoers.d/kurani-live` (0440, parte do pacote).
- `kurani-install`: escolhe o disco, cria GPT + ESP FAT32 (512 MB) + raiz ext4, copia com `rsync -aAXH`, gera `/etc/fstab` por UUID, remove resíduos do live (sudoers, autologin, `live-config`, boas-vindas), pede hostname e nova senha, reativa serviços com `update-rc.d`, instala GRUB UEFI e/ou BIOS e roda `update-grub`.
- `kurani-bootcheck`: serviço SysVinit que grava `KURANI_BOOT_OK init=init ...` em `/run/kurani-boot-ok` e no console serial (`ttyS0`), usado no smoke test de QEMU.
- Menu GRUB com entrada normal, `nomodeset` e diagnóstico serial (`console=ttyS0`).

## Repositório APT e anti-quebras

- **Repositório assinado** em `https://floatingskies.github.io/kurani-next/debian` (detalhes em [repositorio-apt.md](repositorio-apt.md)).
- **`kurani-apt-guard`**: hook `DPkg::Pre-Install-Pkgs` que bloqueia instalar `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd`, `kde-full` e bloquear remover `sysvinit-core`, `initscripts`, `sysv-rc`, `eudev`, `elogind`, `libpam-elogind`, `live-config-sysvinit`, `kurani-base-config`, `kurani-magic` ou `kurani-archive-keyring`. Override: `sudo KURANI_ALLOW_BREAK=1 apt ...`.
- **`kurani-repo`**: fonte APT assinada (`signed-by`) + pin de origem 600 para os pacotes do Kurani.
- **Rebuilds upstream** com patches (`+kurani1`), controlados por `upstream/rebuild.conf`.

## SysVinit (sem systemd): o que muda

| systemd (não existe aqui) | SysVinit (Kurani) |
|---------------------------|-------------------|
| `systemctl start sddm` | `/etc/init.d/sddm start` |
| `systemctl enable zramswap` | `update-rc.d zramswap defaults` |
| `systemctl status NetworkManager` | `/etc/init.d/network-manager status` |
| `journalctl -xe` | `tail -f /var/log/syslog` ou `dmesg` |
| `systemd-resolved` | NetworkManager gera `/etc/resolv.conf` |
| `logind` | `elogind` (+ `libpam-elogind`) |
| `udev` | `eudev` |
| `systemctl poweroff` | `poweroff` / `shutdown -h now` |

Serviços próprios do Kurani: `zramswap` e `kurani-bootcheck`. `sddm`, `network-manager` e `live-config` (backend `live-config-sysvinit`) já trazem scripts `/etc/init.d/`.
