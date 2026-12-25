# Solução de problemas

## Build da ISO

| Sintoma | Causa provável | Solução |
|---|---|---|
| Falha ao baixar debootstrap ou keyring | Espelho Devuan fora do ar ou bloqueado | Tente de novo com `DEVUAN_MIRROR=http://deb.devuan.org/merged` |
| O `debootstrap` reclama da chave | Falta `gpgv` no host | Instale `gpgv` |
| `dpkg -i` dos pacotes locais falha | Conflito de arquivo com um pacote da lista | Veja o log da etapa 02. O arquivo deve passar a usar `dpkg-divert` ou sair da lista |
| Aborta com "systemd foi instalado" | Algum pacote puxou o systemd | Tire esse pacote de `config/packages.list` |
| `grub-mkrescue: unknown mode '-rock'` | A opção `-rock` foi passada ao xorriso | Já corrigido no `03-build-iso.sh` (o `grub-mkrescue` já usa Rock Ridge) |
| A ISO não dá boot em UEFI | Falta `grub-efi-amd64-bin` ou `mtools` no host | Instale os pacotes e rode de novo |
| ISO maior que 2050 MB | Docs ou locales que não foram limpos, ou pacote grande novo | Veja o log da etapa 03 e rode `make clean` |
| Erro "target is busy" no umount | Algum processo está usando um arquivo do chroot | O trap usa `umount -l`. Rode `make clean` e tente de novo |
| Build travado com um mount preso | Uma execução foi interrompida | `make clean` desmonta `/proc`, `/sys`, `/dev`, `/dev/pts` e `/run`, e limpa `/tmp/clover-build` |

## Sistema live

| Sintoma | Causa provável | Solução |
|---|---|---|
| Sem rede no live | `network-manager` parado | `sudo /etc/init.d/network-manager start` |
| A tela de login não aparece | Serviço `sddm` parado | `sudo /etc/init.d/sddm start` e veja `tail -f /var/log/syslog` |
| O autologin não entra no Plasma | Sessão Wayland em vez de X11 | Ajuste `Session=` em `/etc/sddm.conf.d/10-clover.conf` |
| O desktop não abre a Central Clover | `.desktop` sem permissão de execução | `chmod +x ~/Desktop/central-clover.desktop` |
| O zram não está ativo | Serviço parado ou kernel sem zram | `sudo /etc/init.d/zramswap start` e `clover-doctor --text` |
| A loja (KDE Discover) não mostra pacotes ou falha ao instalar | Cache do PackageKit ou listas do APT desatualizadas | `sudo pkill packagekitd` e abra a loja de novo; rode `sudo apt update` |
| A Loja mostra "Não foi possível carregar os aplicativos" na tela inicial | O Devuan não publica os dados AppStream (DEP-11) que o Discover lê | `sudo clover-store-catalog` (ou Central Clover > Software > Atualizar catálogo da Loja); depois abra a Loja de novo |
| O SDDM mostra sessões Wayland | Sessões de `/usr/share/wayland-sessions` presentes | O `clover-base-config` desvia esses arquivos para `*.clover-disabled`; reinicie o SDDM ou o sistema e use a sessão Plasma X11 (`kwin-x11`) |
| Dúvida sobre comandos ou serviços | Não se aplica | Abra o `clover-help` ou o `clover-doctor` |
| Atualizar o sistema sem reinstalar | Instalação antiga do Clover | `sudo clover-migrate` (veja `--check` e `--dry-run`); ele atualiza os pacotes e sincroniza tipografia, pastas XDG, perfil do Konsole e SDDM sem sobrescrever preferências |
| O fundo da tela de login (SDDM) não é o do Plasma | `theme.conf.user` desatualizado | `sudo clover-wallpaper-sync` (ou a ação "Wallpaper do Plasma no SDDM" na Central) |
| A fonte parece diferente entre KDE, GTK e Konsole | Perfil do usuário sem as chaves de tipografia | `clover-typography-sync` (como o próprio usuário) adiciona só as chaves que faltam; o `clover-migrate` já faz isso para todos os usuários |
| O LibreOffice ou as ferramentas de trabalho não abriram | Pacote não instalado | `sudo apt install libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-draw libreoffice-gtk3` ou Central Clover > Software > Work and documents. Os favoritos do Firefox não abrem sem navegador padrão: rode `xdg-settings set default-web-browser firefox-esr.desktop` |

## Instalação no disco

| Sintoma | Causa provável | Solução |
|---|---|---|
| O instalador para em "disco em uso" | Você tentou instalar no próprio pendrive live | Escolha outro disco (`lsblk`) |
| O GRUB UEFI não foi instalado | Sem partição EFI ou firmware legado | O instalador tenta UEFI e depois BIOS. Veja `/sys/firmware/efi` |
| O sistema instalado pede a senha do usuário `clover` | Normal | A senha foi definida na instalação |

## Repositório APT e CI

| Sintoma | Causa provável | Solução |
|---|---|---|
| `The following signatures couldn't be verified ... NO_PUBKEY` no rebuild upstream | A chave do Devuan não foi aplicada à lista `deb-src` | Já corrigido: o `rebuild-upstream.sh` usa `[signed-by=config/devuan-archive-keyring.gpg]` |
| `is not signed` no `apt update` do CI | `deb-src` sem `signed-by`, ou keyring ausente | Confira `config/devuan-archive-keyring.gpg` e o `SRC_LIST` gerado |
| `GPG error` ao assinar ou publicar | Secret `CLOVER_GPG_PRIVATE_KEY` ausente, ou chave diferente de `repo/clover-archive-keyring.gpg` | Configure o secret com a chave privada que corresponde à pública do git |
| O workflow `publish` falha em "assinatura inválida" | A chave privada não é a mesma da pública | Troque a chave (veja [ci-cd.md](ci-cd.md)) |
| O `apt update` do usuário reclama de assinatura | Chave pública não instalada em `/usr/share/keyrings/` | Baixe `clover-archive-keyring.gpg` ou instale `clover-archive-keyring` |
| `clover-apt-guard` bloqueou uma instalação | Proteção contra systemd, snap ou remoção da base | Leia a mensagem. Se for de propósito, use `sudo CLOVER_ALLOW_BREAK=1 apt ...` |
| O `apt install` pega a versão do repositório Clover em vez da base | Pin de origem 600 (`99-clover-repo`) | É o esperado para pacotes do Clover e rebuilds `+cloverN` |
| O rebuild upstream demora ou falha no `build-dep` | Dependência grande ou fonte indisponível | Veja `$CLOVER_WORK/upstream/<pkg>/build.log` |
| O `make verify` falha em "sem nenhum +cloverN" | Repositório local sem rebuild upstream | Rode `make upstream-rebuild PKG=nano` e use `--pool-extra upstream-pool` |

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
