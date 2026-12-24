# Recursos

## Base do sistema e escolha do init

- **Devuan Excalibur** (Debian 13 sem systemd), montado do zero com `debootstrap --variant=minbase`, com `apt-listchanges` e microcódigo de CPU (`intel-microcode`, `amd64-microcode`).
- **KDE Plasma 6 sem modificações:** `kde-plasma-desktop` do próprio KDE com os aplicativos do dia a dia (Dolphin, Konsole, Kate, Spectacle, Gwenview, Okular, Ark, KCalc, KFind, KWallet, KDE Connect, configurações do SDDM, miniaturas e impressão). O Breeze original recebe só o logo do Clover nos menus Iniciar (veja abaixo).
- **Módulos do Sistema (KCM) completos:** além dos módulos do `kde-plasma-desktop`, o ISO traz `kscreen` (monitores), `powerdevil` (energia e bateria), `bluedevil` (Bluetooth), `kde-config-updates` (atualizações), `kgamma` (gamma e cor dos monitores) e `kde-config-gtk-style-preview` (prévia dos temas GTK), mais `kde-config-sddm`, `kde-config-screenlocker`, `kde-config-gtk-style`, `plasma-nm`, `plasma-pa`, `print-manager`, `kdeconnect` e `kinfocenter`. O `kde-config-flatpak` e o `plasma-firewall` entram junto com as ações Flatpak + Flathub e Firewall da Central.
- **Tema Breeze para GTK 3:** o pacote `breeze-gtk-theme` traz os temas Breeze e Breeze Dark para GTK 2 e GTK 3. O `clover-base-config` instala `/etc/skel/.config/gtk-3.0/settings.ini` e `/etc/skel/.config/gtk-2.0/gtkrc` com `gtk-theme-name=Breeze`, ícones `breeze` e fonte Noto Sans, então os aplicativos GTK 3 (e as ferramentas do Clover) nascem no visual do KDE. O `clover-look breeze` e `clover-look breeze-dark` aplicam Breeze ou Breeze Dark no KDE e no GTK na hora, sem sair da sessão.
- **Loja de aplicativos: KDE Discover (`plasma-discover`).** Usa o APT (PackageKit) para buscar, instalar, remover e atualizar programas dos repositórios do Clover, Devuan e Debian. Vem com atalho na área de trabalho (Clover Store), ação na Central Clover, entrada nas Boas-vindas e ajuda. Funciona com SysVinit e runit (o `packagekitd` inicia pelo D-Bus). O backend Flatpak (`plasma-discover-backend-flatpak`) entra junto com a ação Flatpak + Flathub, e aí os apps do Flathub aparecem na loja. O Devuan não publica os dados AppStream que o Discover lê, então o Clover baixa os dados do Debian trixie (a base do Excalibur), troca o componente do sistema pelo do Devuan (`org.devuan.devuan`) e atualiza o cache com `clover-store-catalog` (no build da ISO, no `clover-migrate` e na ação "Atualizar catálogo da Loja"). Assim a tela inicial e as categorias mostram os aplicativos.
- **Sessão X11 com kwin-x11, sem Wayland no SDDM.** O `kwin-x11` entra no ISO e o SDDM usa só a sessão `plasmax11.desktop` (X11). O `clover-base-config` tira as sessões Wayland de `/usr/share/wayland-sessions` com `dpkg-divert` (`*.clover-disabled`), então o menu de sessões do SDDM mostra só o Plasma X11.
- **Init padrão: SysVinit** (`sysvinit-core`, `sysv-rc`, `initscripts`, `eudev`, `elogind`, `libpam-elogind`, `polkitd`, `dbus`).
- **ISO única:** `clover-amd64.iso`, híbrida BIOS+UEFI, inicia sempre com SysVinit. Não há ISO OpenRC: o OpenRC saiu do projeto e o runit fica como opção pelo `clover-init`.
- **Init escolhido no boot:** `clover-init status | list | set sysvinit|runit`. A ferramenta instala o `runit-init`, coloca `init=/sbin/runit-init` no GRUB para o próximo boot (`/etc/default/grub.d/99-clover-init.cfg`) e muda `INIT=` no `os-release`. A entrada do GRUB sem essa opção sempre inicia o SysVinit, então dá para voltar a qualquer momento. O `clover-apt-guard` bloqueia o systemd e permite runit.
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
- **Brasil no dia a dia:** o Firefox ESR lê `/usr/lib/firefox-esr/distribution/policies.json` e já traz a pasta de favoritos **Brasil** na barra (gov.br, Meu INSS, Receita Federal, Carteira de Trabalho Digital, Correios, Caixa, Banco do Brasil, Itaú, Bradesco, Santander, Nubank, Mercado Pago e e-Título). O app **Serviços do Brasil** (`clover-brasil`) reúne atalhos para contas, benefícios, documentos, impostos, trabalho, MEI e consumo. O repositório do Clover tem os metapacotes `clover-brasil`, `clover-trabalho`, `clover-financas` e `clover-cidadao` (veja abaixo). O idioma padrão continua neutro (`en_US.UTF-8`, teclado US, UTC); o kit Brasil instala os pacotes de português quando você quiser.

## Desktop e ferramentas (Python + GTK 3, tema nativo)

Todas as ferramentas gráficas do Clover usam Python 3 e GTK 3 (PyGObject) com o tema GTK nativo, sem CSS próprio. Assim elas seguem o tema Raspberry, Clover ou Pop escolhido. Todas também funcionam no terminal (`--text`, `--dry-run`). Todas tratam `SIGTERM`, `SIGINT` e `SIGHUP` para fechar a janela e sair na hora quando você desliga ou reinicia o computador, sem segurar o logout do KDE.

- **Central Clover (`central-clover`):** categorias Início, Hardware, Software, Aparência, Sistema, Rede, Configurações e Ferramentas; busca (`Ctrl+F`, `Esc` limpa); mostra se cada item já está instalado com `dpkg-query`; cada ação mostra o comando exato e pode copiá-lo; ações de administrador rodam em um terminal pelo `clover-magic-cmd` e gravam log em `/var/log/clover/`. As Configurações abrem direto a página certa do desktop.
- **`clover-welcome`:** janela de boas-vindas no primeiro login (só uma vez). O botão "Instalar o Clover" aparece apenas no modo live.
- **`clover-help`:** guia sem internet (primeiros passos, temas, configurações, init, internet, aplicativos, atualizações, drivers, instalação, atalhos).
- **`clover-services`:** lista os scripts executáveis de `/etc/init.d` (SysVinit; o runit também usa `/etc/init.d` no Devuan), mostra se cada serviço está habilitado no boot (`/etc/rc2.d`, `/etc/rc3.d` e `/etc/rc5.d`) e tem busca por nome. Permite ver o status (numa janela), iniciar, parar, reiniciar, habilitar (`update-rc.d <serviço> defaults`) e desabilitar (`update-rc.d <serviço> remove`) no boot. As ações de administrador abrem pelo `clover-magic-cmd`, que mostra o comando exato antes de rodar; o status do serviço é lido direto de `/etc/init.d/<serviço> status`. Funciona em `--text` e `--dry-run`.
- **`clover-rescue`:** GParted, TestDisk, smartctl, instruções de ddrescue e fsarchiver, Timeshift, pacote de diagnóstico (`/tmp/clover-diagnostico-*.tar.gz`) e terminal.
- **`clover-init`:** escolha do init (veja acima).
- **`clover-look`:** aplica o tema GTK 3, os ícones Breeze (com o logo do Clover) e o esquema Breeze ou Breeze Dark na hora, sem configurar o KDE.
- **`clover-doctor`:** verificação de saúde, sem alterar nada (init, ausência de systemd, disco, APT, backports, zram, GPU, snap e telemetria, serviços, tipografia e perfil do Konsole, papel de parede do SDDM, elogind/PipeWire, ferramentas do Clover, app Serviços do Brasil e kernel novo esperando reinício).
- **`clover-install`:** abre o Calamares (ou o modo simples com zenity e rsync). Não roda em um sistema já instalado.
- **`clover-update`:** atualiza pelos repositórios oficiais e conserta o repositório assinado do Clover.
- **`clover-magic-cmd`:** mostra o comando exato e depois o executa em um terminal, ou só mostra o comando (`zenity`, GTK 3).
- **`clover-desktop-sync`:** mantém os ícones da área de trabalho certos no live e no sistema instalado, cria o perfil do Konsole e as pastas XDG e aplica a tipografia nos perfis existentes.
- **`clover-migrate`:** atualiza uma instalação existente sem reinstalar: salva `/etc` em `/var/backups/clover` (últimos 3 backups), garante o repositório assinado, roda `apt full-upgrade`, sincroniza o fundo do SDDM, aplica tipografia/pastas XDG/perfil do Konsole aos usuários existentes (sem sobrescrever preferências) e confere a versão no final e avisa se houver um kernel novo esperando reinício. Modos: `--check`, `--dry-run` e `--rollback [ARQUIVO]` (restaura o `/etc` do último backup ou de um arquivo escolhido).
- **`clover-update-check`:** roda no login (autostart do KDE) no máximo uma vez por dia, conta os pacotes atualizáveis sem pedir senha e mostra uma notificação discreta com o total. Também tem `--text`, `--dry-run` e `--force`.
- **`clover-backup`:** backup simples da pasta pessoal em `~/Clover-Backups` (`tar.gz`, sem caches, lixeira, jogos e backups anteriores), com o comando de restauração na mensagem. Aceita `--dest DIR` e `--dry-run`.
- **`clover-typography-sync`:** adiciona só as chaves de tipografia, hinting e DPI que faltam em `~/.config/kdeglobals` e nos `settings.ini` do GTK 3/4, sem sobrescrever o que o usuário escolheu.
- **`clover-wallpaper-sync`:** copia o papel de parede atual do Plasma para a tela de login do SDDM (tema Breeze), mantendo a logo do Clover. Aceita `--file IMAGEM` e `--dry-run`. Também tem atalho no menu de aplicativos.
- **`clover-store-catalog`:** baixa para `/var/lib/swcatalog` os dados AppStream do Debian trixie (mapeado de `excalibur`, `excalibur-updates` e `excalibur-backports`), troca o componente do sistema operacional por `org.devuan.devuan`, baixa os ícones e roda `appstreamcli refresh-cache --force`. Sem internet, mantém o catálogo atual e avisa. Funciona em `--dry-run` e `--help`.
- **`clover-brasil` (Serviços do Brasil):** janela em Python + GTK 3 com busca e botões para abrir Caixa, Banco do Brasil, Itaú, Bradesco, Santander, Nubank, Meu INSS, FGTS, Bolsa Família, seguro-desemprego, Gov.br, Receita Federal, IRPF, Carteira de Trabalho, CNH, TSE, Correios, MEI, Simples Nacional, eSocial, Consumidor.gov.br, WhatsApp Web, e-mail e reuniões. Funciona em `--text` e `--dry-run` e não guarda senhas nem dados.

## Temas (três famílias, claro e escuro)

| Família | Base | Claro | Escuro | Cor |
|---|---|---|---|---|
| Breeze (padrão) | KDE Breeze | Breeze | Breeze Dark | azul KDE (`breeze-gtk-theme`) |
| Raspberry | Raspberry Pi OS Pixel | Raspberry | Raspberry Dark | vermelho `#c51a4a` / `#e64a6a` |
| Clover | Linux Mint Mint-Y | Clover | Clover Dark | verde `#78c878` / `#8ed48e` |
| Pop | Pop!_OS | Pop | Pop Dark | laranja `#faa41a` |

Cada família tem um tema GTK 3 em `/usr/share/themes`. O tema GTK 3 padrão é o **Breeze** (`breeze-gtk-theme`), com Breeze Dark para o esquema escuro, para os aplicativos GTK 3 seguirem o KDE. O KDE continua do jeito original: o esquema de cores é o Breeze ou Breeze Dark e o estilo do Plasma é o Breeze (`breeze` / `breeze-dark`). O comando `clover-look <nome>` aplica o tema GTK, os ícones Breeze (com o logo do Clover) e o esquema Breeze na hora. Atalhos: `light` = Clover, `dark` = Clover Dark. O `clover-look breeze` e `breeze-dark` usam o Breeze GTK. O projeto não envia esquemas de cor do KDE nem arquivos do KWin ou do layout do Plasma; envia só o perfil Clover do Konsole (contraste baixo) e o contraste discreto do papel de parede nos temas Breeze claro e escuro.

## Tipografia, Konsole e papel de parede no login

- **Tipografia alinhada:** `/etc/fonts/conf.d/99-clover-hinting.conf`, `/etc/gtk-3.0/settings.ini` e `/etc/gtk-4.0/settings.ini` usam Noto Sans 10, 96 DPI, hinting leve (`hintslight`) e RGB subpixel em KDE, GTK 3/4, Konsole e Firefox. O `kdeglobals` do skel aplica as mesmas chaves ao KDE.
- **Perfil do Konsole:** `Clover.profile` (com o esquema de cor `CloverLowContrast`) em `/usr/share/konsole/`; `/etc/skel/.config/konsolerc` usa `DefaultProfile=Clover.profile`. O `clover-desktop-sync` e o `clover-migrate` copiam esse perfil aos usuários existentes que ainda não têm um.
- **Contraste no Breeze:** os temas de desktop `breeze-light` e `breeze-dark` recebem, com `dpkg-divert`, um `plasmarc` com contraste discreto e transparência adaptativa, para as legendas dos ícones continuarem legíveis.
- **SDDM com o papel de parede do Plasma:** `clover-wallpaper-sync` lê o papel de parede atual do Plasma e o copia para o tema Breeze do SDDM (`theme.conf.user`), mantendo a logo do Clover.

## Logo, ícones e papéis de parede

- **Logo:** `clover-logo.png` nos tamanhos de ícone do hicolor e em pixmaps, e no Calamares. No KDE, a página **Sobre este sistema** (Central de Informações / Configurações do Sistema) mostra o `clover-logo.png` por meio de `/etc/xdg/kcm-about-distrorc` (`LogoPath=/usr/share/pixmaps/clover-logo.png`) e de `LOGO=clover-logo` no `os-release`. O SDDM é o Breeze original, sem tema próprio; só o fundo (`theme.conf.user`) é o papel de parede padrão do Clover.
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
- **Software:** loja de aplicativos (KDE Discover), LibreOffice Fresh, codecs de mídia, Flatpak com Flathub e o backend Flatpak do Discover, Steam e Lutris, `clover-gaming`, `clover-extras`, `clover-devel` (compiladores GCC/G++ e Clang/LLD, make, cmake, ninja, GDB, Rust com `rustc`/`cargo`, Python 3 com headers, Node.js/npm), `clover-design`, `clover-multimedia` (VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp, GStreamer), **VS Code** (`clover-vscode` + `code`) e **VSCodium** (`clover-vscodium` + `codium`).
- **Brasil:** `clover-brasil` (kit completo: o app Serviços do Brasil + `clover-trabalho` + `clover-financas` + português pt-BR, corretor, hífen, sinônimos, emojis), `clover-trabalho` (LibreOffice em português e fontes Carlito, Caladea e Liberation), `clover-financas` (HomeBank, KeePassXC, qpdf, PDF Arranger, OCRmyPDF com Tesseract em português, Simple Scan e Poppler), `clover-cidadao` (Serviços do Brasil, Chromium, Java para o IRPF, PDF Arranger e corretor). Apps fora do Debian: ação **OnlyOffice and Zoom (Flatpak)** instala `org.onlyoffice.desktopeditors` e `us.zoom.Zoom` do Flathub, com o backend Flatpak do Discover.
- **Sistema:** atualização, conserto do APT e dpkg, limpeza, regenerar GRUB, Timeshift, **Backup da pasta pessoal** (`clover-backup`), **Kit de segurança e backup** (UFW ativo, Timeshift e rsync), repositório do Clover e **Wallpaper do Plasma no SDDM** (`clover-wallpaper-sync`).
- **Rede:** configurações de rede, Bluetooth (BlueZ e Blueman), impressoras e scanners (CUPS e SANE), firewall simples (UFW), Flatpak.
- **Configurações:** idioma e região, teclado, mouse e touchpad, tela e monitores (`kcm_kscreen`), cor dos monitores (`kcm_kgamma`), som, usuários, data e hora, energia e bateria (`kcm_powerdevilprofilesconfig`), Bluetooth (`kcm_bluetooth`, depois de ativar o Bluetooth), atualizações (`kcm_updates`), Flatpak (`kcm_flatpak`, depois de ativar o Flatpak), firewall (`kcm_firewall`, depois de ativar o UFW), acessibilidade, aplicativos padrão, estilo do desktop, fontes (`kcm_fonts`), aplicar tipografia aos perfis (`clover-typography-sync`) e informações do hardware (KInfoCenter).
- **Loja e diagnóstico:** a ação "Atualizar catálogo da Loja" baixa os dados AppStream e atualiza o cache (`clover-store-catalog`); o `clover-doctor` confere se a loja (Discover) está instalada, se o catálogo AppStream existe, se o `kwin-x11` está instalado e se as sessões Wayland foram removidas do SDDM.
- **Ferramentas:** serviços, init, diagnóstico, recuperação, ajuda, instalador, logs, **migração sem reinstalar** (`clover-migrate`) e sobre.

## Brasil: trabalho, contas e documentos

- **Idioma:** `clover-brasil` traz `firefox-esr-l10n-pt-br`, `hunspell-pt-br`, `hyphen-pt-br`, `mythes-pt-br`, `libreoffice-l10n-pt-br`, `libreoffice-help-pt-br` e `fonts-noto-color-emoji`.
- **Trabalho:** `clover-trabalho` traz LibreOffice (Writer, Calc, Impress, Draw, GTK 3, pt-BR e ajuda em português) e as fontes compatíveis com Word Carlito, Caladea e Liberation.
- **Contas e documentos:** `clover-financas` traz HomeBank (contas e boletos), KeePassXC (senhas dos bancos), qpdf e PDF Arranger (boletos e PDFs), OCRmyPDF com `tesseract-ocr-por`, Simple Scan e Poppler.
- **Firefox:** o `policies.json` do Firefox ESR cria a pasta de favoritos **Brasil** na barra (governo, INSS, Receita Federal, Carteira de Trabalho Digital, Correios e bancos).
- **Aplicativos fora do Debian:** ONLYOFFICE Desktop Editors e Zoom entram por Flatpak/Flathub, pela ação da Central Clover ou pelo KDE Discover (pacote `plasma-discover-backend-flatpak`).
- **Ajuda:** o tópico `brasil` do `clover-help` explica como pagar contas com segurança, guardar senhas, digitar documentos e usar os favoritos do governo e dos bancos.
- **Serviços do Brasil (app):** `clover-brasil` (também na Central Clover, na área de trabalho e no menu de aplicativos) abre os sites oficiais e dos bancos no navegador padrão, com busca. O metapacote `clover-cidadao` junta o app, Chromium, Java (IRPF), PDF Arranger e corretor ortográfico.

## Metapacotes e repositório

- `clover-desktop`, `clover-extras`, `clover-gaming`, `clover-devel`, `clover-design`, `clover-multimedia`, `clover-vscode`, `clover-vscodium`, `clover-rescue`, `clover-brasil`, `clover-trabalho`, `clover-financas`, `clover-cidadao` (o `clover-extras` também depende do `clover-brasil`).
- `clover-vscode` e `clover-vscodium` trazem a chave e a fonte APT assinada (deb822, `Signed-By`) do repositório oficial da Microsoft e do VSCodium; o `postinst` roda `apt-get update` e depois `apt install code` ou `apt install codium` instala o editor, sem snap e sem baixar instaladores soltos.
- Repositório APT assinado em `https://floatingskies.github.io/clover/debian` (já configurado na ISO e no sistema instalado, com chave, pin 600 e `Acquire-By-Hash`).
- Rebuilds de pacotes do upstream com patches (`+cloverN`), como `nano` e `fastfetch`.
- `clover-apt-guard` bloqueia `systemd`, `systemd-sysv`, `systemd-resolved`, `libpam-systemd`, `snapd` e `kde-full`, e protege os pacotes da base (para permitir, use `CLOVER_ALLOW_BREAK=1`).

## Simples e universal

- Padrões neutros: `en_US.UTF-8`, teclado US e UTC. Idioma, teclado e fuso horário você escolhe no Calamares ou nas Configurações.
- As ferramentas falam em linguagem simples, têm botões grandes, busca por teclado e nunca travam o seu trabalho: toda janela fecha, toda ação pode ser repetida sem problema e mostra antes o comando.
- Usuário live `clover` (com senha de administrador liberada, removido na instalação); as pastas XDG são criadas com o seu usuário no login e depois da instalação.
- Instalador: Calamares aceita **qualquer senha** (sem tamanho mínimo ou máximo, pode ser vazia, sem teste de força ou dicionário), GRUB para BIOS e UEFI, e o modo simples com zenity e rsync como alternativa.
