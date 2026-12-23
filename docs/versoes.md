# Versões do Kurani

O Kurani usa versionamento por lançamentos com codinome de animal, começando na
versão 2.0 (a base 1.0 foi a fase de desenvolvimento interno do `kurani-next`).
O plano oficial fica no arquivo [`VERSION`](../VERSION) na raiz do repositório.

| Versão | Codinome | Estado | Tema padrão |
| --- | --- | --- | --- |
| **2.0** | **Gato Preto** | **Atual** | Gato Preto (escuro preto), paletas claras/escuras em Aparência |
| 3.0 | Lobo Guará | Próxima | a definir (mesmo visual Breeze + paletas) |

## Onde a versão aparece

- `os-release` / `lsb-release` / `issue` / `issue.net` / `motd`: `Kurani 2.0 (Gato Preto)`, com a próxima `3.0 (Lobo Guará)` anunciada;
- pacotes `.deb` do repositório: `Version: 2.0.0`;
- instalador Calamares: branding `Kurani 2.0 (Gato Preto)` e `show.qml`;
- Central Kurani (barra lateral, Sobre) e Ajuda do Kurani;
- `kurani-look --text` e `kurani-help --version`.

## Como preparar a próxima versão (3.0 Lobo Guará)

1. Atualizar `VERSION`: `KURANI_VERSION="3.0"`, `KURANI_CODENAME="Lobo Guará"` e definir os campos `KURANI_NEXT_*` da versão seguinte.
2. Atualizar a marca em `packaging/kurani-base-config/{etc/{os-release,lsb-release,issue,issue.net,motd},usr/lib/os-release}`, `packaging/kurani-calamares/etc/calamares/branding/kurani/{branding.desc,show.qml}` e `Version:` nos `packaging/*/DEBIAN/control`.
3. Atualizar os textos de versão da Central Kurani (`APP_VERSION`, Sobre) e da Ajuda (`APP_VERSION`, `RELEASE`).
4. Trocar a paleta padrão, se for o caso, em `kdeglobals`, `etc/skel/.local/share/konsole/Kurani.profile` e `usr/share/konsole/Kurani.profile`.
5. Atualizar as checagens de versão em `scripts/verify-repo.sh` e rodar `bash scripts/verify-repo.sh --no-iso` (e o build da ISO no CI).
6. Atualizar a documentação (`README.md`, `docs/features.md`, este arquivo) e publicar o repositório/ISO.

## Histórico

- **2.0 Gato Preto** — paleta preta padrão e 6 paletas Breeze (Gato Preto, Aqua, Catppuccin Mocha/Latte, Tokyo Night/Day) com Konsole combinando; troca pela Central > Aparência; wallpapers nativos no seletor do KDE (26, sem os 4 AI); Calamares com contraste corrigido e senha mínima de 2 sem dicionário; Ajuda reescrita em Python + PyQt6; versão nos pacotes (2.0.0).
- **1.0 (base interna)** — Devuan Excalibur/Debian 13 sem systemd, Plasma 6, Calamares, repo APT assinado, ISO híbrida.
