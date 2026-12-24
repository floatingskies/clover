# Recursos

## Base do sistema e escolha do init

- **Devuan Excalibur** (Debian 13 sem systemd), montado do zero com `debootstrap --variant=minbase`, com `apt-listchanges` e microcódigo de CPU (`intel-microcode`, `amd64-microcode`).
- **KDE Plasma 6 sem modificações:** `kde-plasma-desktop` do próprio KDE com os aplicativos do dia a dia (Dolphin, Konsole, Kate, Spectacle, Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, configurações do SDDM, miniaturas e impressão). O Breeze original recebe só o logo do Clover nos menus Iniciar (veja abaixo).
- **Módulos do Sistema (KCM) completos:** além dos módulos do `kde-plasma-desktop`, o ISO traz `kscreen` (monitores), `powerdevil` (energia e bateria), `bluedevil` (Bluetooth), `kde-config-updates` (atualizações), `kgamma` (gamma e cor dos monitores) e `kde-config-gtk-style-preview` (prévia dos temas GTK), mais `kde-config-sddm`, `kde-config-screenlocker`, `kde-config-gtk-style`, `plasma-nm`, `plasma-pa`, `print-manager`, `kdeconnect` e `kinfocenter`. O `kde-config-flatpak` e o `plasma-firewall` entram junto com as ações Flatpak + Flathub e Firewall da Central.
- **Tema Breeze para GTK 3:** o pacote `breeze-gtk-theme` traz os temas Breeze e Breeze Dark para GTK 2 e GTK 3. O `clover-base-config` instala `/etc/skel/.config/gtk-3.0/settings.ini` e `/etc/skel/.config/gtk-2.0/gtkrc` com `gtk-theme-name=Breeze`, ícones `breeze` e fonte Noto Sans, então os aplicativos GTK 3 (e as ferramentas do Clover) nascem no visual do KDE. O `clover-look breeze` e `clover-look breeze-dark` aplicam Breeze ou Breeze Dark no KDE e no GTK na hora, sem sair da sessão.
- **Loja de aplicativos: KDE Discover (`plasma-discover`).** Usa o APT (PackageKit) para buscar, instalar, remover e atualizar programas dos repositórios do Clover, Devuan e Debian. Vem com atalho na área de trabalho (Clover Store), ação na Central Clover, entrada nas Boas-vindas e ajuda. Funciona com SysVinit, OpenRC e runit (o `packagekitd` inicia pelo D-Bus). O backend Flatpak (`plasma-discover-backend-flatpak`) entra junto com a ação Flatpak + Flathub, e aí os apps do Flathub aparecem na loja.
- **Init padrão: SysVinit** (`sysvinit-core`, `sysv-rc`, `initscripts`, `eudev`, `elogind`, `libpam-elogind`, `polkitd`, `dbus`).
- **Duas ISOs separadas:** `clover-sysvinit-amd64.iso` (padrão) e `clover-openrc-amd64.iso`. A ISO OpenRC instala o `openrc`, inicia com `init=/sbin/openrc-init rw`, cria os gettys e coloca os serviços nos runlevels do OpenRC, e ainda deixa uma entrada de fallback para SysVinit no menu do GRUB. O sistema instalado segue o init da ISO de onde veio.
- **Troca de init:** `clover-init status | list | set sysvinit|openrc|runit`. A ferramenta instala o pacote escolhido, coloca a opção no GRUB para o próximo boot (`/etc/default/grub.d/99-clover-init.cfg`) e, no OpenRC, também cria gettys e serviços com `rc-update` e muda `INIT=` no `os-release`. A entrada do GRUB sem essa opção sempre inicia o SysVinit, então dá para voltar a qualquer momento. O `clover-apt-guard` bloqueia o systemd e permite OpenRC e runit.
- **Sem systemd:** a etapa 02 do build para se o `systemd` for instalado. O `verify-repo.sh` também barra `systemd*`, `snapd`, `flatpak` pré-instalado e suítes PIM na lista de pacotes.
- **PCs de 10 a 15 anos, notebooks modestos e máquinas atuais:**
  - zram com **lz4, 75% da RAM**, prioridade 100 e fallback de algoritmo (`lz4` ou `zstd`); Baloo desligado.
  - ajustes de memória: `vm.swappiness=180`, `vm.vfs_cache_pressure=50`, `vm.page-cluster=0`, taxas de escrita menores, autogroup do escalonador e fila de rede maior.
  - parâmetros `zswap.enabled=0 nowatchdog` no sistema instalado e na ISO live (evita compressão dupla e reduz despertadores); o GRUB mantém o kernel LTS e a ISO live tem uma entrada de compatibilidade com `nomodeset`.
  - drivers Xorg para placas antigas e novas: Intel, `amdgpu`, `nouveau`, `radeon` (AMD antiga), `vesa`, `fbdev`, e `libinput` para touchpads.
  - firmware para Wi-Fi Intel, Realtek, Atheros, MediaTek e Broadcom (`firmware-mediatek` incluído); `lm-sensors` para temperaturas e ventoinhas.
- **MacBooks:** o hook `/etc/initramfs-tools/hooks/clover-hardware` coloca `applespi`, `spi-pxa2xx-platform`, `spi-pxa2xx-pci`, `applesmc`, `hid-apple`, `bcm5974` e `apple-gmux` no initramfs (só quando existem no kernel), além dos módulos KMS de Intel, AMD e NVIDIA. O arquivo `/etc/modprobe.d/clover-macbook.conf` define `hid_apple fnmode=2` para as teclas de mídia. Wi-Fi Broadcom usa `firmware-brcm80211` e, nos modelos que precisam do `wl`, a ação Broadcom da Central Clover (`broadcom-sta-dkms`).
- **Backports:** `excalibur-backports` com `/etc/apt/preferences.d/99-backports` (`Pin-Priority: 100`, só se você pedir).
- **Sem telemetria, sem snap e sem Flatpak pré-instalado** (o remoto Flathub fica disponível quando você quiser; a loja usa o APT por padrão).
- **Brasil no dia a dia:** o Firefox ESR lê `/usr/lib/firefox-esr/distribution/policies.json` e já traz a pasta de favoritos **Brasil** na barra (gov.br, Meu INSS, Receita Federal, Carteira de Trabalho Digital, Correios, Caixa, Banco do Brasil, Itaú, Bradesco, Santander, Nubank, Mercado Pago e e-Título). O repositório do Clover ganhou os metapacotes `clover-brasil`, `clover-trabalho` e `clover-financas` (veja abaixo). O idioma padrão continua neutro (`en_US.UTF-8`, teclado US, UTC); o kit Brasil instala os pacotes de português quando você quiser.

## Desktop e ferramentas (Python + GTK 3, tema nativo)

Todas as ferramentas gráficas do Clover usam Python 3 e GTK 3 (PyGObject) com o tema GTK nativo, sem CSS próprio. Assim elas seguem o tema Raspberry, Clover ou Pop escolhido. Todas também funcionam no terminal (`--text`, `--dry-run`).

- **Central Clover (`central-clover`):** categorias Início, Hardware, Software, Aparência, Sistema, Rede, Configurações e Ferramentas; busca (`Ctrl+F`, `Esc` limpa); mostra se cada item já está instalado com `dpkg-query`; cada ação mostra o comando exato e pode copiá-lo; ações de administrador rodam em um terminal pelo `clover-magic-cmd` e gravam log em `/var/log/clover/`. As Configurações abrem direto a página certa do desktop.
- **`clover-welcome`:** janela de boas-vindas no primeiro login (só uma vez). O botão "Instalar o Clover" aparece apenas no modo live.
- **`clover-help`:** guia sem internet (primeiros passos, temas, configurações, init, internet, aplicativos, atualizações, drivers, instalação, atalhos).
- **`clover-services`:** gerenciador de serviços de `/etc/init.d` (funciona com SysVinit, OpenRC e runit): status, iniciar, parar, reiniciar, habilitar e desabilitar no boot.
- **`clover-rescue`:** GParted, TestDisk, smartctl, instruções de ddrescue e fsarchiver, Timeshift, pacote de diagnóstico (`/tmp/clover-diagnostico-*.tar.gz`) e terminal.
- **`clover-init`:** escolha do init (veja acima).
- **`clover-look`:** aplica o tema GTK 3, os ícones Breeze (com o logo do Clover) e o esquema Breeze ou Breeze Dark na hora, sem configurar o KDE.
- **`clover-doctor`:** verificação de saúde, sem alterar nada (init, ausência de systemd, disco, APT, backports, zram, GPU, snap e telemetria, serviços).
- **`clover-install`:** abre o Calamares (ou o modo simples com zenity e rsync). Não roda em um sistema já instalado.
- **`clover-update`:** atualiza pelos repositórios oficiais e conserta o repositório assinado do Clover.
- **`clover-magic-cmd`:** mostra o comando exato e depois o executa em um terminal, ou só mostra o comando (`zenity`, GTK 3).
- **`clover-desktop-sync`:** mantém os ícones da área de trabalho certos no live e no sistema instalado.

## Temas (três famílias, claro e escuro)

| Família | Base | Claro | Escuro | Cor |
|---|---|---|---|---|
| Breeze (padrão) | KDE Breeze | Breeze | Breeze Dark | azul KDE (`breeze-gtk-theme`) |
| Raspberry | Raspberry Pi OS Pixel | Raspberry | Raspberry Dark | vermelho `#c51a4a` / `#e64a6a` |
| Clover | Linux Mint Mint-Y | Clover | Clover Dark | verde `#78c878` / `#8ed48e` |
| Pop | Pop!_OS | Pop | Pop Dark | laranja `#faa41a` |

Cada família tem um tema GTK 3 em `/usr/share/themes`. O tema GTK 3 padrão é o **Breeze** (`breeze-gtk-theme`), com Breeze Dark para o esquema escuro, para os aplicativos GTK 3 seguirem o KDE. O KDE continua do jeito original: o esquema de cores é o Breeze ou Breeze Dark e o estilo do Plasma é o Breeze (`breeze` / `breeze-dark`). O comando `clover-look <nome>` aplica o tema GTK, os ícones Breeze (com o logo do Clover) e o esquema Breeze na hora. Atalhos: `light` = Clover, `dark` = Clover Dark. O `clover-look breeze` e `breeze-dark` usam o Breeze GTK. O projeto não envia esquemas de cor do KDE, esquemas do Konsole, nem arquivos do KWin ou do Plasma.

## Logo, ícones e papéis de parede

- **Logo:** `clover-logo.png` nos tamanhos de ícone do hicolor e em pixmaps, e no Calamares. O SDDM é o Breeze original, sem tema próprio; só o fundo (`theme.conf.user`) é o papel de parede padrão do Clover.
- **Menu iniciar (Kickoff, Kicker e Dashboard):** o pacote patcheia o Breeze e o Breeze Dark originais com `dpkg-divert`. Os SVGs `start-here-kde`, `start-here-kde-plasma`, `start-here-kde-symbolic`, `start-here-kde-plasma-symbolic` e `start-here-symbolic` são retirados do caminho, e os mesmos nomes viram PNG apontando para `clover-logo.png`. Os ícones dos applets em `applets/256` (`org.kde.plasma.kickoff`, `kicker`, `kickofflegacy` e `kickerdash`) também viram PNG do `clover-logo.png`. Assim os três menus usam sempre o PNG, nunca o SVG nem o ícone simbólico do KDE. O `clover-logo`, o `clover-logo-symbolic`, o `clover-tux` e os `distributor-logo` também entram em `breeze/apps/48` e `breeze-dark/apps/48`. Não existe mais tema de ícones Clover/CloverDark: o Breeze é o tema padrão.
- **Ícones de ferramentas e logos:** `clover-logo`, `clover-tux`, `distributor-logo` e os seis ícones das ferramentas ficam no `hicolor` (tamanhos de 22 a 512) e em pixmaps.
- **Ícones das ferramentas:** cada ferramenta tem o seu (`clover-center`, `clover-help`, `clover-rescue`, `clover-install`, `clover-doctor`, `clover-services`) na área de trabalho, no menu de aplicativos e na janela. A loja KDE Discover tem o atalho `clover-store.desktop` (Clover Store) na área de trabalho, criado pelo `clover-desktop-sync`.
- **SVGs do logo:** `clover-logo.svg` e `distributor-logo.svg` contêm o `clover-logo.png`; `clover-tux.svg` contém o `clover-tux.png`. O PNG entra em base64 dentro de um `<image>`, então o SVG sempre mostra a arte certa.
- **SVGs simbólicos:** `clover-logo-symbolic.svg` e `distributor-logo-symbolic.svg` usam `currentColor` e `ColorScheme-Text` (padrão do Breeze), para a cor mudar sozinha no tema claro e no escuro.
- **Papel de parede padrão:** a foto da comunidade `clover-eduardo-bresciani-N-S75zDzW2c.jpg` (Eduardo Bresciani, 1920x1080) no desktop do Plasma (tema global Breeze, `Image=Clover`) e na tela de login do SDDM com o tema Breeze (`theme.conf.user`).
- **Papéis de parede da comunidade (extra):** pacote `clover-wallpapers` com `clover-main.jpg` e 20 fotos do Unsplash, no tamanho 1920x1080, em `/usr/share/backgrounds/clover/` e também em `/usr/share/wallpapers/Clover-*` para o seletor do KDE. Não vem instalado por padrão (o `clover-extras` também puxa esse pacote).
- **fastfetch:** `/etc/xdg/fastfetch/config.jsonc` usa `/usr/share/clover/clover-logo.txt` (a arte ASCII do `clover-logo.txt` da raiz) em verde Clover e mostra as informações do sistema ao lado do logo (sistema, kernel, uptime, pacotes, shell, desktop, CPU, GPU, memória, disco, rede, bateria e cores). O patch `+clover1` inclui a mesma arte e reconhece `ID=clover`.

## Ações de hardware, software e configurações

- **Hardware:** drivers NVIDIA (backports), pilha gráfica (Mesa, Vulkan, VA-API), firmware extra (Intel, Realtek, Atheros, MediaTek, Broadcom), Wi-Fi Broadcom, kernel atual (backports), kernel LTS (6.12), zram (lz4, 75%), TRIM, bateria com TLP, teste de webcam e microfone.
- **Software:** loja de aplicativos (KDE Discover), LibreOffice Fresh, codecs de mídia, Flatpak com Flathub e o backend Flatpak do Discover, Steam e Lutris, `clover-gaming`, `clover-extras`, `clover-devel`, `clover-design`.
- **Brasil:** `clover-brasil` (kit completo: `clover-trabalho` + `clover-financas` + português pt-BR, corretor, hífen, sinônimos, emojis), `clover-trabalho` (LibreOffice em português e fontes Carlito, Caladea e Liberation), `clover-financas` (HomeBank, KeePassXC, qpdf, PDF Arranger, OCRmyPDF com Tesseract em português, Simple Scan e Poppler). Apps fora do Debian: ação **OnlyOffice and Zoom (Flatpak)** instala `org.onlyoffice.desktopeditors` e `us.zoom.Zoom` do Flathub, com o backend Flatpak do Discover.
- **Sistema:** atualização, conserto do APT e dpkg, limpeza, regenerar GRUB, Timeshift e repositório do Clover.
- **Rede:** configurações de rede, Bluetooth (BlueZ e Blueman), impressoras e scanners (CUPS e SANE), firewall simples (UFW), Flatpak.
- **Configurações:** idioma e região, teclado, mouse e touchpad, tela e monitores (`kcm_kscreen`), cor dos monitores (`kcm_kgamma`), som, usuários, data e hora, energia e bateria (`kcm_powerdevilprofilesconfig`), Bluetooth (`kcm_bluetooth`, depois de ativar o Bluetooth), atualizações (`kcm_updates`), Flatpak (`kcm_flatpak`, depois de ativar o Flatpak), firewall (`kcm_firewall`, depois de ativar o UFW), acessibilidade, aplicativos padrão, estilo do desktop e informações do hardware (KInfoCenter).
- **Loja e diagnóstico:** o `clover-doctor` também confere se a loja (Discover) está instalada.
- **Ferramentas:** serviços, init, diagnóstico, recuperação, ajuda, instalador, logs e sobre.

## Brasil: trabalho, contas e documentos

- **Idioma:** `clover-brasil` traz `firefox-esr-l10n-pt-br`, `hunspell-pt-br`, `hyphen-pt-br`, `mythes-pt-br`, `libreoffice-l10n-pt-br`, `libreoffice-help-pt-br` e `fonts-noto-color-emoji`.
- **Trabalho:** `clover-trabalho` traz LibreOffice (Writer, Calc, Impress, Draw, GTK 3, pt-BR e ajuda em português) e as fontes compatíveis com Word Carlito, Caladea e Liberation.
- **Contas e documentos:** `clover-financas` traz HomeBank (contas e boletos), KeePassXC (senhas dos bancos), qpdf e PDF Arranger (boletos e PDFs), OCRmyPDF com `tesseract-ocr-por`, Simple Scan e Poppler.
- **Firefox:** o `policies.json` do Firefox ESR cria a pasta de favoritos **Brasil** na barra (governo, INSS, Receita Federal, Carteira de Trabalho Digital, Correios e bancos).
- **Aplicativos fora do Debian:** ONLYOFFICE Desktop Editors e Zoom entram por Flatpak/Flathub, pela ação da Central Clover ou pelo KDE Discover (pacote `plasma-discover-backend-flatpak`).
- **Ajuda:** o tópico `brasil` do `clover-help` explica como pagar contas com segurança, guardar senhas, digitar documentos e usar os favoritos do governo e dos bancos.

## Metapacotes e repositório

- `clover-desktop`, `clover-extras`, `clover-gaming`, `clover-devel`, `clover-design`, `clover-rescue`, `clover-brasil`, `clover-trabalho`, `clover-financas` (o `clover-extras` também depende do `clover-brasil`).
- Repositório APT assinado em `https://floatingskies.github.io/clover/debian` (já configurado na ISO e no sistema instalado, com chave, pin 600 e `Acquire-By-Hash`).
- Rebuilds de pacotes do upstream com patches (`+cloverN`), como `nano` e `fastfetch`.
- `clover-apt-guard` bloqueia `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd` e `kde-full`, e protege os pacotes da base (para permitir, use `CLOVER_ALLOW_BREAK=1`).

## Simples e universal

- Padrões neutros: `en_US.UTF-8`, teclado US e UTC. Idioma, teclado e fuso horário você escolhe no Calamares ou nas Configurações.
- As ferramentas falam em linguagem simples, têm botões grandes, busca por teclado e nunca travam o seu trabalho: toda janela fecha, toda ação pode ser repetida sem problema e mostra antes o comando.
- Usuário live `clover` (com senha de administrador liberada, removido na instalação); as pastas XDG são criadas com o seu usuário no login e depois da instalação.
- Instalador: Calamares aceita **qualquer senha** (sem tamanho mínimo ou máximo, pode ser vazia, sem teste de força ou dicionário), GRUB para BIOS e UEFI, e o modo simples com zenity e rsync como alternativa.
