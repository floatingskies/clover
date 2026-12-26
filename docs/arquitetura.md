# Arquitetura e pacotes

## Estrutura do repositório

```text
.
├── .github/workflows/
│   ├── build-iso.yml                   # verify, build da ISO, smoke em QEMU, release
│   └── build-repo.yml                  # verify, rebuild upstream, publica APT assinado no Pages (clover-devel/clover)
├── org-profile/
│   └── profile/README.md               # perfil da organização clover-devel (publicado em clover-devel/.github)
├── site/
│   ├── index.html                      # site oficial (fonte do repositório separado clover-devel/site)
│   ├── assets/                         # CSS, JS, logo, capturas e wallpapers do site
│   ├── build.py                        # gera public/ com placeholders preenchidos
│   └── .github/workflows/pages.yml     # workflow do site no repositório clover-devel/site
├── config/
│   ├── editions/{desktop,summit,server}.env  # edições: nome, ISO, kernel, lista de pacotes
│   ├── packages.list                   # lista enxuta de pacotes APT do Desktop/Summit (sem systemd, snap ou PIM)
│   ├── packages-server.list            # lista do Clover Server (sem DE, SSH, firewall, Calamares)
│   ├── sources.list                    # Devuan Excalibur + updates + security + non-free-firmware
│   ├── excalibur-backports.list        # backports (equivalente Devuan do trixie-backports)
│   ├── apt-preferences                 # pinning 100 do backports
│   └── devuan-archive-keyring.gpg      # chave do arquivo Devuan (usada com signed-by nos scripts)
├── packaging/
│   ├── clover-base-config/             # identidade, sysctl, zram SysVinit, skel, wallpapers, logos
│   ├── clover-magic/                   # Central Clover, doctor, services, help, welcome, install
│   ├── yogurt/                   # Yogurt: gerenciador de pacotes APT (CLI + GUI GTK 3)
│   ├── clover-archive-keyring/         # chave pública do repositório APT
│   ├── clover-repo/                    # fonte APT assinada + pin 600
│   ├── clover-apt-guard/               # hook APT que protege a base
│   ├── clover-edition/                 # identidade da edição (os-release/lsb-release + /etc/clover/edition)
│   └── clover-server/                  # clover-server (sysadmin/homelab/enterprise) e clover-server-install
├── repo/
│   ├── clover-archive-keyring.gpg      # chave pública (privada no secret do GitHub)
│   └── clover.list                     # linha APT para usuários
├── upstream/
│   ├── rebuild.conf                    # pacote|patches|descrição
│   └── patches/{nano,fastfetch,htop,tmux,tree}/  # patches +clover1
├── scripts/
│   ├── 01-debootstrap.sh               # baixa debootstrap Devuan, minbase, fontes APT
│   ├── 02-chroot-setup.sh              # pacotes APT, .deb locais via dpkg, locales, update-rc.d, limpeza
│   ├── 03-build-iso.sh                 # limpeza final, SquashFS zstd, manifest, policy, ISO híbrida, SHA256SUMS
│   ├── make-local-pkgs.sh              # constrói os .deb locais a partir de packaging/
│   ├── edition.sh                      # carrega config/editions/<edição>.env
│   ├── build.sh                        # orquestrador (root, trap de umount seguro; CLOVER_EDITION=desktop|summit|server)
│   ├── verify-repo.sh                  # lint, empacotamento, políticas, dry-run, ISO e repo APT
│   ├── publish-site.sh                 # exporta site/ para clover-devel/site
│   ├── migrate-to-clover-devel.sh      # migração floatingskies -> clover-devel (dry-run/--apply)
│   ├── fix-old-repo-url.sh             # migra clover.list/pin antigos para clover-devel.github.io
│   ├── smoke-iso.sh                    # boot da ISO em QEMU até o marcador (SysVinit)
│   ├── build-repo.sh                   # monta e assina o repositório APT
│   └── rebuild-upstream.sh             # recompila upstream com patches (+cloverN)
├── docs/                               # esta documentação
├── Makefile
└── README.md
```

## Pacotes `.deb` locais

Construídos por `scripts/make-local-pkgs.sh` com `dpkg-deb --root-owner-group`, permissões padrão e `Installed-Size` calculado. São instalados no chroot com `dpkg -i` e publicados no repositório APT.

### `clover-base-config`

- `DEBIAN/control`, `conffiles`, `preinst`, `postinst`, `postrm`.
- `/etc/os-release`, `/usr/lib/os-release`, `/etc/issue`, `/etc/issue.net`, `/etc/motd` e `/etc/lsb-release`: único conflito com `base-files`. O `preinst` usa `dpkg-divert --package clover-base-config --divert <arquivo>.debian --rename`; o `postrm` remove o divert e devolve os originais.
- `/etc/default/grub.d/99-clover-branding.cfg`: `GRUB_DISTRIBUTOR="Clover"`, `GRUB_THEME="/boot/grub/themes/clover/theme.txt"`, `GRUB_DEFAULT=saved` com `GRUB_SAVEDEFAULT=true` (lembra a última entrada), `GRUB_DISABLE_OS_PROBER=false` (outros sistemas no menu) e parâmetros `zswap.enabled=0 nowatchdog` (o `postinst` roda `update-grub`). O tema fica em `/boot/grub/themes/clover/` (`theme.txt` só com logo e nome Clover GNU/Linux, `background.jpg` do Bamboo bem mais escuro, 1920x1080 em baseline SOF0 seguro para o GRUB, fontes Zilla Slab `.pf2`, painel translúcido e seleção teal do Breath, barra de timeout); a ISO live usa o mesmo tema.
- `/etc/default/zramswap`, `/etc/init.d/zramswap`, `/etc/init.d/clover-bootcheck`: zram (lz4, 75% da RAM, fallback lz4 ou zstd) e marcador de boot; o `postinst` habilita com `update-rc.d`.
- `/etc/sysctl.d/99-clover.conf`, `/etc/sudoers.d/clover-live` (0440), `/etc/live/config.conf.d/10-clover.conf`, `/etc/sddm.conf.d/10-clover.conf`, `/etc/xdg/baloofilerc`, `/etc/flatpak/remotes.d/flathub.flatpakrepo`.
- `/etc/initramfs-tools/hooks/clover-hardware` e `/etc/modprobe.d/clover-macbook.conf`: módulos de MacBook (teclado SPI, touchpad, SMC, gmux) e GPUs Intel, AMD e NVIDIA no initramfs; `hid_apple fnmode=2`. A etapa 02 regenera os initrds depois dos pacotes locais.
- `/etc/xdg/kdeglobals` e `/etc/xdg/ksplashrc`: o Quick Settings usa Clover Breath / Clover Breath Light / Clover Breath Dark e o splash padrão do KDE é o Clover Breath (`Theme=org.clover.breath.desktop`).
- `/etc/skel/`: `.config/kdeglobals` com `ColorScheme=CloverBreath`, `[Icons] Theme=breeze` e keys de tipografia em `[General]` (Noto Sans 10, 96 DPI, `hintslight`, RGB), `.config/kwinrc` com `library=org.kde.breeze`, `.config/gtk-3.0/settings.ini` e `.config/gtk-2.0/gtkrc` com tema `Breath` e ícones Breeze, `.config/konsolerc` (`DefaultProfile=Clover.profile`), o autostart das boas-vindas e ícones da área de trabalho (`central-clover`, `clover-store` para o KDE Discover, `clover-help`, `clover-rescue` e `clover-install`). KDE e SDDM usam o tema Breeze como base, com os assets Clover Breath (Manjaro Breath adaptado) e o logo do Clover; não há `appletsrc` nem layout de painel próprio.
- `/etc/fonts/conf.d/99-clover-hinting.conf`, `/etc/gtk-3.0/settings.ini` e `/etc/gtk-4.0/settings.ini`: hinting leve e RGB subpixel iguais em KDE, GTK 3/4, Konsole e Firefox.
- `/usr/share/konsole/Clover.profile` e `CloverLowContrast.colorscheme`: perfil do Konsole com contraste baixo.
- `/usr/share/plasma/desktoptheme/breeze-{light,dark}/plasmarc`: contraste discreto e transparência adaptativa no papel de parede (instalados com `dpkg-divert`; o `postrm` remove o divert), com `defaultWallpaperTheme=Clover-coast-of-emerald`.
- `/usr/share/wayland-sessions/*.desktop`: o `preinst` desvia todas as sessões Wayland com `dpkg-divert --rename` para `*.clover-disabled`, então o SDDM oferece só o Plasma X11 (`plasmax11.desktop`, com `kwin-x11`). O `postrm` devolve os arquivos.
- `/usr/lib/firefox-esr/distribution/policies.json`: pasta de favoritos **Work & Study** no Firefox ESR (Google, Gmail, Drive, Maps, Wikipedia, GitHub, Stack Overflow e YouTube), para qualquer país.
- `/usr/share/themes/{Breath,Breath-Dark}` (GTK 3/2; os temas Clover, Clover-Dark, Raspberry, Raspberry-Dark, Pop e Pop-Dark foram removidos), `/usr/share/color-schemes/` (CloverBreath e CloverBreathDark com as cores originais de BreathLight/BreathDark, além de BreathLight, BreathDark e extras), `/usr/share/plasma/desktoptheme/` (breath*, CloverBreath*), `/usr/share/plasma/look-and-feel/` (org.manjaro.breath*, org.clover.breath*), `/usr/share/pixmaps/`, `/usr/share/icons/` (hicolor e os ícones do Clover dentro do breeze e do breeze-dark, via `dpkg-divert` no preinst; todos os `start-here*` — normais, `-symbolic` e tamanhos 16 a 96, inclusive 48 — são links para `clover-logo.png`/`clover-logo.svg`). O tema de ícones Breeze colorido vem do pacote `breeze-icon-theme` (`kf6-breeze-icon-theme`) na lista de pacotes; o `postinst` atualiza o cache de ícones.

### `clover-edition`

- Gerado por `make-local-pkgs.sh` com a identidade da edição (`EDITION`, `EDITION_NAME`, `EDITION_KIND`) em `/usr/lib/clover/edition`. O `postinst` ajusta `NAME`, `PRETTY_NAME` e `CLOVER_EDITION` em `/etc/os-release` e `/usr/lib/os-release`, `DISTRIB_DESCRIPTION`/`DISTRIB_ID` em `/etc/lsb-release` e grava `/etc/clover/edition`. No Server, remove `displaymanager` da sequência do Calamares (não há DM).

### `clover-server`

- `/usr/local/bin/clover-server` (Python 3): `status`, `doctor`, `service`, `ssh`, `firewall`, `user`, `share`, `homelab`, `enterprise check|harden` e `install`; tudo com `--dry-run` e sem `systemctl`. `/usr/local/bin/clover-server-install` inicia o Calamares no console (X11 mínimo com openbox). `/etc/profile.d/clover-server.sh` mostra a dica de login. O `postinst` habilita `ssh`, `cron` e `fail2ban` com `update-rc.d`.

### `clover-magic`

- `/opt/am/`: núcleo do AM (ivan-hc/AM, GPL-3.0-or-later, commit fixado em `UPSTREAM`): `APP-MANAGER` e os módulos `database.am`, `install.am`, `management.am` e `template.am`. O wrapper `/usr/local/bin/am` exporta `AMSYNC=1` (o núcleo do AM atualiza com o pacote `clover-magic`; os apps AppImage continuam atualizando com `am -u --apps`) e executa `/opt/am/APP-MANAGER`. O `clover-am` (Python 3 + GTK 3, tema nativo) é a ação **Apps AppImage (AM + AM-GUI)** da Central: instala/atualiza e abre o AM-GUI, atualiza todos os apps AppImage, abre o AM no terminal e remove o AM-GUI.
- `/usr/local/bin/`: `central-clover` (inclui as ações App store (Discover) e Work and documents), `clover-welcome`, `clover-help`, `clover-services`, `clover-rescue` (Python 3 + GTK 3, tema nativo), `clover-init` (SysVinit ou runit), `clover-look` (Clover Breath padrão: cores, Plasma, ícones Breeze, decoração Breeze e GTK Breath; extras Breeze/Clover/Raspberry/Pop), `clover-magic-cmd`, `clover-doctor`, `clover-install`, `clover-update`, `clover-desktop-sync`, `clover-migrate` (atualiza, faz backup de `/etc` e sincroniza sem reinstalar; `--rollback` restaura), `clover-typography-sync`, `clover-wallpaper-sync`, `clover-update-check` (aviso diário de atualizações no login), `clover-backup` (backup da pasta pessoal em tar.gz), `clover-language` (escolha en/pt-BR), `clover_i18n.py` e, no pacote `yogurt`, `yogurt` (CLI unificado APT/Flatpak/Homebrew/AM + build GitHub/GitLab) e `yogurt-gui` (GUI GTK 3) (catálogo pt-BR e leitura de `~/.config/clover/language`; padrão neutro `en`).
- `/usr/share/applications/clover-wallpaper-sync.desktop`: atalho "Usar wallpaper do Plasma no SDDM".
- A loja é o KDE Discover (`plasma-discover`, do APT via PackageKit), com o atalho `clover-store.desktop` na área de trabalho. O backend Flatpak entra pela ação Flatpak + Flathub.
- `/usr/share/applications/*.desktop` e `/etc/xdg/autostart/clover-update-check.desktop` (aviso diário de atualizações).
- Dependências: `zenity`, `konsole`, `bash`, `python3`, `python3-gi`, `gir1.2-gtk-3.0`, `coreutils`, `apt`. Recomenda: `polkitd`, `kdialog`.

### `clover-calamares`

- Depende de `calamares`, `bash`, `rsync`. Conflita e substitui `calamares-settings-debian`.
- `/etc/calamares/settings.conf` e os módulos (`welcome`, `partition`, `unpackfs`, `mount`, `machineid`, `fstab`, `displaymanager`, `bootloader`, `users`, `packages`, `finished`, `shellprocess@clover-postinstall`), mais a identidade em `/etc/calamares/branding/clover/` (logo `clover-logo.png`, wordmark `clover-wordmark.png`, `show.qml` com 6 telas de apresentação usando `clover-wordmark.png`, a fonte Zilla Slab com licença OFL em `fonts/`, recursos, Yogurt unificado e dicas úteis, cores teal originais do Breath; telas verificadas visualmente em render Qt Quick offscreen).
- `/usr/local/bin/clover-store-catalog` (em `clover-magic`): baixa os dados AppStream do Debian trixie para `/var/lib/swcatalog`, troca o componente do sistema por `org.devuan.devuan`, baixa os ícones e roda `appstreamcli refresh-cache --force`. Chamado no build da ISO (etapa 02), no `clover-migrate` e na ação "Atualizar catálogo da Loja" da Central.
- `/usr/lib/clover/calamares-postinstall.sh`: limpeza pós-instalação (remove sobras do live, autologin, sudoers do live, reativa os serviços com `update-rc.d`, regenera o GRUB).

### Papéis de parede

- Os 45 papéis de parede do Clover vêm em `clover-base-config`, em `/usr/share/backgrounds/clover/`. Trinta e nove têm entrada no seletor comum do KDE em `/usr/share/wallpapers/Clover*` (incluindo Noronha, Snowfall e Sugarloaf) e seis ficam no pack do Clover Breath em `/usr/share/plasma/desktoptheme/CloverBreath*/wallpapers/` (Coast of Emerald, Emerald Coast, Bliss, Lake, Yosemite Valley Daytime e Nighttime). Os wallpapers do Manjaro Breath (Bamboo, Bamboo at Night, North e Foreland, com variantes escuras) ficam em `/usr/share/backgrounds/breath/` e em `/usr/share/wallpapers/{Bamboo,Bamboo_at_Night,North,Foreland}`; o **Coast of Emerald** é o padrão da distro, do GRUB 2, do SDDM, do Plasma e da splash. O `metadata.json` traz `Id` igual ao nome da pasta, `Name`, `License` e `Authors` (Unsplash License para as fotos do Unsplash, MIUI Stock para as imagens MIUI 12.5 Stock e Clover Project para as imagens do projeto). As imagens antigas em PNG viraram JPG em `clover-*.jpg`; Coast of Emerald, Bliss, Noronha, Snowfall e Sugarloaf têm 5376x3024. Não existe pacote extra de wallpapers.

### Metapacotes

- `clover-desktop`, `clover-devel`, `clover-design`, `clover-extras`, `clover-gaming`, `clover-multimedia`, `clover-rescue`: só declaram `Depends` e ficam publicados no repositório APT. `yogurt` traz o núcleo `/usr/lib/clover/yogurt/yogurt_core.py` (parser unificado de APT, Flatpak, Homebrew e AM + geração de `.deb` de releases GitHub/GitLab), o CLI `yogurt` e o GUI `yogurt-gui` (Python 3 + GTK 3, tema nativo, estilo Pamac/Shelly), com ação na Central Clover > Software e atalho `yogurt-gui.desktop`.
- `clover-vscode` e `clover-vscodium`: trazem `/etc/apt/sources.list.d/vscode.sources` (ou `vscodium.sources`) e a chave em `/usr/share/keyrings/` (conffiles), com `postinst`/`postrm` rodando `apt-get update`. Os editores em si (`code` e `codium`) vêm dos repositórios oficiais assinados e são instalados por `apt` (ou pela ação da Central). O `clover-extras` não depende de pacotes específicos de um país.

### `clover-archive-keyring`

- Instala `/usr/share/keyrings/clover-archive-keyring.gpg` (a chave pública do repositório).

### `clover-repo`

- `/etc/apt/sources.list.d/clover.list` com `signed-by=/usr/share/keyrings/clover-archive-keyring.gpg`.
- `/etc/apt/preferences.d/99-clover-repo`: `Pin: origin clover-devel.github.io`, `Pin-Priority: 600`.

### `clover-apt-guard`

- `/etc/apt/apt.conf.d/99clover-guard` (`DPkg::Pre-Install-Pkgs`).
- `/usr/lib/clover/apt-guard`: bloqueia instalar ou atualizar `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd` e `kde-full`; bloqueia remover ou purgar `sysvinit-core`, `initscripts`, `sysv-rc`, `eudev`, `elogind`, `libpam-elogind`, `live-config-sysvinit`, `clover-base-config`, `clover-magic` e `clover-archive-keyring`. Para permitir de propósito, use `CLOVER_ALLOW_BREAK=1`.

## Por que não existe `overlay/` copiado por cima

Antes, um diretório `overlay/` era copiado direto para o chroot. Isso sobrescreve arquivos de pacotes sem avisar o dpkg, e esse é um erro comum em derivadas. Hoje:

- toda mudança pertence a um pacote;
- o build só copia fontes APT na etapa 01 e instala `.deb` na etapa 02;
- o `verify-repo.sh` falha se algum script voltar a copiar `overlay/` para o chroot.

## Regras com a base Debian/Devuan

- Fontes: só `http://deb.devuan.org/merged` (`excalibur`, `excalibur-updates`, `excalibur-security`, `excalibur-backports`). Nada de `testing`, `sid`, `unstable` ou mistura com Debian puro.
- Backports: `Pin: release n=excalibur-backports`, `Pin-Priority: 100`.
- `deb-src` só em lista temporária nos scripts de rebuild upstream, com `signed-by` da chave Devuan versionada em `config/`.
- Sem `curl | sh`, sem `apt-mark hold`, sem `trusted=yes` ou `AllowInsecure`.
- O `verify-repo.sh` confere tudo isso no CI.

## Limpeza da imagem

Antes do `mksquashfs` (etapas 02 e 03):

- `apt autoremove --purge`, `apt clean`, listas e caches do APT;
- `/usr/share/doc`: mantém só `copyright`;
- remove `man`, `info`, `groff`, `lintian` e completions;
- locales de mensagens: só `pt_BR`, `pt`, `en`, `en_US` e `C`;
- limpa `/tmp`, `/var/tmp`, logs, `machine-id` e `resolv.conf`.

## Arquivos gerados

| Arquivo | Onde | Conteúdo |
|---|---|---|
| `clover-amd64.iso` | `dist/` | ISO híbrida BIOS+UEFI com SysVinit (runit opcional pelo `clover-init`) |
| `SHA256SUMS` | `dist/` | a ISO, `packages.manifest` e `backports.policy` |
| `packages.manifest` | `dist/` e `/.disk/packages.manifest` na ISO | pacotes instalados, versões e arquitetura |
| `backports.policy` | `dist/` e `/.disk/backports.policy` na ISO | fontes, pinning 100 e regras |
| repositório APT | branch `gh-pages` de `clover-devel/clover` | `debian/dists/excalibur`, `debian/pool/main`, chave, `clover.list`, `apt.html`, `index.html` curto |
| site oficial | repositório separado `clover-devel/site` (Pages) | `https://clover-devel.github.io/site/` (`index.html` + `assets/`) |

## Identidade visual

- Marca principal: ícone `clover-logo` (pixmaps e hicolor 256/512) e `distributor-logo.png`.
- Tux com trevo: ícone `clover-tux` do hicolor (boas-vindas). O Calamares usa o wordmark `clover-wordmark.png`.
- Assinatura Clover: `clover-wordmark.png`.
- Papel de parede padrão: **Coast of Emerald**, em `/usr/share/backgrounds/clover/clover-coast-of-emerald.jpg` e no pacote KDE do pack do Clover Breath `/usr/share/plasma/desktoptheme/CloverBreath*/wallpapers/Clover-coast-of-emerald`. O `clover-base-config` define o fundo do tema Breeze do SDDM (`theme.conf.user`, `/usr/share/sddm/themes/breeze/Coast-of-Emerald.jpg`), o fundo do GRUB 2, a splash do KDE e o papel de parede padrão do Plasma (`org.kde.breeze.desktop/contents/defaults`, com `dpkg-divert`). O `clover-desktop-sync` migra o padrão antigo (Bamboo e Emerald Coast) para o Coast of Emerald em instalações existentes, sem tocar em escolhas personalizadas; o `clover-migrate` sincroniza o SDDM depois dessa migração.
- Wallpapers do Clover: os 42 arquivos JPG/JPEG de `/usr/share/backgrounds/clover/` ficam em 36 pacotes comuns em `/usr/share/wallpapers/Clover*` e 6 no pack do Clover Breath em `/usr/share/plasma/desktoptheme/CloverBreath*/wallpapers/` (Coast of Emerald, Emerald Coast, Bliss, Lake, Yosemite Valley Daytime e Nighttime), com o crédito no nome do arquivo e no `metadata.json`. Os wallpapers Breath (Bamboo, Bamboo at Night, North, Foreland) estão em `/usr/share/backgrounds/breath/` e `/usr/share/wallpapers/`, com créditos em `BREATH-NOTICE`.
- Proteções: `clover-apt-guard` instala o hook APT (`/etc/apt/apt.conf.d/99clover-guard` + `/usr/lib/clover/apt-guard`), o wrapper `/usr/local/bin/rm`, o `clover-safety` e as funções interativas `/etc/profile.d/clover-safety.sh`. O `clover-enterprise` (em `clover-magic`) reúne painel, auditoria e perfis office/server/homelab sobre `clover-server`, `clover-profile` e o APT, sempre com SysVinit.
- SVGs: `clover-logo.svg` e `distributor-logo.svg` contêm `clover-logo.png`; `clover-tux.svg` (hicolor) contém `clover-tux.png`. O PNG fica em base64 dentro de `<image>`. Os arquivos `*-symbolic.svg` são dinâmicos (`currentColor`).
