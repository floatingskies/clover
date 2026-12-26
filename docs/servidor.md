# Clover Server

O **Clover Server** é a edição para servidores, homelabs e ambientes corporativos. A base é o **Devuan Excalibur estável** (Debian 13 sem `systemd`), com SysVinit, kernel LTS e **sem ambiente gráfico**.

ISO: `clover-server-amd64.iso` (híbrida BIOS + UEFI, live e instalador).

## O que vem pronto

- SSH (`openssh-server`), `ufw`, `fail2ban`, `cron`, `rsyslog`, `unattended-upgrades`, `borgbackup`.
- Rede por `network-manager` em modo texto (`nmcli`/`nmtui`), com `nftables`/`ufw`.
- Ferramentas: `tmux`, `screen`, `htop`, `ncdu`, `sysstat`, `lm-sensors`, `smartmontools`, `rsync`, `jq`, `git`, `gnupg`, `nfs-common`, `cifs-utils`, `sshfs`, `testdisk`, `gddrescue`.
- Firmware e microcódigo de CPU, kernel LTS, `zram` e `clover-bootcheck` (SysVinit).
- Repositório APT do Clover assinado, com chave e pin 600.

## Instalação

No live, o login é `clover` e a senha é `clover` (aparece também no `/etc/issue` do console). Rode:

```bash
sudo clover-server-install     # abre o Calamares num X11 mínimo (openbox), sem DE
```

O Calamares cria partições (BIOS/UEFI), instala o sistema, configura usuário, teclado, rede e GRUB. Ao final, o instalador e o X11 mínimo usado por ele são removidos do sistema instalado. O sistema inicia em console de texto com SSH ativo.

## COMANDOS (`clover-server`)

Todo comando mostra o comando exato antes de rodar. Use `--dry-run` para só ver os comandos.

```text
clover-server status                        visão geral (host, kernel, init, memória, SSH, firewall)
clover-server doctor                        checagem de saúde somente leitura
clover-server service list                  serviços /etc/init.d e estado no boot
clover-server service start|stop|restart|enable|disable NOME
clover-server ssh status|enable|disable     SSH no boot
clover-server ssh port 2222                 muda a porta (drop-in em /etc/ssh/sshd_config.d)
clover-server ssh root-login off            bloqueia login direto como root
clover-server firewall status|enable|disable
clover-server firewall allow|deny|delete SPEC
clover-server user list|add NOME [--sudo]|del NOME|passwd NOME
clover-server share list|add CAMINHO NOME|remove NOME   (Samba)
clover-server homelab list|install APP|remove APP
clover-server enterprise check|harden
clover-server install                       abre o instalador (modo live)
```

### Homelab

`clover-server homelab list` mostra os apps prontos: `files` (Samba), `web` (nginx), `dns` (BIND), `dhcp` (ISC DHCP), `vpn` (WireGuard), `backup` (Borg), `media` (Transmission), `monitor` (Glances) e `print` (CUPS). O `install` instala pelo APT, habilita com `update-rc.d` e mostra o próximo passo.

### Enterprise

- `clover-server enterprise check` lista o que falta para um servidor mais seguro.
- `clover-server enterprise harden` aplica:
  - SSH sem login de root, `MaxAuthTries 4`, sem X11 forwarding;
  - `sysctl` de rede e kernel (rp_filter, syncookies, redirects, dmesg_restrict);
  - `unattended-upgrades` ligado (via cron, sem systemd);
  - `ufw` com entrada negada por padrão e SSH liberado.

Teste um login SSH novo antes de fechar a sessão atual.

## Por que não é só um Debian Server

- Sem `systemd`: SysVinit, `update-rc.d` e `/etc/init.d` em todo lugar.
- Tema, GRUB, MOTD, repositório e identidade Clover prontos.
- Helpers de sysadmin, homelab e enterprise em um comando só, todos com `--dry-run`.
- Kernel LTS e atualizações conservadoras (sem backports por padrão).
- Um `clover-doctor` e um instalador com a marca Clover.

## Build

```bash
make build-server
bash scripts/verify-repo.sh --iso dist/clover-server-amd64.iso
```
