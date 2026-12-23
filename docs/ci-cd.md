# CI/CD (GitHub Actions)

## `.github/workflows/build-iso.yml`

Dispara em `push` (main, tags `v*`), `pull_request` (mudanças em config/packaging/scripts/Makefile/workflow) e `workflow_dispatch` (inputs `squash_comp`, `zstd_level`).

Jobs:

1. **verify** (`ubuntu-24.04`): instala `shellcheck`, `python3-yaml`, `dpkg-dev` e roda `scripts/verify-repo.sh --no-iso`.
2. **build-iso** (depende de verify):
   - instala `curl`, `wget`, `xz-utils`, `gpgv`, `xorriso`, `squashfs-tools`, `zstd`, `mtools`, `dosfstools`, `grub-pc-bin`, `grub-efi-amd64-bin`, `grub-common`, `dpkg-dev`, `python3-yaml`;
   - roda `scripts/build.sh` com `KURANI_MAX_ISO_MB=2050`;
   - `make check-size MAX_ISO_MB=2050` (tamanho + `SHA256SUMS`);
   - `verify-repo.sh --iso dist/kurani-amd64.iso`;
   - publica artefatos: `kurani-amd64.iso`, `SHA256SUMS`, `packages.manifest`, `backports.policy`; logs em `build-logs`;
   - em tags `v*`, cria GitHub Release com os 4 arquivos.
3. **smoke-iso** (depende de build-iso): instala `qemu-system-x86` e `xorriso`, baixa a ISO e roda `scripts/smoke-iso.sh dist/kurani-amd64.iso 300` (espera `KURANI_BOOT_OK init=init`).

## `.github/workflows/build-repo.yml`

Dispara em `push` em `main` (mudanças em packaging/repo/upstream/config/scripts do repo/workflow) e `workflow_dispatch`. Environment: `curl`, `apt-ftparchive`, `gnupg`.

Jobs:

1. **verify**: mesmo lint/empacotamento/políticas (`verify-repo.sh --no-iso`).
2. **upstream**: instala ferramentas de compilação e recompila cada pacote de `upstream/rebuild.conf` via `scripts/rebuild-upstream.sh`; artefato `upstream-debs`.
3. **publish**:
   - importa a chave do secret `KURANI_GPG_PRIVATE_KEY` e obtém o `KEYID`;
   - `scripts/build-repo.sh --out public --pool-extra upstream-pool --gpg-key "$KEYID"`;
   - `scripts/verify-repo.sh --no-iso --repo public`;
   - publica `public/` na branch `gh-pages` com `peaceiris/actions-gh-pages@v4`.

Concorrência: grupo `kurani-apt-repo`, sem cancelar builds em andamento.

## Segredos

| Secret | Uso |
|--------|-----|
| `KURANI_GPG_PRIVATE_KEY` | chave privada ASCII-armored que assina `InRelease`/`Release.gpg`. Obrigatória no job `publish`. |

Não há outros segredos: o `GITHUB_TOKEN` (permissão `contents: write`) é usado para a branch `gh-pages` e para a Release.

### Rotação da chave

1. Gere uma nova chave RSA 4096 (`Kurani Archive Signing Key <kurani-archive@users.noreply.github.com>`).
2. Exporte a pública para `repo/kurani-archive-keyring.gpg` e para `packaging/kurani-archive-keyring/usr/share/keyrings/kurani-archive-keyring.gpg` (novo `Version` no control do pacote).
3. Atualize o secret `KURANI_GPG_PRIVATE_KEY`.
4. Faça push: o workflow recompila o repositório, assina com a nova chave e valida contra a pública versionada.

## GitHub Pages

A branch `gh-pages` é a fonte do Pages do repositório (`/kurani-next/`). O `index.html` publicado tem instruções de uso, links para `kurani.list`, chave e `Packages`.

## Rodando os workflows manualmente

```bash
gh workflow run build-iso.yml  -f squash_comp=zstd -f zstd_level=19 --repo floatingskies/kurani-next
gh workflow run build-repo.yml --repo floatingskies/kurani-next
gh run list --repo floatingskies/kurani-next
gh run watch <run-id> --repo floatingskies/kurani-next
```
