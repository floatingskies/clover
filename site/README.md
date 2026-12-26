# Clover GNU/Linux — site oficial (repositório separado)

Site estático da distro Clover GNU/Linux, mantido no repositório separado
`clover-devel/site` e publicado em:

- Site: `https://clover-devel.github.io/site/`
- Repositório do site: `https://github.com/clover-devel/site`

O repositório principal da distro é `https://github.com/clover-devel/clover`.
O repositório APT assinado fica na branch `gh-pages` de `clover-devel/clover`:
`https://clover-devel.github.io/clover/debian`.

## Conteúdo

- `index.html` — página inicial (versão `{{CLOVER_VERSION}}` e total de pacotes
  `{{REPO_PACKAGE_COUNT}}` são substituídos no build).
- `assets/` — CSS, JS, logo, capturas e papéis de parede usados pelo site.
- `build.py` — gera `public/` com os placeholders preenchidos e copia `assets/`.
- `.github/workflows/pages.yml` — busca `VERSION` em `clover-devel/clover` e o
  total de pacotes em `packages.manifest` do repositório APT, roda `build.py` e
  publica no GitHub Pages.

## Testar localmente

```bash
python3 build.py --out /tmp/clover-site --version 26.12.16 --count 22
python3 -m http.server -d /tmp/clover-site 8000
```

## Publicar mudanças

O site é desenvolvido no diretório `site/` do repositório principal e
exportado para este repositório separado com:

```bash
bash scripts/publish-site.sh            # mostra o plano
bash scripts/publish-site.sh --apply    # envia site/ para clover-devel/site
```

O workflow `.github/workflows/pages.yml` roda sozinho no push para `main`.
