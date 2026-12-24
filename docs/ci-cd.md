# CI/CD (GitHub Actions)

## `.github/workflows/build-iso.yml`

Roda em `push` em `main` e em tags `v*`, em `pull_request` que mexe em config, packaging, scripts, Makefile ou no próprio workflow, e por `workflow_dispatch` (com os campos `squash_comp` e `zstd_level`).

Jobs:

1. **verify** (`ubuntu-24.04`): instala `shellcheck`, `python3-yaml` e `dpkg-dev`, e roda `scripts/verify-repo.sh --no-iso`.
2. **build-iso** (depende do verify):
   - instala `curl`, `wget`, `xz-utils`, `gpgv`, `xorriso`, `squashfs-tools`, `zstd`, `mtools`, `dosfstools`, `grub-pc-bin`, `grub-efi-amd64-bin`, `grub-common`, `dpkg-dev` e `python3-yaml`;
   - roda `scripts/build.sh` duas vezes, com `CLOVER_INIT=sysvinit` e `CLOVER_INIT=openrc`, sempre com `CLOVER_MAX_ISO_MB=2050`;
   - roda `make check-size MAX_ISO_MB=2050 CLOVER_INIT=<init>` para cada ISO (tamanho e `SHA256SUMS` com os dois arquivos);
   - roda `verify-repo.sh --iso dist/clover-sysvinit-amd64.iso` e `--iso dist/clover-openrc-amd64.iso`;
   - publica os artefatos `clover-sysvinit-amd64.iso`, `clover-openrc-amd64.iso`, `SHA256SUMS`, `packages-sysvinit.manifest`, `packages-openrc.manifest`, `backports-sysvinit.policy` e `backports-openrc.policy`, além dos logs em `build-logs`;
   - em tags `v*`, cria uma GitHub Release com todos esses arquivos.
3. **smoke-iso** (depende do build-iso): instala `qemu-system-x86` e `xorriso`, baixa as duas ISOs e roda `scripts/smoke-iso.sh` em `clover-sysvinit-amd64.iso` (espera `CLOVER_BOOT_OK init=init`) e em `clover-openrc-amd64.iso` (espera `CLOVER_BOOT_OK init=openrc-init`).

## `.github/workflows/build-repo.yml`

Roda em `push` em `main` que mexe em packaging, repo, upstream, config, scripts do repositório ou no workflow, e por `workflow_dispatch`. Environment: `curl`, `apt-ftparchive`, `gnupg`.

Jobs:

1. **verify**: o mesmo lint, empacotamento e políticas (`verify-repo.sh --no-iso`).
2. **upstream**: instala as ferramentas de compilação e recompila cada pacote de `upstream/rebuild.conf` com `scripts/rebuild-upstream.sh`; artefato `upstream-debs`.
3. **publish**:
   - importa a chave do secret `CLOVER_GPG_PRIVATE_KEY` e pega o `KEYID`;
   - roda `scripts/build-repo.sh --out public --pool-extra upstream-pool --gpg-key "$KEYID"`;
   - roda `scripts/verify-repo.sh --no-iso --repo public`;
   - publica `public/` na branch `gh-pages` com `peaceiris/actions-gh-pages@v4`.

Concorrência: grupo `clover-apt-repo`, sem cancelar builds em andamento.

## Segredos

| Secret | Uso |
|---|---|
| `CLOVER_GPG_PRIVATE_KEY` | chave privada ASCII-armored que assina `InRelease` e `Release.gpg`. Obrigatória no job `publish`. |

Não há outros segredos. O `GITHUB_TOKEN` (com permissão `contents: write`) é usado para a branch `gh-pages` e para a Release.

### Trocar a chave

1. Gere uma chave RSA 4096 nova (`Clover Archive Signing Key <clover-archive@users.noreply.github.com>`).
2. Exporte a pública para `repo/clover-archive-keyring.gpg` e para `packaging/clover-archive-keyring/usr/share/keyrings/clover-archive-keyring.gpg` (com `Version` novo no control do pacote).
3. Atualize o secret `CLOVER_GPG_PRIVATE_KEY`.
4. Faça push. O workflow recompila o repositório, assina com a chave nova e confere com a pública do git.

## GitHub Pages

A branch `gh-pages` é a fonte do Pages do repositório (`/clover/`). O `index.html` publicado tem as instruções de uso, links para o `clover.list`, para a chave e para o `Packages`.

## Rodando os workflows na mão

```bash
gh workflow run build-iso.yml  -f squash_comp=zstd -f zstd_level=19 --repo floatingskies/clover
gh workflow run build-repo.yml --repo floatingskies/clover
gh run list --repo floatingskies/clover
gh run watch <run-id> --repo floatingskies/clover
```
