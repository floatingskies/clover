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

- **Base sólida:** Devuan Excalibur (Debian 13 Trixie) com `sysvinit-core`, `eudev`, `elogind`, `polkitd`.
- **Customizações como pacotes `.deb` locais:** `kurani-base-config`, `kurani-magic`, `kurani-repo`, `kurani-archive-keyring`, `kurani-apt-guard` — nada é copiado por cima de arquivos do Debian/Devuan.
- **Central Kurani:** botões mágicos didáticos (NVIDIA, firmware, codecs, zram, Flatpak, Steam/Lutris, kernel do backports) que mostram o comando real no Konsole, com `--dry-run` e logs em `/var/log/kurani/`.
- **Usabilidade:** `kurani-doctor` (diagnóstico), `kurani-services` (serviços SysVinit), `kurani-help`, `kurani-welcome`, instalador `kurani-install`.
- **Anti-quebras:** `kurani-apt-guard` bloqueia `systemd`/`snapd` e a remoção da base; backports com pin 100; `verify-repo.sh` valida tudo no CI.
- **Repositório próprio:** pacotes do Kurani + rebuilds de upstream com patches (`+kurani1`, exemplo: `nano`), assinados com a chave do repositório e publicados no GitHub Pages.
- **Visual:** 23 wallpapers em `/usr/share/backgrounds/kurani/` e logos em `pixmaps`/`hicolor`.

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
packaging/   5 pacotes .deb locais (base-config, magic, repo, keyring, apt-guard)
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
