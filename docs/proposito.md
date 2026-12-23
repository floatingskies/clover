# Propósito e filosofia

## O que é o Kurani

O **Kurani** (`kurani-next`) é uma distribuição Linux **brasileira**, **tradicional** e **leve**, herdeira espiritual do Kurumin. Ela é construída sobre o **Devuan Excalibur 6**, que é o **Debian 13 Trixie** reconstruído **sem systemd** e com **SysVinit** (mais `eudev`, `elogind` e `polkitd`).

A ideia é ser "um Fedora do Debian/Devuan" no sentido de **caminhar junto com o upstream**: a base continua sendo Debian/Devuan (atualizações de segurança, kernel, KDE Plasma 6.3, Firefox ESR, PipeWire), e o Kurani adiciona por cima um **repositório próprio assinado** com:

- seus pacotes de identidade, usabilidade e proteção;
- **rebuilds binários de pacotes upstream** com patches de melhoria (`+kurani1`).

## Por que Devuan Excalibur

O Debian 13 Trixie oficial depende do systemd. Para uma distro genuinamente **sem systemd e com SysVinit** — a mesma linha do Devuan e do MX Linux — a base correta é o Devuan Excalibur: mesmo Trixie, mesmos pacotes, sem `systemd`, `systemd-sysv` ou `libpam-systemd`.

O backports usado é o `excalibur-backports`, o equivalente Devuan do `trixie-backports`.

## Princípios

1. **Trabalhar com o upstream, sem quebrar:** nada de misturar `testing`/`sid`, nada de `curl | sh`, nada de repositório sem assinatura. Fontes oficiais + repositório Kurani assinado.
2. **Nada de mutação destrutiva fora do APT:** customizações vivem em pacotes `.deb` locais registrados no dpkg. O único conflito inevitável (`/etc/os-release`) usa `dpkg-divert`.
3. **Tradicional e compreensível:** SysVinit, `/etc/init.d`, `update-rc.d`, comandos visíveis. A Central Kurani mostra o comando real antes de executar — o usuário aprende Debian/Devuan por baixo dos panos.
4. **Leve e privado:** KDE Plasma enxuto, sem PIM suite (`kmail`, `akregator`, `kontact`), sem `snapd`, sem telemetria, sem flatpaks pré-instalados. Flatpak/Flathub apenas como suporte sob demanda.
5. **Cuidado com hardware modesto:** zram com 50% da RAM e zstd, `vm.swappiness=100`, KWin sem blur/animações pesadas, Baloo desligado.
6. **Brasileiro e acolhedor:** padrões em português, ajuda rápida em PT-BR, boas-vindas no primeiro login, wallpapers e identidade próprios.

## O que o Kurani é

- Uma ISO **Live/Install** híbrida (BIOS + UEFI), com usuário live `kurani` e instalador guiado.
- Um **repositório APT** (`mini-PPA`) no GitHub Pages, com chave de assinatura própria.
- Um conjunto de **pacotes de melhoria e proteção** (`kurani-base-config`, `kurani-magic`, `kurani-repo`, `kurani-archive-keyring`, `kurani-apt-guard`).
- Uma **automação de rebuild upstream** com patches versionados e changelog `+kuraniN`.

## O que o Kurani não é

- Não é um fork do Debian: os pacotes continuam vindo do Devuan/Debian.
- Não é rolling release: acompanha o Excalibur estável e seus backports (pin 100, opt-in).
- Não tem systemd, snap ou loja de aplicativos pesada.
- Não guarda chave privada no repositório: a chave de assinatura vive em um secret do GitHub Actions.

## Público

Pessoas que querem um Linux de desktop fácil, bonito e leve, em português, que funcione em máquinas modestas, sem systemd e sem telemetria — e que também gostam de aprender como o sistema funciona.
