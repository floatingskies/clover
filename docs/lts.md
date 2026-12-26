# Clover Summit

O **Clover Summit** é a edição de longo prazo do Clover para máquinas de trabalho, escolas, laboratórios e ambientes corporativos.

ISO: `clover-summit-amd64.iso` (híbrida BIOS + UEFI, live e instalador).

## Diferenças em relação ao Clover GNU/Linux (Desktop)

- **Kernel LTS apenas:** usa o kernel LTS do Devuan estável (6.12 no Excalibur). Não instala o kernel atual dos backports.
- **Atualizações conservadoras:** backports continuam com prioridade 100 (opt-in). Nada dos backports entra sozinho.
- **Mesmo desktop Clover:** KDE Plasma 6 (X11), tema Clover Breath, ícones Breeze coloridos, loja Discover, Central Clover, Yogurt e Clover For Everyone.
- **LibreOffice Fresh pré-instalado:** Writer, Calc, Impress, Draw, GTK 3, idioma pt-BR e fontes compatíveis com Word (Carlito, Caladea e Liberation).
- **Identidade própria:** `os-release`, `lsb-release` e `clover-edition` mostram `Clover Summit 26.12.14`. O arquivo `/etc/clover/edition` contém `summit`; a identidade é reaplicada em cada atualização de pacote.

Tudo o que vale para o Desktop (instalador Calamares que se remove ao final, SysVinit, repositório assinado, sem telemetria) vale para o Summit.

## Build

```bash
make build-summit
bash scripts/verify-repo.sh --iso dist/clover-summit-amd64.iso
```
