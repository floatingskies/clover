# Perfil da organização Clover-devel

Este diretório é a fonte do perfil público da organização
[`clover-devel`](https://github.com/clover-devel) no GitHub.

- `profile/README.md` é publicado no repositório especial
  [`clover-devel/.github`](https://github.com/clover-devel/.github) como
  `profile/README.md`.
- O script `scripts/migrate-to-clover-devel.sh` cria o repositório `.github`
  (se faltar) e envia `org-profile/` para `main`.

Para atualizar o perfil:

```bash
bash scripts/migrate-to-clover-devel.sh --apply --skip-transfer --skip-push --skip-site
```
