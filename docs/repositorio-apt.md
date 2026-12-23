# Repositório APT (mini-PPA) e rebuilds upstream

O Kurani publica um repositório APT próprio, assinado, no GitHub Pages:

- **URL:** `https://floatingskies.github.io/kurani-next/debian`
- **Suíte:** `excalibur` (base Trixie) · **Componente:** `main` · **Arquitetura:** `amd64`
- **Branch:** `gh-pages`, publicada pelo workflow `.github/workflows/build-repo.yml`
- **Página:** `https://floatingskies.github.io/kurani-next/`

## Conteúdo

1. **Pacotes locais do Kurani** (`packaging/`):
   - `kurani-base-config`, `kurani-magic`, `kurani-calamares`, `kurani-archive-keyring`, `kurani-repo`, `kurani-apt-guard`;
   - metapacotes: `kurani-desktop`, `kurani-extras`, `kurani-gaming`, `kurani-devel`, `kurani-design`, `kurani-rescue`.
   - `status`/índices usam `Acquire-By-Hash: yes` (diretório `by-hash/SHA256` com `Packages*` imutáveis) e a página `index.html` lista todos os pacotes com versão.
2. **Rebuilds upstream** (`upstream/rebuild.conf` + `upstream/patches/<pacote>/`):
   - cada pacote é recompilado do código-fonte do Devuan Excalibur com os patches do Kurani e ganha versão `<versão>+kurani1`;
   - exemplos incluídos: `nano` com números de linha, autoindentação, mouse, `softwrap`, `smarthome`, barra de status (`set constantshow`), `tabsize 4` e `afterends` por padrão; e `fastfetch` com logo próprio do Kurani (`src/logo/ascii/kurani-logo.txt`, gerado a partir do `kurani-logo.txt` da raiz, em azul-marinho 256/24) detectado por `ID=kurani`.

## Assinatura

- Chave: **Kurani Archive Signing Key** (`kurani-archive@users.noreply.github.com`), RSA 4096, validade 5 anos.
- Fingerprint público: `3AA0EACA866D31DE4ED14FD6C786C78AF852238B`.
- Chave pública versionada: `repo/kurani-archive-keyring.gpg` (e no pacote `kurani-archive-keyring`).
- Chave privada: **apenas** no secret `KURANI_GPG_PRIVATE_KEY` do repositório no GitHub Actions (nunca no git).
- Arquivos gerados: `Release`, `InRelease` (clearsign) e `Release.gpg` (assinatura destacada), SHA256.
- O `build-repo.sh` autoverifica a assinatura com a chave pública versionada antes de considerar o repositório válido.

## Como usar no sistema

```bash
# 1. chave pública
sudo wget -O /usr/share/keyrings/kurani-archive-keyring.gpg \
  https://floatingskies.github.io/kurani-next/kurani-archive-keyring.gpg

# 2. fonte APT (signed-by obrigatório)
sudo wget -O /etc/apt/sources.list.d/kurani.list \
  https://floatingskies.github.io/kurani-next/kurani.list

# 3. atualizar e instalar
sudo apt update
sudo apt install kurani-repo kurani-apt-guard
```

Ou, dentro do Kurani/Devuan, instale os pacotes `kurani-archive-keyring` e `kurani-repo` (eles configuram tudo).

O pacote `kurani-repo` também instala `/etc/apt/preferences.d/99-kurani-repo` com `Pin: origin floatingskies.github.io` e `Pin-Priority: 600`: pacotes do Kurani e rebuilds `+kuraniN` entram como atualização sem misturar com `testing`/`sid`. O backports continua em prioridade 100 (opt-in).

## Build local do repositório

```bash
make repo                          # repo-out/ sem assinatura (teste local)
make repo GPG_KEY=<KEYID>          # assinado (chave secreta já importada no gpg)
bash scripts/verify-repo.sh --no-iso --repo repo-out
```

O script `scripts/build-repo.sh` aceita:

- `--out DIR` — diretório de saída (padrão `repo-out`);
- `--pool-extra DIR` — inclui `.deb` de rebuilds upstream;
- `--gpg-key KEYID` (ou `KURANI_GPG_KEY_ID`) — assina `InRelease`/`Release.gpg`.

Sem chave, o script gera `Release` **não assinado** e avisa; o workflow de publicação exige assinatura e falha se o secret não existir.

## Metapacotes disponíveis

```bash
sudo apt install kurani-desktop   # identidade + Central + Calamares + repo + guarda
sudo apt install kurani-extras    # LibreOffice Fresh 26.x + GIMP, Inkscape, Krita, Blender, Kdenlive, OBS + dev (o que pesa e fica fora do ISO padrão)
sudo apt install kurani-gaming    # GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine e sysctl de jogos (estilo MX Linux)
sudo apt install kurani-devel     # git, build-essential, cmake, gdb, Python 3, jq, shellcheck
sudo apt install kurani-design    # GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio
sudo apt install kurani-rescue    # GParted, TestDisk, smartmontools, ddrescue, partclone, fsarchiver, memtest86+, Timeshift
```

## Adicionar um novo rebuild upstream

1. Crie `upstream/patches/<pacote>/meu-patch.patch` (formato `patch -p1`, caminhos `a/...` e `b/...`).
2. Adicione uma linha em `upstream/rebuild.conf`:

   ```text
   <pacote>|upstream/patches/<pacote>|Descrição curta que entra no changelog
   ```

   A 4ª coluna é opcional: lista de dependências mínimas de compilação separadas por vírgula (ex.: `fastfetch|upstream/patches/fastfetch|Logo do Kurani|cmake,debhelper-compat,pkgconf,libdbus-1-dev|yyjson`). Quando presente, o script instala só essas dependências e compila com `dpkg-buildpackage -d`, evitando Build-Depends opcionais que faltam no runner. A 5ª coluna (opcional) é uma lista de dependências compiladas do código-fonte em `/usr/local` — hoje `yyjson` 0.10.0, porque o runner Ubuntu não tem `libyyjson-dev`.

3. Faça push em `main` (ou rode `workflow_dispatch`). O job `upstream` compila e o job `publish` publica o `.deb` `<versão>+kurani1` no repositório.

### Teste local do rebuild

```bash
sudo make upstream-rebuild PKG=nano
# ou só até aplicar patches/changelog (sem compilar):
sudo env KURANI_SKIP_BUILD=1 bash scripts/rebuild-upstream.sh nano upstream-pool
```

O script `scripts/rebuild-upstream.sh`:

1. monta um `sourceparts` privado com as fontes binárias do host (para resolver dependências) e uma lista temporária `deb-src` do Excalibur, updates e security com `signed-by` da chave Devuan versionada em `config/devuan-archive-keyring.gpg`;
2. roda `apt-get update` em diretório de listas próprio (`$KURANI_WORK/upstream/<pkg>/lists`), sem tocar no `sources.list` do sistema;
3. instala `build-dep` do pacote (ou as dependências mínimas da 4ª coluna do `rebuild.conf`, compilando com `-d`);
4. baixa as fontes com `apt-get source`;
5. aplica os patches com `patch -p1 --forward`;
6. adiciona `+kurani1` no `debian/changelog` via `dch` (`--distribution excalibur`);
7. compila apenas binários com `dpkg-buildpackage -b -us -uc -j$(nproc)` e `DEB_BUILD_OPTIONS=nocheck`;
8. copia os `.deb` para `upstream-pool/`.

## Fluxo do workflow `build-repo.yml`

1. **verify:** `verify-repo.sh --no-iso` (lint, `.deb`, políticas).
2. **upstream:** instala `build-essential`, `dpkg-dev`, `devscripts`, `fakeroot`, `patch`, `quilt`; recompila cada linha de `upstream/rebuild.conf`; salva o artefato `upstream-debs`.
3. **publish:** importa `KURANI_GPG_PRIVATE_KEY`, roda `build-repo.sh --out public --pool-extra upstream-pool --gpg-key <KEYID>`, valida com `verify-repo.sh --no-iso --repo public` e publica `public/` na branch `gh-pages`.
