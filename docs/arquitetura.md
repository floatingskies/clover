# Arquitetura e pacotes

## Estrutura do repositório

```text
.
├── .github/workflows/
│   ├── build-iso.yml                   # verify, build da ISO, smoke em QEMU, release
│   └── build-repo.yml                  # verify, rebuild upstream, publica APT assinado no Pages
├── config/
│   ├── packages.list                   # lista enxuta de pacotes APT (sem systemd/snap/PIM)
│   ├── sources.list                    # Devuan Excalibur + updates + security + non-free-firmware
│   ├── excalibur-backports.list        # backports (equivalente Devuan do trixie-backports)
│   ├── apt-preferences                 # pinning 100 do backports
│   └── devuan-archive-keyring.gpg      # chave do arquivo Devuan (usada com signed-by nos scripts)
├── packaging/
│   ├── clover-base-config/             # branding, sysctl, zram SysVinit, skel, wallpapers, logos
│   ├── clover-magic/                   # Central Clover, doctor, services, help, welcome, install
│   ├── clover-archive-keyring/         # chave pública do repositório APT
│   ├── clover-repo/                    # fonte APT assinada + pin 600
│   └── clover-apt-guard/               # hook APT anti-quebras
├── repo/
│   ├── clover-archive-keyring.gpg      # chave pública (privada no secret do GitHub)
│   └── clover.list                     # linha APT para usuários
├── upstream/
│   ├── rebuild.conf                    # pacote|patches|descrição
│   └── patches/nano/clover-usability.patch
├── scripts/
│   ├── 01-debootstrap.sh               # baixa debootstrap Devuan, minbase, fontes APT
│   ├── 02-chroot-setup.sh              # pacotes APT, .deb locais via dpkg, locales, update-rc.d, limpeza
│   ├── 03-build-iso.sh                 # limpeza final, SquashFS zstd, manifest, policy, ISO híbrida, SHA256SUMS
│   ├── make-local-pkgs.sh              # constrói os .deb locais a partir de packaging/
│   ├── build.sh                        # orquestrador (root, trap de umount seguro)
│   ├── verify-repo.sh                  # lint, empacotamento, políticas, dry-run, ISO e repo APT
│   ├── smoke-iso.sh                    # boot da ISO em QEMU até o marcador (SysVinit ou OpenRC)
│   ├── build-repo.sh                   # monta e assina o repositório APT
│   └── rebuild-upstream.sh             # recompila upstream com patches (+cloverN)
├── docs/                               # esta documentação
├── Makefile
└── README.md
```

## Pacotes `.deb` locais

Construídos por `scripts/make-local-pkgs.sh` com `dpkg-deb --root-owner-group`, permissões canônicas e `Installed-Size` calculado. São instalados no chroot com `dpkg -i` e publicados no repositório APT.

### `clover-base-config`

- `DEBIAN/control`, `conffiles`, `preinst`, `postinst`, `postrm`.
- `/etc/os-release`, `/usr/lib/os-release`, `/etc/issue`, `/etc/issue.net`, `/etc/motd` e `/etc/lsb-release`: **conflito inevitável** com `base-files`. O `preinst` usa `dpkg-divert --package clover-base-config --divert <arquivo>.debian --rename`; o `postrm` remove o divert e restaura os originais. Nada é sobrescrito em silêncio.
- `/etc/default/grub.d/99-clover-branding.cfg`: `GRUB_DISTRIBUTOR="Clover"`, `GRUB_THEME=""` (menu padrão do GRUB, sem tema do Clover nem do Devuan) e parâmetros `zswap.enabled=0 nowatchdog` (o `postinst` roda `update-grub`).
- `/etc/default/zramswap`, `/etc/init.d/zramswap`, `/etc/init.d/clover-bootcheck`: zram (lz4, 75% da RAM, fallback lz4/zstd) e marcador de boot; `postinst` habilita com `update-rc.d`.
- `/etc/sysctl.d/99-clover.conf`, `/etc/sudoers.d/clover-live` (0440), `/etc/live/config.conf.d/10-clover.conf`, `/etc/sddm.conf.d/10-clover.conf`, `/etc/xdg/baloofilerc`, `/etc/flatpak/remotes.d/flathub.flatpakrepo`.
- `/etc/initramfs-tools/hooks/clover-hardware` e `/etc/modprobe.d/clover-macbook.conf`: módulos de MacBooks (teclado SPI, touchpad, SMC, gmux) e GPUs Intel/AMD/NVIDIA no initramfs; `hid_apple fnmode=2`. O passo 02 regenera os initrds depois dos pacotes locais.
- `/etc/skel/`: apenas `.config/kdeglobals` mínimo (só `[Icons] Theme=Clover`, o logo do menu), autostart das boas-vindas e ícones da Área de Trabalho. KDE e SDDM ficam vanilla (Breeze); nenhum `kwinrc`, `plasmarc`, `appletsrc`, esquema de cores ou perfil do Konsole é instalado.
- `/usr/share/themes/{Clover,Clover-Dark,Raspberry,Raspberry-Dark,Pop,Pop-Dark}` (GTK 3), `/usr/share/pixmaps/`, `/usr/share/icons/` (Clover, CloverDark, hicolor).

### `clover-magic`

- `/usr/local/bin/`: `central-clover`, `clover-welcome`, `clover-help`, `clover-services`, `clover-rescue` (Python 3 + GTK 3, native theme), `clover-init` (init freedom), `clover-look` (themes), `clover-magic-cmd`, `clover-doctor`, `clover-install`, `clover-update`, `clover-desktop-sync`.
- `/usr/share/applications/*.desktop`.
- Depends: `zenity`, `konsole`, `bash`, `python3`, `python3-gi`, `gir1.2-gtk-3.0`, `coreutils`, `apt`; recommends `polkitd`, `kdialog` (KDE apps).

### `clover-calamares`

- Depende de `calamares`, `bash`, `rsync`; conflita/substitui `calamares-settings-debian`.
- `/etc/calamares/settings.conf` + módulos (`welcome`, `partition`, `unpackfs`, `mount`, `machineid`, `fstab`, `displaymanager`, `bootloader`, `users`, `packages`, `finished`, `shellprocess@clover-postinstall`) + branding em `/etc/calamares/branding/clover/`.
- `/usr/lib/clover/calamares-postinstall.sh`: limpeza pós-instalação (remove resíduos do live, autologin, sudoers do live, reativa serviços com `update-rc.d` ou `rc-update add` conforme `/etc/clover-init.conf`, regenera o GRUB).

### `clover-wallpapers` (extra da comunidade)

- Opcional, não entra no ISO padrão; também é dependência do `clover-extras`.
- `/usr/share/backgrounds/clover/` (`clover-main.jpg` + 20 wallpapers Unsplash + wordmark) e `/usr/share/wallpapers/Clover-*` para o seletor de papéis de parede do KDE.

### Metapacotes

- `clover-desktop`, `clover-devel`, `clover-design`, `clover-extras`, `clover-gaming`, `clover-rescue`: só declaram `Depends`; publicados no repositório APT.

### `clover-archive-keyring`

- Instala `/usr/share/keyrings/clover-archive-keyring.gpg` (chave pública do repositório).

### `clover-repo`

- `/etc/apt/sources.list.d/clover.list` com `signed-by=/usr/share/keyrings/clover-archive-keyring.gpg`.
- `/etc/apt/preferences.d/99-clover-repo`: `Pin: origin floatingskies.github.io`, `Pin-Priority: 600`.

### `clover-apt-guard`

- `/etc/apt/apt.conf.d/99clover-guard` (`DPkg::Pre-Install-Pkgs`).
- `/usr/lib/clover/apt-guard`: bloqueia instalar/atualizar `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd`, `kde-full`; bloqueia remover/purgar `sysvinit-core`, `initscripts`, `sysv-rc`, `eudev`, `elogind`, `libpam-elogind`, `live-config-sysvinit`, `clover-base-config`, `clover-magic`, `clover-archive-keyring`. Override consciente: `CLOVER_ALLOW_BREAK=1`.

## Por que não há `overlay/` copiado por cima

Antigamente um `overlay/` era copiado direto para o chroot. Isso sobrescreve arquivos de pacotes sem registro no dpkg (o erro clássico de derivadas). Hoje:

- todas as customizações pertencem a um pacote;
- o build só copia fontes APT na etapa 01 e instala `.deb` na etapa 02;
- `verify-repo.sh` falha se algum script voltar a copiar `overlay/` para o chroot.

## Contrato Debian/Devuan

- Fontes: apenas `http://deb.devuan.org/merged` (`excalibur`, `excalibur-updates`, `excalibur-security`, `excalibur-backports`). Sem `testing`, `sid`, `unstable` ou mistura com Debian puro.
- Backports: `Pin: release n=excalibur-backports`, `Pin-Priority: 100`.
- `deb-src` só em lista temporária nos scripts (rebuild upstream), com `signed-by` da chave Devuan versionada em `config/`.
- Sem `curl | sh`, sem `apt-mark hold`, sem `trusted=yes` / `AllowInsecure`.
- `verify-repo.sh` valida todos esses pontos no CI.

## Limpeza da imagem

Antes do `mksquashfs` (etapas 02 e 03):

- `apt autoremove --purge`, `apt clean`, listas e caches do APT;
- `/usr/share/doc`: mantém apenas `copyright`;
- remove `man`, `info`, `groff`, `lintian`, completions;
- locales de mensagens: só `pt_BR`, `pt`, `en`, `en_US`, `C`;
- limpa `/tmp`, `/var/tmp`, logs, `machine-id`, `resolv.conf`.

## Artefatos gerados

| Artefato | Onde | Conteúdo |
|----------|------|----------|
| `clover-sysvinit-amd64.iso` | `dist/` | ISO híbrida BIOS+UEFI com SysVinit (padrão) |
| `clover-openrc-amd64.iso` | `dist/` | ISO híbrida BIOS+UEFI com OpenRC (fallback SysVinit no menu) |
| `SHA256SUMS` | `dist/` | todas as ISOs + `packages-<init>.manifest` + `backports-<init>.policy` |
| `packages-<init>.manifest` | `dist/` e `/.disk/packages.manifest` na ISO | pacotes instalados, versões, arquitetura |
| `backports-<init>.policy` | `dist/` e `/.disk/backports.policy` na ISO | fontes, pinning 100 e regras |
| repositório APT | branch `gh-pages` | `debian/dists/excalibur`, `debian/pool/main`, chave, `clover.list`, `index.html` |

## Identidade visual

- Marca principal ("K"): ícone `clover-logo` (pixmaps + hicolor 256/512) e `distributor-logo.png`.
- Tux + Clover: ícone `clover-tux` (instalador e boas-vindas).
- Assinatura "Clover": `clover-wordmark.png`.
- Wallpaper padrão: Breeze do KDE (upstream).
- Extras da comunidade: pacote `clover-wallpapers` com `clover-main.jpg` + 20 wallpapers Unsplash (1920x1080), com o crédito no nome do arquivo.
- Logos: `clover-logo.png` (from the project artwork) and `clover-tux.png` are embedded (base64 `<image>`) in `clover-logo.svg`, `distributor-logo.svg` and `clover-tux.svg`; the `*-symbolic.svg` files stay dynamic (`currentColor`).
