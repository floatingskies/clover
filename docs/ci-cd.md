# CI/CD (GitHub Actions)

Cada edição tem o seu workflow de build, todos com o mesmo job de verificação (`verify-repo.sh --no-iso`):

| Workflow | Edição | ISO | Limite |
|---|---|---|---|
| `.github/workflows/build-iso.yml` | Desktop | `clover-amd64.iso` | 2050 MB |
| `.github/workflows/build-iso-summit.yml` | Clover Summit | `clover-summit-amd64.iso` | 2050 MB |
| `.github/workflows/build-iso-server.yml` | Clover Server | `clover-server-amd64.iso` | 1200 MB |

Os workflows Summit e Server aceitam `workflow_dispatch` (`squash_comp`, `zstd_level`), rodam em `push` (tags `v*` e `main` nos caminhos de build) e em `pull_request` quando o workflow muda. Publicam a ISO, `SHA256SUMS`, `packages.manifest` e `backports.policy` como artefatos e em Releases `v*`.

## `.github/workflows/build-iso.yml`

Roda em `push` em `main` e em tags `v*`, em `pull_request` que mexe em config, packaging, scripts, Makefile ou no próprio workflow, e por `workflow_dispatch` (com os campos `squash_comp` e `zstd_level`).

Jobs:

1. **verify** (`ubuntu-24.04`): instala `shellcheck`, `python3-yaml` e `dpkg-dev`, e roda `scripts/verify-repo.sh --no-iso`.
2. **build-iso** (depende do verify):
   - instala `curl`, `wget`, `xz-utils`, `gpgv`, `xorriso`, `squashfs-tools`, `zstd`, `mtools`, `dosfstools`, `grub-pc-bin`, `grub-efi-amd64-bin`, `grub-common`, `dpkg-dev`, `python3-yaml` e `ovmf`;
   - guarda em cache (`actions/cache`) o `debootstrap`, a chave do Devuan e os `.deb` baixados (`$CLOVER_WORK/cache`), e tenta HTTPS se o HTTP do espelho falhar;
   - roda `scripts/build.sh` uma vez, com `CLOVER_MAX_ISO_MB=2050`, gerando `clover-amd64.iso` (SysVinit);
   - roda `make check-size MAX_ISO_MB=2050` (tamanho e `SHA256SUMS`);
   - roda `verify-repo.sh --iso dist/clover-amd64.iso`;
   - publica os artefatos `clover-amd64.iso`, `SHA256SUMS`, `packages.manifest` e `backports.policy`, além dos logs em `build-logs`;
   - em tags `v*`, cria uma GitHub Release com todos esses arquivos.
3. **smoke-iso** (depende do build-iso): instala `qemu-system-x86`, `ovmf` e `xorriso`, baixa a ISO e roda o boot em QEMU no modo BIOS (kernel/initrd extraídos) e no modo UEFI (`smoke-iso.sh --uefi`, boot real da ISO como CD-ROM pelo OVMF, com o GRUB). Os dois esperam `CLOVER_BOOT_OK init=init` na serial.

## `.github/workflows/build-repo.yml`

Roda em `push` em `main` que mexe em packaging, `site`, repo, upstream, config, `clover-logo.txt`, scripts do repositório ou no workflow, e por `workflow_dispatch`. Environment: `curl`, `apt-ftparchive`, `gnupg`.

Jobs:

1. **verify**: o mesmo lint, empacotamento e políticas (`verify-repo.sh --no-iso`).
2. **upstream**: instala as ferramentas de compilação e recompila cada pacote de `upstream/rebuild.conf` com `scripts/rebuild-upstream.sh`; artefato `upstream-debs`.
3. **publish**:
   - importa a chave do secret `CLOVER_GPG_PRIVATE_KEY` num chaveiro isolado em `$RUNNER_TEMP/clover-gnupg` (removido no fim do job) e pega o `KEYID`;
   - roda `scripts/build-repo.sh --out public --pool-extra upstream-pool --gpg-key "$KEYID"` (gera `packages.manifest`, `backports.policy`, `99-clover-repo` e `SHA256SUMS`);
   - roda `scripts/verify-repo.sh --no-iso --repo public`;
   - o `build-repo.sh` recusa `.deb` de editor (`code`/`codium`) e arquivos acima de 90 MB antes de publicar;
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

A branch `gh-pages` é a fonte do Pages do repositório (`/clover/`). O `index.html` publicado é o site da distro (edições, downloads das ISOs na release mais recente, recursos, tema e instruções do repositório APT). O `apt.html` mantém a lista completa de pacotes e os links do repositório, e os arquivos do APT (`/debian`, `clover.list`, chave, `InRelease`, `SHA256SUMS`) continuam na raiz do `gh-pages`. O `build-repo.sh` copia `site/assets/` e gera `index.html` a partir de `site/index.html`, substituindo a versão e o total de pacotes.

## Rodando os workflows na mão

```bash
gh workflow run build-iso.yml  -f squash_comp=zstd -f zstd_level=19 --repo floatingskies/clover
gh workflow run build-repo.yml --repo floatingskies/clover
gh run list --repo floatingskies/clover
gh run watch <run-id> --repo floatingskies/clover
```
