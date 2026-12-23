# Kurani (kurani-next)

**Distribuição brasileira, tradicional e leve**, baseada no **Devuan Excalibur** (= Debian 13 Trixie sem systemd) com **SysVinit**, **KDE Plasma 6 enxuto** e um **repositório APT próprio no GitHub** (nosso "mini-PPA"). Herdeiro espiritual do Kurumin, trabalha junto com o upstream e protege a base contra quebras.

| | |
|---|---|
| **ISO Live/Install** | `kurani-amd64.iso` (híbrida BIOS+UEFI, alvo ~1,94 GB, limite 2050 MB) |
| **Repositório APT** | `https://floatingskies.github.io/kurani-next/debian` (`excalibur main`, assinado) |
| **Init** | SysVinit (PID 1 = `/sbin/init`), sem systemd |
| **Desktop** | KDE Plasma 6 enxuto (sem PIM suite, sem snap, sem telemetria) |
| **Documentação** | [`docs/`](docs/README.md) |

## Destaques

- **Base sólida:** Devuan Excalibur (Debian 13 Trixie) com `sysvinit-core`, `eudev`, `elogind`, `polkitd` — sem branding do Debian (`issue`, `motd`, `lsb-release`, GRUB e Calamares com a marca Kurani).
- **Dois kernels:** o **atual** pelo `excalibur-backports` (ex.: 7.x) como padrão, e o **LTS** 6.12 da base como alternativa no GRUB.
- **Escritório:** **LibreOffice Fresh** (série 26.x do backports: Writer, Calc, Impress, Draw, GTK3, pt-BR).
- **Instalador Calamares** com configuração própria para SysVinit (`kurani-calamares`): particiona, instala GRUB BIOS/UEFI, remove resíduos do live e reativa serviços com `update-rc.d`.
- **Recuperação:** GParted, TestDisk/PhotoRec, smartmontools, ddrescue, partclone, fsarchiver, memtest86+, Timeshift e a central `kurani-rescue` (com pacote de diagnóstico).
- **Áreas prontas:** desenvolvimento (git, build-essential, cmake, gdb, Python 3, jq, tree), design (GIMP, Inkscape no ISO; Krita, Blender, Kdenlive, OBS via `kurani-design`).
- **Metapacotes no repo:** `kurani-desktop`, `kurani-devel`, `kurani-design`, `kurani-rescue`.
- **Customizações como pacotes `.deb` locais:** `kurani-base-config`, `kurani-magic`, `kurani-calamares`, `kurani-repo`, `kurani-archive-keyring`, `kurani-apt-guard` — nada é copiado por cima de arquivos do Debian/Devuan.
- **Central Kurani (Python + Qt6):** interface moderna com categorias, busca, cartões com estado instalado/não instalado, tema claro/escuro e prévia do comando real (NVIDIA, firmware, codecs, zram, Flatpak, Steam/Lutris, LibreOffice Fresh, kernels atual/LTS, dev, design, TRIM, reparo de APT, GRUB, Timeshift, diagnóstico, recuperação, logs), com `--dry-run` e logs em `/var/log/kurani/`.
- **Usabilidade:** `kurani-doctor` (diagnóstico), `kurani-services` (serviços SysVinit), `kurani-rescue`, `kurani-help`, `kurani-welcome`, instalador `kurani-install` (abre o Calamares).
- **Anti-quebras:** `kurani-apt-guard` bloqueia `systemd`/`snapd` e a remoção da base; backports com pin 100; `verify-repo.sh` valida tudo no CI.
- **Repositório próprio:** pacotes do Kurani + rebuilds de upstream com patches (`+kurani1`, exemplo: `nano`), `Acquire-By-Hash`, assinados com a chave do repositório e publicados no GitHub Pages.
- **Visual e polimento:** 23 wallpapers em `/usr/share/backgrounds/kurani/`, logos em `pixmaps`/`hicolor`, esquema de cores `KuraniBlue`, SDDM/Konsole/lock screen/splash com a identidade Kurani e tema próprio de GRUB.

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
             keyring, apt-guard) + metapacotes (desktop, devel, design, rescue)
repo/        chave pública e kurani.list do repositório APT
upstream/    rebuild.conf + patches/ (ex.: nano +kurani1)
scripts/     01/02/03 build da ISO, build.sh, make-local-pkgs.sh, build-repo.sh,
             rebuild-upstream.sh, verify-repo.sh, smoke-iso.sh
docs/        documentação completa (propósito, features, build, APT, arquitetura, CI)
.github/     workflows build-iso.yml e build-repo.yml
Makefile     build, verify, check-size, smoke-iso, repo, upstream-rebuild, clean
```

## Documentação

- [Propósito e filosofia](docs/proposito.md)
- [Recursos (features)](docs/features.md)
- [Arquitetura e pacotes](docs/arquitetura.md)
- [Build da ISO e testes](docs/build.md)
- [Repositório APT e rebuilds upstream](docs/repositorio-apt.md)
- [CI/CD (GitHub Actions)](docs/ci-cd.md)
- [Solução de problemas](docs/solucao-de-problemas.md)

## Licença e créditos

Projeto comunitário inspirado no Kurumin (Carlos E. Morimoto). Base Devuan GNU+Linux (Excalibur, derivada do Debian Trixie) — respeite as licenças dos pacotes distribuídos. Wallpapers e logos do Kurani fornecidos pelo autor do projeto; wallpapers extras do Unsplash sob a Unsplash License (créditos no nome de cada arquivo).
