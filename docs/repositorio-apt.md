# Repositório APT e rebuilds upstream

O Clover tem um repositório APT próprio, assinado, publicado no GitHub Pages:

- **Endereço:** `https://clover-devel.github.io/clover/debian`
- **Suíte:** `excalibur` (base Trixie). **Componente:** `main`. **Arquitetura:** `amd64`
- **Repositório principal:** `https://github.com/clover-devel/clover` (ISOs, releases, código e pacotes)
- **Branch do APT:** `gh-pages`, publicada pelo workflow `.github/workflows/build-repo.yml`
- **Página do repositório:** `https://clover-devel.github.io/clover/` (`index.html` curto + `apt.html`)
- **Lista de pacotes:** `https://clover-devel.github.io/clover/apt.html`
- **Site oficial (repositório separado):** `https://clover-devel.github.io/site/` (`https://github.com/clover-devel/site`)
- **Endereço antigo:** quem ainda usa `https://floatingskies.github.io/clover/debian` migra com `sudo bash scripts/fix-old-repo-url.sh` (ou `sudo clover-migrate`); o `clover.list` e o pin `99-clover-repo` passam a apontar para `clover-devel.github.io`.

## O que tem no repositório

1. **Pacotes do Clover** (`packaging/`):
   - `clover-base-config`, `clover-magic`, `clover-calamares`, `clover-archive-keyring`, `clover-repo`, `clover-apt-guard`;
   - metapacotes: `clover-desktop`, `clover-extras`, `clover-gaming`, `clover-devel`, `clover-design`, `clover-multimedia`, `clover-rescue`;
   - editores: `clover-vscode` e `clover-vscodium` (só chave + fonte APT assinada da Microsoft e do VSCodium; o `code` e o `codium` são baixados pelo APT direto dos repositórios oficiais, sem snap e sem `.deb` grande no `gh-pages`);
   - os índices usam `Acquire-By-Hash: yes` (diretório `by-hash/SHA256` com `Packages*` imutáveis) e a página `index.html` lista todos os pacotes com a versão.
2. **Rebuilds upstream** (`upstream/rebuild.conf` e `upstream/patches/<pacote>/`):
   - cada pacote é recompilado do código-fonte do Devuan Excalibur com os patches do Clover e ganha a versão `<versão>+clover1`;
   - exemplos: `nano` com números de linha, autoindentação, mouse, `softwrap`, `smarthome`, barra de status (`set constantshow`), `tabsize 4` e `afterends` por padrão; `fastfetch` com o logo do Clover (`src/logo/ascii/clover-logo.txt`, gerado a partir do `clover-logo.txt` da raiz, em verde Clover 256/34) reconhecido por `ID=clover`; `htop` com nome do processo (sem caminho) e destaque de processos novos/alterados; `tmux` com mouse, `focus-events` e histórico de 10000 linhas, sem integração systemd (SysVinit); e `tree` com cores por padrão no terminal (respeita `NO_COLOR` e saída em pipe).

## Assinatura

- Chave: **Clover Archive Signing Key** (`clover-archive@users.noreply.github.com`), RSA 4096, validade de 5 anos.
- Fingerprint público: `3AA0EACA866D31DE4ED14FD6C786C78AF852238B`.
- Chave pública no git: `repo/clover-archive-keyring.gpg` (e no pacote `clover-archive-keyring`).
- Chave privada: só no secret `CLOVER_GPG_PRIVATE_KEY` do GitHub Actions, nunca no git.
- Arquivos gerados: `Release`, `InRelease` (clearsign) e `Release.gpg` (assinatura destacada), com SHA256.
- O `build-repo.sh` confere a assinatura com a chave pública do git antes de dar o repositório como válido.

## Como usar no sistema

```bash
# 1. chave pública
sudo wget -O /usr/share/keyrings/clover-archive-keyring.gpg \
  https://clover-devel.github.io/clover/clover-archive-keyring.gpg

# 2. fonte APT (signed-by obrigatório)
sudo wget -O /etc/apt/sources.list.d/clover.list \
  https://clover-devel.github.io/clover/clover.list

# 3. atualizar e instalar
sudo apt update
sudo apt install clover-repo clover-apt-guard
```

No Clover ou no Devuan, também dá para instalar os pacotes `clover-archive-keyring` e `clover-repo`, que já configuram tudo.

O `clover-repo` também instala `/etc/apt/preferences.d/99-clover-repo` com `Pin: origin clover-devel.github.io` e `Pin-Priority: 600`. Assim os pacotes do Clover e os rebuilds `+cloverN` entram como atualização, sem misturar com `testing` ou `sid`. Os backports continuam com prioridade 100, só quando você pedir.

Numa instalação existente, `sudo clover-migrate` garante a chave e a lista do repositório, atualiza os pacotes e sincroniza o desktop sem reinstalar.

## Build local do repositório

```bash
make repo                          # repo-out/ sem assinatura (teste local)
make repo GPG_KEY=<KEYID>          # assinado (chave secreta já importada no gpg)
bash scripts/verify-repo.sh --no-iso --repo repo-out
```

Além dos `.deb`, o repositório publica `packages.manifest`, `backports.policy`, a regra de pinning `99-clover-repo` e `SHA256SUMS` (conferido pelo `build-repo.sh`).

O script `scripts/build-repo.sh` aceita:

- `--out DIR`: diretório de saída (padrão `repo-out`);
- `--pool-extra DIR`: inclui `.deb` de rebuilds upstream;
- `--gpg-key KEYID` (ou `CLOVER_GPG_KEY_ID`): assina `InRelease` e `Release.gpg`.

Sem chave, o script gera um `Release` sem assinatura e avisa. O workflow de publicação exige assinatura e falha se o secret não existir. O `build-repo.sh` também recusa `.deb` de editor (`code`/`codium`) e qualquer arquivo acima de 90 MB, para não estourar o limite do GitHub Pages.

## Metapacotes disponíveis

```bash
sudo apt install clover-desktop   # identidade + Central + Calamares + repo + guarda
sudo apt install clover-extras    # LibreOffice Fresh 26.x + GIMP, Inkscape, Krita, Blender, Kdenlive, OBS + ferramentas de desenvolvimento (o que é pesado fica fora da ISO padrão)
sudo apt install clover-gaming    # GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine e sysctl de jogos (estilo MX Linux)
sudo apt install clover-devel     # GCC/G++ e Clang/LLD, cmake, ninja, gdb, Rust (rustc/cargo), Python 3, Node.js/npm, git, jq, shellcheck
sudo apt install clover-design    # GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio
sudo apt install clover-multimedia # VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp, plugins do GStreamer
# Os editores não ficam no repositório do Clover (os .deb passam de 100 MB,
# limite do GitHub Pages). O pacote clover-* só adiciona a chave e a fonte
# assinada; o APT baixa o editor do repositório oficial:
sudo apt install clover-vscode && sudo apt install code     # VS Code (repositório oficial assinado da Microsoft)
sudo apt install clover-vscodium && sudo apt install codium # VSCodium (editor livre, repositório oficial assinado)
sudo apt install clover-rescue    # GParted, TestDisk, smartmontools, ddrescue, partclone, fsarchiver, memtest86+, Timeshift
```

Aplicativos que o Debian não traz entram pelo Flathub, com um clique na Central Clover (ação **OnlyOffice and Zoom (Flatpak)**) ou no KDE Discover depois de ativar o Flatpak: `org.onlyoffice.desktopeditors` e `us.zoom.Zoom`.

## Adicionar um novo rebuild upstream

1. Crie `upstream/patches/<pacote>/meu-patch.patch` (formato `patch -p1`, caminhos `a/...` e `b/...`).
2. Adicione uma linha em `upstream/rebuild.conf`:

   ```text
   <pacote>|upstream/patches/<pacote>|Descrição curta que entra no changelog
   ```

   A 4ª coluna é opcional: lista de dependências mínimas de compilação, separadas por vírgula (exemplo: `fastfetch|upstream/patches/fastfetch|Logo do Clover|cmake,debhelper-compat,pkgconf,libdbus-1-dev|yyjson`). Quando ela existe, o script instala só essas dependências e compila com `dpkg-buildpackage -d`, para não depender de Build-Depends opcionais que faltam no runner. A 5ª coluna, também opcional, é uma lista de dependências compiladas do código-fonte em `/usr/local`. Hoje é o `yyjson` 0.10.0, porque o runner Ubuntu não tem `libyyjson-dev`.

3. Faça push em `main` (ou rode `workflow_dispatch`). O job `upstream` compila e o job `publish` publica o `.deb` `<versão>+clover1` no repositório.

### Teste local do rebuild

```bash
sudo make upstream-rebuild PKG=nano
# ou só até aplicar patches e changelog (sem compilar):
sudo env CLOVER_SKIP_BUILD=1 bash scripts/rebuild-upstream.sh nano upstream-pool
```

O que o `scripts/rebuild-upstream.sh` faz:

1. monta um `sourceparts` privado com as fontes binárias do host (para resolver dependências) e uma lista temporária `deb-src` do Excalibur, updates e security com `signed-by` da chave Devuan em `config/devuan-archive-keyring.gpg`;
2. roda `apt-get update` em um diretório de listas próprio (`$CLOVER_WORK/upstream/<pkg>/lists`), sem mexer no `sources.list` do sistema;
3. instala o `build-dep` do pacote (ou as dependências mínimas da 4ª coluna do `rebuild.conf`, compilando com `-d`);
4. baixa as fontes com `apt-get source`;
5. aplica os patches com `patch -p1 --forward`;
6. adiciona `+clover1` no `debian/changelog` com `dch` (`--distribution excalibur`);
7. compila só os binários com `dpkg-buildpackage -b -us -uc -j$(nproc)` e `DEB_BUILD_OPTIONS=nocheck`;
8. copia os `.deb` para `upstream-pool/`.

## O que o workflow `build-repo.yml` faz

1. **verify:** roda `verify-repo.sh --no-iso` (lint, `.deb`, políticas).
2. **upstream:** instala `build-essential`, `dpkg-dev`, `devscripts`, `fakeroot`, `patch` e `quilt`; recompila cada linha de `upstream/rebuild.conf`; salva o artefato `upstream-debs`.
3. **publish:** importa `CLOVER_GPG_PRIVATE_KEY`, roda `build-repo.sh --out public --pool-extra upstream-pool --gpg-key <KEYID>`, valida com `verify-repo.sh --no-iso --repo public` e publica `public/` na branch `gh-pages` (somente APT, `apt.html` e `index.html` curto; o site é publicado pelo repositório separado `clover-devel/site`).
