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

Roda em `push` em `main` que mexe em packaging, repo, upstream, config, `clover-logo.txt`, scripts do repositório ou no workflow, e por `workflow_dispatch`. Environment: `curl`, `apt-ftparchive`, `gnupg`. O site (`site/`) fica em repositório separado e não dispara este workflow.

Jobs:

1. **verify**: o mesmo lint, empacotamento e políticas (`verify-repo.sh --no-iso`).
2. **upstream**: instala as ferramentas de compilação e recompila cada pacote de `upstream/rebuild.conf` com `scripts/rebuild-upstream.sh`; artefato `upstream-debs`.
3. **publish**:
   - importa a chave do secret `CLOVER_GPG_PRIVATE_KEY` num chaveiro isolado em `$RUNNER_TEMP/clover-gnupg` (removido no fim do job) e pega o `KEYID`;
   - roda `scripts/build-repo.sh --out public --pool-extra upstream-pool --gpg-key "$KEYID"` (gera `packages.manifest`, `backports.policy`, `99-clover-repo` e `SHA256SUMS`);
   - roda `scripts/verify-repo.sh --no-iso --repo public`;
   - o `build-repo.sh` recusa `.deb` de editor (`code`/`codium`) e arquivos acima de 90 MB antes de publicar;
   - publica `public/` (somente o repositório APT, `apt.html` e um `index.html` curto) na branch `gh-pages` com `peaceiris/actions-gh-pages@v4`.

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

## GitHub Pages (APT e site em repositórios separados)

A organização `clover-devel` publica duas páginas independentes:

1. **Repositório APT (`clover-devel/clover`)**: a branch `gh-pages` publica `/clover/` (`https://clover-devel.github.io/clover/`). Continuam nela os arquivos do APT (`debian/`, `clover.list`, `clover-archive-keyring.gpg`, `InRelease`, `SHA256SUMS`, `packages.manifest`, `backports.policy`, `99-clover-repo`), a lista completa de pacotes em `apt.html` e um `index.html` curto que aponta para o site e para `apt.html`. O `build-repo.sh` não copia mais `site/` para o `gh-pages`.
2. **Site (`clover-devel/site`)**: repositório separado (`https://github.com/clover-devel/site`) com `index.html`, `assets/`, `build.py` e `.github/workflows/pages.yml`; publica em `https://clover-devel.github.io/site/`. O workflow busca `VERSION` no `clover-devel/clover`, conta as linhas de `https://clover-devel.github.io/clover/packages.manifest`, roda `build.py` (substitui `{{CLOVER_VERSION}}` e `{{REPO_PACKAGE_COUNT}}`) e publica o Pages. A fonte continua em `site/` no repositório principal e é exportada com `bash scripts/publish-site.sh --apply` (ou pelo script de migração).

## Migração de `floatingskies` para `clover-devel`

O script de manutenção `scripts/migrate-to-clover-devel.sh` roda em dry-run por padrão; com `--apply` ele:

- reescreve referências antigas (`floatingskies/clover` e `floatingskies.github.io/clover`) nos arquivos rastreados;
- transfere `floatingskies/clover` para `clover-devel/clover` via `gh api` (ou só atualiza o `origin` se o repositório novo já existir);
- envia `main` e tags para o repositório novo;
- publica o site em `clover-devel/site` (`scripts/publish-site.sh`) e configura o Pages;
- publica o perfil da organização em `clover-devel/.github` (fonte em `org-profile/`);
- com `--apt`, roda `scripts/fix-old-repo-url.sh` para migrar `clover.list` e o pin `99-clover-repo` de instalações existentes.

O `fix-old-repo-url.sh` também está disponível separadamente para atualizar instalações antigas (`sudo bash scripts/fix-old-repo-url.sh`), e o `clover-migrate` faz a mesma troca de endereço antes do `apt-get update`.

## Rodando os workflows na mão

```bash
gh workflow run build-iso.yml  -f squash_comp=zstd -f zstd_level=19 --repo clover-devel/clover
gh workflow run build-repo.yml --repo clover-devel/clover
gh run list --repo clover-devel/clover
gh run watch <run-id> --repo clover-devel/clover
```
