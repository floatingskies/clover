<div align="center">

<img src="https://raw.githubusercontent.com/clover-devel/clover/main/clover-logo.png" alt="Clover GNU/Linux" width="120" height="120">

# Clover GNU/Linux

**Uma distro GNU/Linux leve, estável e livre do systemd — feita para durar no seu computador.**

[![Base](https://img.shields.io/badge/base-Devuan%20Excalibur-2f7d3a)](https://www.devuan.org/)
[![Init](https://img.shields.io/badge/init-SysVinit%20(runit%20opcional)-1f6f9e)](https://github.com/clover-devel/clover)
[![Desktop](https://img.shields.io/badge/desktop-KDE%20Plasma%206%20(X11)-1d99f3)](https://github.com/clover-devel/clover)
[![Pacotes](https://img.shields.io/badge/pacotes-APT%20assinado-35bfa4)](https://clover-devel.github.io/clover/debian)

[Site oficial](https://clover-devel.github.io/site/) ·
[Repositório APT](https://clover-devel.github.io/clover/debian) ·
[Downloads](https://github.com/clover-devel/clover/releases) ·
[Documentação](https://github.com/clover-devel/clover/tree/main/docs) ·
[Versões](https://github.com/clover-devel/clover/blob/main/docs/versoes.md)

</div>

## Propósito

O Clover existe para quem quer usar o computador no dia a dia sem brigar com o sistema. Ele parte do **Devuan Excalibur estável** (base Debian 13, sem `systemd`) e entrega uma experiência pronta: **KDE Plasma 6 em X11**, **SysVinit** (com `runit` opcional), `apt` e os repositórios do Devuan a funcionar como esperado, sem `snap`, sem telemetria e sem pacotes que ninguém pediu.

A ideia não é reescrever o Linux nem inventar modas: é montar uma base **limpa, previsível e auditável**, com as ferramentas práticas que costumam faltar na primeira hora — e que roda bem em PCs de 10 a 15 anos, notebooks modestos e máquinas atuais.

## Objetivo

- **Facilitar o uso diário:** Central Clover com módulos de sistema, atualizações, repositórios, rede, usuários, backups, drivers e ajustes; **Yogurt** (CLI + GUI) como gerenciador de pacotes APT, `.deb` locais, Flatpak e AppImage.
- **Manter atualização segura:** repositório APT próprio, **assinado**, com `Acquire-By-Hash`, pin 600 e proteção contra mistura com `testing`/`sid`; ISOs públicas nas releases.
- **Preservar a liberdade de init:** SysVinit por padrão; trocar de init nunca deixa o sistema sem boot.
- **Ser acessível e internacional:** texto simples, atalhos de teclado, nomes acessíveis (ATK), interface em inglês neutro e português (pt-BR), padrões neutros de idioma, teclado e fuso horário.
- **Crescer sem quebrar:** mudanças pequenas, modulares e empacotadas como `.deb`; migração de instalações existentes sem reinstalar.

## O que mantemos

| Repositório | O que é | Onde |
|---|---|---|
| **`clover-devel/clover`** | Distro, código-fonte, empacotamento `.deb`, scripts de build das ISOs, documentação e releases (Desktop, Summit, Server e Netinstall). A branch `gh-pages` publica o **repositório APT assinado** e a página de pacotes (`apt.html`). | [github.com/clover-devel/clover](https://github.com/clover-devel/clover) |
| **`clover-devel/site`** | Site oficial da distro, em **repositório separado**, publicado pelo GitHub Pages com workflow próprio | [Site](https://clover-devel.github.io/site/) · [Repositório](https://github.com/clover-devel/site) |
| **`clover-devel/.github`** | Perfil da organização (este texto) | [github.com/clover-devel/.github](https://github.com/clover-devel/.github) |

### No repositório principal

- **Sistema base (`clover-base-config`):** identidade, tema Clover Breath, ícones Breeze com a logo do Clover, splash, SDDM Breeze, wallpapers, `sysctl`, `zram` e scripts de sessão.
- **Ferramentas (`clover-magic`):** `central-clover`, `clover-doctor`, `clover-help`, `clover-migrate`, `clover-rescue`, `clover-install`, `clover-services`, `clover-update` e utilitários de desktop.
- **Gerenciador de pacotes (`yogurt`):** CLI e GUI GTK 3 com busca no APT (literal), ícones reais dos apps, aba de atualizações, instalação de `.deb` local e backends opcionais Flatpak/Homebrew/AM.
- **Metapacotes:** `clover-desktop`, `clover-devel`, `clover-design`, `clover-extras`, `clover-gaming`, `clover-multimedia`, `clover-rescue` e editores (`clover-vscode`, `clover-vscodium`).
- **Repositório APT:** `clover-repo` + `clover-archive-keyring` + `clover-apt-guard`; rebuilds upstream com patches `+cloverN`.
- **ISOs e releases:** Desktop (`clover-amd64.iso`), Summit (`clover-summit-amd64.iso`, kernel LTS), Server (`clover-server-amd64.iso`) e Netinstall (`clover-netinstall-amd64.iso`).
- **Site e documentação:** fonte do site em `site/`, publicada no repositório separado; manuais em `docs/`.

### O que não está no escopo

- Não somos um fork do Debian: os pacotes continuam vindo do Devuan e do Debian.
- Não é rolling release: seguimos o Excalibur estável e os backports são opt-in (prioridade 100).
- Sem `systemd`, sem `snap`, sem repositórios não assinados e sem `curl | sh`.
- A chave privada que assina o repositório **nunca** fica no git: fica nos segredos do GitHub Actions.

## Usar o repositório APT

```bash
sudo install -m 0644 clover-archive-keyring.gpg /usr/share/keyrings/
echo "deb [signed-by=/usr/share/keyrings/clover-archive-keyring.gpg] https://clover-devel.github.io/clover/debian excalibur main" \
  | sudo tee /etc/apt/sources.list.d/clover.list
sudo apt update
```

Ou instale `clover-archive-keyring`, `clover-repo` e `clover-apt-guard` no sistema.

## Participar

- Encontrou um problema? Abra uma [issue](https://github.com/clover-devel/clover/issues).
- Quer contribuir? Leia a [documentação](https://github.com/clover-devel/clover/tree/main/docs), faça um fork e envie um pull request pequeno e temático.
- Mantido por **floatingskies** e contribuidores da comunidade Clover.
