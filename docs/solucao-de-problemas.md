# Solução de problemas

## Build da ISO

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| Falha ao baixar debootstrap/keyring | Espelho Devuan fora ou bloqueado | Tente `DEVUAN_MIRROR=http://deb.devuan.org/merged` de novo |
| `debootstrap` reclama da chave | `gpgv` ausente no host | Instale `gpgv` |
| `dpkg -i` dos pacotes locais falha | Conflito de arquivo com pacote da lista | Veja o log da etapa 02; o dono do arquivo deve virar `dpkg-divert` ou sair da lista |
| Aborta com "systemd foi instalado" | Algum pacote puxou systemd | Remova o pacote de `config/packages.list` |
| `grub-mkrescue: unknown mode '-rock'` | Opção `-rock` repassada ao xorriso | Já corrigido em `03-build-iso.sh` (grub-mkrescue já usa Rock Ridge) |
| ISO não dá boot em UEFI | Falta `grub-efi-amd64-bin`/`mtools` no host | Instale os pacotes e rode de novo |
| ISO > 2050 MB | Docs/locales não limpos ou pacote grande novo | Veja o log da etapa 03 e rode `make clean` |
| Build falha com "target is busy" no umount | Processo usando arquivo no chroot | O trap usa `umount -l`; rode `make clean` e tente de novo |
| Build travado com mount preso | Execução interrompida | `make clean` desmonta `/proc`, `/sys`, `/dev`, `/dev/pts`, `/run` e limpa `/tmp/clover-build` |

## Sistema live

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| Sem rede no live | `network-manager` parado | `sudo /etc/init.d/network-manager start` |
| Login gráfico não aparece | Serviço `sddm` parado | `sudo /etc/init.d/sddm start`; veja `tail -f /var/log/syslog` |
| Autologin não entra no Plasma | Sessão Wayland em vez de X11 | Ajuste `Session=` em `/etc/sddm.conf.d/10-clover.conf` |
| Desktop não abre a Central Clover | `.desktop` sem execução | `chmod +x ~/Desktop/central-clover.desktop` |
| zram não está ativo | Serviço parado ou kernel sem zram | `sudo /etc/init.d/zramswap start`; `clover-doctor --text` |
| Dúvida sobre comandos/serviços | — | Abra `clover-help` ou `clover-doctor` |

## Instalação no disco

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| Instalador aborta em "disco em uso" | Tentou instalar no próprio pendrive live | Escolha outro disco (`lsblk`) |
| GRUB UEFI não instalado | Sem partição EFI ou firmware legado | O instalador tenta UEFI e BIOS; verifique `/sys/firmware/efi` |
| Sistema instalado pede senha do usuário `clover` | Normal | A senha foi definida durante a instalação |

## Repositório APT e CI

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| `The following signatures couldn't be verified ... NO_PUBKEY` no rebuild upstream | Chave do Devuan não aplicada à lista `deb-src` | Já corrigido: `rebuild-upstream.sh` usa `[signed-by=config/devuan-archive-keyring.gpg]` |
| `is not signed` no `apt update` do CI | `deb-src` sem `signed-by` ou keyring ausente | Verifique `config/devuan-archive-keyring.gpg` e o `SRC_LIST` gerado |
| `GPG error` ao assinar/publicar | Secret `CLOVER_GPG_PRIVATE_KEY` ausente ou chave diferente de `repo/clover-archive-keyring.gpg` | Configure o secret com a chave privada correspondente à pública versionada |
| Workflow `publish` falha em "assinatura inválida" | Chave privada não confere com a pública | Rotacione a chave (veja [ci-cd.md](ci-cd.md)) |
| `apt update` do usuário reclama de assinatura | Chave pública não instalada em `/usr/share/keyrings/` | Baixe `clover-archive-keyring.gpg` ou instale `clover-archive-keyring` |
| `clover-apt-guard` bloqueou uma instalação | Proteção contra systemd/snap ou remoção da base | Leia a mensagem; se for intencional, use `sudo CLOVER_ALLOW_BREAK=1 apt ...` |
| `apt install` puxa versão do repositório Clover em vez da base | Pin de origem 600 (`99-clover-repo`) | Intencional para pacotes do Clover e rebuilds `+cloverN` |
| Rebuild upstream demora/falha em `build-dep` | Dependência grande ou fonte indisponível | Veja `$CLOVER_WORK/upstream/<pkg>/build.log` |
| `make verify` falha em "sem nenhum +cloverN" | Repositório local sem rebuild upstream | Rode `make upstream-rebuild PKG=nano` e use `--pool-extra upstream-pool` |

## Verificações úteis

```bash
make verify
bash scripts/verify-repo.sh --no-iso --repo repo-out
clover-doctor --text
ps -p 1 -o comm=
/etc/init.d/zramswap status
free -h
tail -f /var/log/clover/central-clover.log
```
