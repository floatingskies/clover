# Kurani (kurani-next)

**Distribuição brasileira, tradicional e leve**, baseada no **Devuan Excalibur** (= Debian 13 Trixie sem systemd) com **SysVinit**, **KDE Plasma 6 enxuto** e um **repositório APT próprio no GitHub** (nosso "mini-PPA"). Herdeiro espiritual do Kurumin, trabalha junto com o upstream e protege a base contra quebras.

| | |
|---|---|
| **ISO Live/Install** | `kurani-amd64.iso` (híbrida BIOS+UEFI, padrão ~1 GB / 900+ MB, limite 2050 MB) |
| **Repositório APT** | `https://floatingskies.github.io/kurani-next/debian` (`excalibur main`, assinado) |
| **Init** | SysVinit (PID 1 = `/sbin/init`), sem systemd |
| **Desktop** | KDE Plasma 6 enxuto (sem PIM suite, sem snap, sem telemetria) |
| **Documentação** | [`docs/`](docs/README.md) |

## Destaques

- **Base sólida:** Devuan Excalibur (Debian 13 Trixie) com `sysvinit-core`, `eudev`, `elogind`, `polkitd` — sem branding do Debian (`issue`, `motd`, `lsb-release`, GRUB e Calamares com a marca Kurani).
- **Dois kernels:** o **atual** pelo `excalibur-backports` (ex.: 7.x) como padrão, e o **LTS** 6.12 da base como alternativa no GRUB.
- **ISO enxuto (~1 GB):** o desktop essencial (Plasma 6, Calamares, recuperação, dois kernels, `fastfetch`) cabe em 900+ MB. O que pesa (LibreOffice Fresh 26.x, GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio, toolchain de desenvolvimento) fica no metapacote **`kurani-extras`**, do repositório APT.
- **Instalador Calamares** com configuração própria para SysVinit (`kurani-calamares`): particiona, instala GRUB BIOS/UEFI, remove resíduos do live e reativa serviços com `update-rc.d`.
- **Recuperação:** GParted, TestDisk/PhotoRec, smartmontools, ddrescue, partclone, fsarchiver, memtest86+, Timeshift e a central `kurani-rescue` (com pacote de diagnóstico).
- **Extras sob demanda:** `kurani-extras` (escritório, design e desenvolvimento), `kurani-gaming` (GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine e sysctl de jogos, estilo MX Linux), além de `kurani-devel` e `kurani-design`.
- **Drivers sob demanda:** Central com **NVIDIA** (driver 550 do backports, nvidia-settings, Vulkan, GSP) e **Broadcom** (firmware `firmware-brcm80211`/brcmfmac no ISO + `broadcom-sta-dkms`/wl e `firmware-b43-installer`).
- **Metapacotes no repo:** `kurani-desktop`, `kurani-extras`, `kurani-gaming`, `kurani-devel`, `kurani-design`, `kurani-rescue`.
- **Logo do Kurani em todo lugar:** tema de ícones `Kurani`/`KuraniDark` (Kickoff, Kicker e Dashboard com `kurani-logo`), SVG dinâmico `kurani-logo`/`distributor-logo` (`-symbolic`, segue claro/escuro do painel/tema via `currentColor`/`ColorScheme-Text` do Breeze) e `fastfetch` com o ASCII art do `kurani-logo.txt` em azul-marinho: config padrão em `/etc/xdg/fastfetch/config.jsonc` (vale já no ISO) e patch `+kurani1` com detecção por `ID=kurani`.
- **Customizações como pacotes `.deb` locais:** `kurani-base-config`, `kurani-magic`, `kurani-calamares`, `kurani-repo`, `kurani-archive-keyring`, `kurani-apt-guard` — nada é copiado por cima de arquivos do Debian/Devuan.
- **Central Kurani (Python + Qt6):** interface moderna com categorias, busca, cartões com estado instalado/não instalado, tema claro/escuro e prévia do comando real (NVIDIA, Broadcom, firmware, codecs, zram, Flatpak, Steam/Lutris, otimização para jogos, paletas de cores (Aparência), LibreOffice Fresh, kernels atual/LTS, dev, design, TRIM, reparo de APT, GRUB, Timeshift, diagnóstico, recuperação, logs), com `--dry-run` e logs em `/var/log/kurani/`.
- **Experiência de uso:** boas-vindas em PyQt6 em português com atalhos grandes (e sem "Instalar" depois de instalado; ícone some da Área de Trabalho e da Central), ferramentas da Central abrindo com um clique, português do Brasil primeiro no Live, no Calamares e no sistema instalado, troca de paleta ao vivo pela Central (sem sudo e sem logoff), `plasmarc`/KWin/Konsole coerentes (painel escuro com Gato Preto, blur/transparência), pastas XDG (`Documents`, `Downloads`, `Music`, `Pictures`, `Videos`) criadas no login e na instalação, e Calamares com contraste corrigido em toda a janela (QSS em `#mainApp`/`#sidebarApp`).
- **Usabilidade:** `kurani-doctor` (diagnóstico), `kurani-services` (serviços SysVinit), `kurani-rescue`, `kurani-help`, `kurani-welcome`, instalador `kurani-install` (abre o Calamares).
- **Anti-quebras:** `kurani-apt-guard` bloqueia `systemd`/`snapd` e a remoção da base; backports com pin 100; `verify-repo.sh` valida tudo no CI.
- **Repositório pré-instalado:** `kurani-repo` + `kurani-archive-keyring` já vêm no ISO e no sistema instalado (lista assinada + pin 600 + índices atualizados no pós-instalação), com `kurani-update` e a ação **Repositório Kurani** na Central para atualizar e reparar. Utilitários leves inclusos: Gwenview, Spectacle (`kde-spectacle`), KIO Extras, `kde-config-gtk-style`, p7zip.
- **Repositório próprio:** pacotes do Kurani + rebuilds de upstream com patches (`+kurani1`, exemplos: `nano`, `fastfetch`), `Acquire-By-Hash`, assinados com a chave do repositório e publicados no GitHub Pages.
- **Versão 2.0 "Gato Preto" (atual), próxima 3.0 "Lobo Guará":** plano em [`VERSION`](VERSION) e [`docs/versoes.md`](docs/versoes.md). Pacotes com `Version: 2.0.0`; marca nos arquivos do sistema, Calamares, Central, Ajuda e terminal.
- **Visual e polimento (só Breeze, sem temas de terceiros):** 26 wallpapers em `/usr/share/backgrounds/kurani/` e cada um também como pacote de wallpaper nativo do KDE (`/usr/share/wallpapers/Kurani-*`: `metadata.json` + `contents/images` + `screenshot`), então aparecem no seletor de papéis de parede do Plasma; removidos os 4 wallpapers AI (`amazonia`, `lago-e-floresta`, `montanhas`, `praia`). Paletas completas — **Gato Preto** (escuro preto, padrão), **Aqua** (claro estilo macOS Sequoia), **Catppuccin Mocha/Latte**, **Tokyo Night/Day** — sem mistura claro/escuro, cada uma com seu esquema do Konsole (`kurani-look <paleta>`, ou Central > Aparência). SDDM/Konsole/lock screen/splash com a identidade Kurani, tema próprio de GRUB e Calamares com contraste corrigido (`stylesheet.qss`) e senha mínima de 2 caracteres, sem limite máximo e sem checagem de dicionário.

## Construir a ISO

```bash
sudo apt-get install -y ca-certificates curl wget xz-utils gpgv dpkg-dev \
    xorriso squashfs-tools zstd mtools dosfstools grub-pc-bin grub-efi-amd64-bin fdisk parted
sudo make build          # valida o repo, gera dist/kurani-amd64.iso + SHA256SUMS + manifest + policy
make verify              # lint, .deb, políticas, dry-run e smoke da ISO
make smoke-iso           # boot em QEMU até o marcador SysVinit (KURANI_BOOT_OK)
```

## Usar o repositório APT

```bash
sudo wget -O /usr/share/keyrings/kurani-archive-keyring.gpg \
  https://floatingskies.github.io/kurani-next/kurani-archive-keyring.gpg
sudo wget -O /etc/apt/sources.list.d/kurani.list \
  https://floatingskies.github.io/kurani-next/kurani.list
sudo apt update
sudo apt install kurani-repo kurani-apt-guard
```

## Estrutura (resumo)

```text
config/      listas de pacotes, fontes Devuan/backports, pinning e keyring Devuan
packaging/   pacotes .deb locais (base-config, magic/Python+Qt6, calamares, repo,
             keyring, apt-guard) + metapacotes (desktop, extras, gaming, devel, design, rescue)
repo/        chave pública e kurani.list do repositório APT
upstream/    rebuild.conf + patches/ (ex.: nano e fastfetch +kurani1)
kurani-logo.txt  ASCII art oficial do logo (usado no patch do fastfetch e na Central)
scripts/     01/02/03 build da ISO, build.sh, make-local-pkgs.sh, build-repo.sh,
             rebuild-upstream.sh, verify-repo.sh, smoke-iso.sh
docs/        documentação completa (propósito, features, versões, build, APT, arquitetura, CI)
.github/     workflows build-iso.yml e build-repo.yml
Makefile     build, verify, check-size, smoke-iso, repo, upstream-rebuild, clean
```

## Documentação

- [Propósito e filosofia](docs/proposito.md)
- [Recursos (features)](docs/features.md)
- [Versões do Kurani (2.0 Gato Preto → 3.0 Lobo Guará)](docs/versoes.md)
- [Arquitetura e pacotes](docs/arquitetura.md)
- [Build da ISO e testes](docs/build.md)
- [Repositório APT e rebuilds upstream](docs/repositorio-apt.md)
- [CI/CD (GitHub Actions)](docs/ci-cd.md)
- [Solução de problemas](docs/solucao-de-problemas.md)

## Licença e créditos

Projeto comunitário inspirado no Kurumin (Carlos E. Morimoto). Base Devuan GNU+Linux (Excalibur, derivada do Debian Trixie) — respeite as licenças dos pacotes distribuídos. Wallpapers e logos do Kurani fornecidos pelo autor do projeto; wallpapers extras do Unsplash sob a Unsplash License (créditos no nome de cada arquivo).
