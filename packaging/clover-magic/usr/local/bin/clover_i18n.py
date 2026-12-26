#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Clover GNU/Linux - traducao das ferramentas (en neutro padrao, pt-BR opcional)."""
import os
import sys
from pathlib import Path

SUPPORTED = ("en", "pt-BR")

# ANSI colours for the CLI tools (only when the output is a terminal).
RESET = "\033[0m"
BOLD = "\033[1m"
DIM = "\033[2m"
RED = "\033[1;31m"
GREEN = "\033[1;32m"
YELLOW = "\033[1;33m"
BLUE = "\033[1;34m"
MAGENTA = "\033[1;35m"
CYAN = "\033[1;36m"


def color_enabled(stream=None):
    stream = stream or sys.stdout
    if os.environ.get("NO_COLOR") is not None or os.environ.get("CLOVER_NO_COLOR"):
        return False
    if os.environ.get("CLOVER_COLOR"):
        return True
    try:
        return stream.isatty()
    except Exception:
        return False


def paint(text, *codes, stream=None):
    if not codes or not color_enabled(stream):
        return str(text)
    return "".join(codes) + str(text) + RESET


def _config_file():
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")
    return Path(base) / "clover" / "language"


def normalize(lang):
    lang = (lang or "").strip().lower()
    if lang in ("pt-br", "pt_br", "pt", "ptbr", "portugues", "português"):
        return "pt-BR"
    return "en"


def get_language():
    env = os.environ.get("CLOVER_LANG")
    if env:
        return normalize(env)
    try:
        return normalize(_config_file().read_text(encoding="utf-8"))
    except OSError:
        return "en"


def set_language(lang):
    lang = normalize(lang)
    path = _config_file()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(lang + "\n", encoding="utf-8")
    return lang


def has_language_choice():
    return bool(os.environ.get("CLOVER_LANG")) or _config_file().exists()


def tr(text):
    if get_language() == "pt-BR":
        return UI_PT.get(text, text)
    return text


def tr_action(action):
    lang = get_language()
    if lang != "pt-BR":
        return action
    data = ACTION_PT.get(action.get("id"))
    if data:
        action.setdefault("title", data[0])
        action["title"] = data[0]
        action["desc"] = data[1]
        if len(data) > 2 and data[2]:
            action["badge"] = data[2]
    return action


def tr_help(tid, title, body):
    if get_language() == "pt-BR" and tid in HELP_PT:
        return HELP_PT[tid]
    return title, body


CAT_PT = {
    "home": "Início",
    "hardware": "Hardware",
    "software": "Software",
    "appearance": "Aparência",
    "system": "Sistema",
    "network": "Rede",
    "security": "Segurança e hardening",
    "settings": "Configurações",
    "tools": "Ferramentas",
    "everyone": "Clover For Everyone",
    "enterprise": "Empresas e servidores",
}

UI_PT = {
    "Clover Control Center": "Central Clover",
    "Search actions...": "Buscar ações...",
    "Search": "Buscar",
    "Run": "Executar",
    "Copy command": "Copiar comando",
    "Copy": "Copiar",
    "Close": "Fechar",
    "Cancel": "Cancelar",
    "Install": "Instalar",
    "Refresh": "Atualizar",
    "Back": "Voltar",
    "Command": "Comando",
    "Commands": "Comandos",
    "Actions": "Ações",
    "Welcome to Clover": "Bem-vindo ao Clover",
    "Close": "Fechar",
    "Copy topic": "Copiar tópico",
    "Refresh": "Atualizar",
    "Refreshed.": "Atualizado.",
    "Refresh installed state (F5)": "Atualizar estado instalado (F5)",
    "Search results": "Resultados da busca",
    "GTK 3 native theme": "Tema nativo GTK 3",
    "Press Enter to open the first result": "Pressione Enter para abrir o primeiro resultado",
    "Press Enter to show the status of the first service": "Pressione Enter para ver o status do primeiro serviço",
    "Press Enter to show the first topic": "Pressione Enter para mostrar o primeiro tópico",
    "Filter services...": "Filtrar serviços...",
    "File:": "Arquivo:",
    "Attach this file to a bug report or support request.": "Anexe este arquivo a um relato de erro ou pedido de suporte.",
    "Clover Help": "Ajuda do Clover",
    "Search topics...": "Buscar tópicos...",
    "No topic found": "Nenhum tópico encontrado",
    "Try another word.": "Tente outra palavra.",
    "Unknown topic": "Tópico desconhecido",
    "Start, stop and enable services - works with SysVinit (runit optional)": "Iniciar, parar e habilitar serviços - funciona no SysVinit (runit opcional)",
    "Status": "Status",
    "Start": "Iniciar",
    "Stop": "Parar",
    "Restart": "Reiniciar",
    "Enable at boot": "Habilitar no boot",
    "Disable at boot": "Desabilitar no boot",
    "enabled at boot": "habilitado no boot",
    "disabled at boot": "desabilitado no boot",
    "Select all": "Selecionar tudo",
    "SysVinit services: scripts in /etc/init.d (runit also uses /etc/init.d on Devuan).": "Serviços SysVinit: scripts em /etc/init.d (o runit também usa /etc/init.d no Devuan).",
    "Recovery and maintenance - GParted, TestDisk, smartctl, Timeshift": "Recuperação e manutenção - GParted, TestDisk, smartctl, Timeshift",
    "Tools to fix, diagnose and back up your system. GParted and Timeshift open with admin approval; TestDisk and smartctl open in a terminal with sudo.": "Ferramentas para consertar, diagnosticar e fazer backup do sistema. GParted e Timeshift abrem com aprovação de administrador; TestDisk e smartctl abrem num terminal com sudo.",
    "Diagnosis pack created": "Pacote de diagnóstico criado",
    "Edit partitions and disks (GParted)": "Editar partições e discos (GParted)",
    "Recover partitions and files (TestDisk / PhotoRec)": "Recuperar partições e arquivos (TestDisk / PhotoRec)",
    "Check disk health (smartctl)": "Verificar a saúde do disco (smartctl)",
    "Clone a disk or partition (ddrescue / fsarchiver)": "Clonar um disco ou partição (ddrescue / fsarchiver)",
    "Clone a disk or partition": "Clonar um disco ou partição",
    "Backup or restore the system (Timeshift)": "Fazer backup ou restaurar o sistema (Timeshift)",
    "Create a diagnosis pack in /tmp": "Criar um pacote de diagnóstico em /tmp",
    "Open a recovery terminal": "Abrir um terminal de recuperação",
    "No program given.": "Nenhum programa informado.",
    "Tool not found:": "Ferramenta não encontrada:",
    "Tool opened.": "Ferramenta aberta.",
    "No command defined.": "Nenhum comando definido.",
    "Empty command.": "Comando vazio.",
    "Opened.": "Aberto.",
    "Command sent to the terminal.": "Comando enviado ao terminal.",
    "clover-magic-cmd was not found.": "clover-magic-cmd não foi encontrado.",
    "Could not run": "Não foi possível executar",
    "Could not open": "Não foi possível abrir",
    "Could not start clover-magic-cmd:": "Não foi possível iniciar o clover-magic-cmd:",
    "of": "de",
    "used": "usados",
    "Version": "Versão",
    "Kernel": "Kernel",
    "Init": "Init",
    "Memory": "Memória",
    "Disk": "Disco",
    "Hostname": "Nome do computador",
    "Copy info": "Copiar informações",
    "AppImage apps with AM - install, update and open AM-GUI": "Apps AppImage com AM - instalar, atualizar e abrir o AM-GUI",
    "Install or update AM-GUI": "Instalar ou atualizar o AM-GUI",
    "Open AM-GUI": "Abrir o AM-GUI",
    "Update AppImage apps": "Atualizar apps AppImage",
    "Open AM in terminal": "Abrir o AM no terminal",
    "Remove AM-GUI": "Remover o AM-GUI",
    "AM core: installed": "Núcleo do AM: instalado",
    "AM core: not found": "Núcleo do AM: não encontrado",
    "AM-GUI: installed": "AM-GUI: instalado",
    "AM-GUI: not installed": "AM-GUI: não instalado",
    "AppImage apps with AM: install and update AM-GUI, open the graphical store, update AppImage apps and open AM in a terminal.": "Apps AppImage com o AM: instale e atualize o AM-GUI, abra a loja gráfica, atualize os apps AppImage e abra o AM no terminal.",
    "Install or update the AM-GUI graphical store (AppImage) with am -i am-gui. Needs internet.": "Instala ou atualiza a loja gráfica AM-GUI (AppImage) com am -i am-gui. Precisa de internet.",
    "Open the AM-GUI graphical store to search, install, update and remove AppImage apps.": "Abre a loja gráfica AM-GUI para buscar, instalar, atualizar e remover apps AppImage.",
    "Update all AppImage apps installed with AM (am -u --apps).": "Atualiza todos os apps AppImage instalados com o AM (am -u --apps).",
    "Open Konsole with AM help and quick commands (am -q, am -i, am -l, am -u --apps).": "Abre o Konsole com a ajuda e os comandos rápidos do AM (am -q, am -i, am -l, am -u --apps).",
    "Remove the AM-GUI AppImage and its launcher (am -r am-gui).": "Remove o AppImage AM-GUI e o atalho (am -r am-gui).",
    "AM manages AppImage apps on Clover. am-gui adds a graphical store: search, install, update and remove AppImage apps. Admin actions open a terminal with the exact command.": "O AM gerencia apps AppImage no Clover. O am-gui adiciona uma loja gráfica: buscar, instalar, atualizar e remover apps AppImage. As ações de administrador abrem um terminal com o comando exato.",
    "AM-GUI is not installed. Click 'Install or update AM-GUI' first.": "O AM-GUI não está instalado. Clique primeiro em 'Instalar ou atualizar o AM-GUI'.",
    "Could not open AM-GUI.": "Não foi possível abrir o AM-GUI.",
    "Could not open Konsole.": "Não foi possível abrir o Konsole.",
    "Clover Doctor": "Diagnóstico do Clover",
    "Read-only health check": "Verificação de saúde somente leitura",
    "Search the report...": "Buscar no relatório...",
    "Nothing is changed by this check.": "Esta verificação não altera nada.",
    "Copy report": "Copiar relatório",
    "Run again (F5)": "Executar de novo (F5)",
    "No line matches the search.": "Nenhuma linha corresponde à busca.",
    "OK": "OK",
    "warnings": "avisos",
    "failures": "falhas",
    "Problems found. Review the failed checks below.": "Problemas encontrados. Veja as falhas abaixo.",
    "Usable, with warnings. Review the warnings below.": "Utilizável, com avisos. Veja os avisos abaixo.",
    "No problems found. The system is healthy.": "Nenhum problema encontrado. O sistema está saudável.",
    "Unavailable": "Indisponível",
    "Open in own window": "Abrir em janela própria",
    "Back to actions": "Voltar às ações",
    "View command": "Ver comando",
    "Show command": "Ver comando",
    "Suggested action": "Ação sugerida",
    "Updates": "Atualizações",
    "Updates center": "Central de atualizações",
    "Security and hardening": "Segurança e hardening",
    "Profile": "Perfil",
    "Check now": "Verificar agora",
    "Copy report": "Copiar relatório",
    "Open in Clover": "Abrir na Central",
    "Open in own window instead": "Abrir em janela própria",
    "Read-only check. No change is made by this page.": "Verificação só de leitura. Esta página não altera nada.",
    "Upgradable packages": "Pacotes atualizáveis",
    "Running kernel": "Kernel em uso",
    "Newest kernel": "Kernel mais novo instalado",
    "Pending reboot": "Reinício pendente",
    "Yes": "Sim",
    "No": "Não",
    "Firewall (UFW)": "Firewall (UFW)",
    "Active": "Ativo",
    "Inactive": "Inativo",
    "Needs administrator approval": "Precisa de aprovação de administrador",
    "Configure firewall": "Configurar firewall",
    "Security and backup kit": "Kit de segurança e backup",
    "Server helpers (Clover Server)": "Helpers do servidor (Clover Server)",
    "Summit profile: LTS kernel and stable packages. Security updates come from the official repositories; backports are only installed when you ask for them.": "Perfil Summit: kernel LTS e pacotes estáveis. As atualizações de segurança vêm dos repositórios oficiais; backports só são instalados quando você pede.",
    "Server profile: hardening helpers for homelabs and servers (SSH, firewall and services).": "Perfil Server: helpers de hardening para homelabs e servidores (SSH, firewall e serviços).",
    "Desktop profile: updates, backports opt-in and the full Clover tool set.": "Perfil Desktop: atualizações, backports opcionais e o conjunto completo de ferramentas do Clover.",
    "Update the system": "Atualizar o sistema",
    "Update settings": "Configurações de atualização",
    "Open Discover": "Abrir o Discover",
    "Update store catalog": "Atualizar catálogo da Loja",
    "Reboot later to use the newest kernel.": "Reinicie depois para usar o kernel mais novo.",
    "All actions show the exact command before they run.": "Todas as ações mostram o comando exato antes de executar.",
    "Edit and manage partitions on disks and USB drives.": "Editar e gerenciar partições em discos e pendrives.",
    "Recover lost partitions and files from a damaged disk.": "Recuperar partições e arquivos de um disco danificado.",
    "Check the health and S.M.A.R.T. data of your disks.": "Verificar a saúde e os dados S.M.A.R.T. dos discos.",
    "Clone a disk or partition with ddrescue or fsarchiver (opens a terminal with the command).": "Clonar um disco ou partição com ddrescue ou fsarchiver (abre um terminal com o comando).",
    "Create or restore system snapshots with Timeshift.": "Criar ou restaurar snapshots do sistema com o Timeshift.",
    "Collect system information into a .tar.gz file in /tmp (sanitized).": "Coletar informações do sistema num arquivo .tar.gz em /tmp (sanitizado).",
    "Open a terminal to run recovery commands manually.": "Abrir um terminal para rodar comandos de recuperação manualmente.",
    "Open": "Abrir",
    "Not installed": "Não instalado",
    "Install with": "Instale com",
    "This tool is not installed.": "Esta ferramenta não está instalada.",
    "Tool opened.": "Ferramenta aberta.",
    "Could not open": "Não foi possível abrir",
    "Make sure the program is installed. Use View command to audit the exact command.": "Confirme que o programa está instalado. Use Ver comando para auditar o comando exato.",
    "Copy": "Copiar",
    "Copied!": "Copiado!",
    "The command is shown for audit. You can copy it and run it in a terminal.": "O comando é mostrado para auditoria. Você pode copiá-lo e rodar num terminal.",
    "Services (init)": "Serviços (init)",
    "Filter services...": "Filtrar serviços...",
    "Start": "Iniciar",
    "Stop": "Parar",
    "Restart": "Reiniciar",
    "Enable at boot": "Habilitar no boot",
    "Disable at boot": "Desabilitar no boot",
    "enabled at boot": "habilitado no boot",
    "disabled at boot": "desabilitado no boot",
    "enabled": "habilitado",
    "disabled": "desabilitado",
    "Run again": "Executar de novo",
    "Loading...": "Carregando...",
    "No services found.": "Nenhum serviço encontrado.",
    "Search services...": "Buscar serviços...",
    "Status": "Status",
    "Ready.": "Pronto.",
}

CAT_DESC_PT = {
    "home": "Ações recomendadas e ferramentas rápidas",
    "hardware": "Drivers, firmware, kernels, memória e dispositivos",
    "software": "Escritório, jogos, desenvolvimento, design e codecs",
    "appearance": "Clover Breath (padrão, baseado no Manjaro Breath) e o visual Breeze opcional",
    "everyone": "Conjuntos prontos para estudante, escritório, músico, gamer e infraestrutura de redes",
    "enterprise": "Empresas, escritórios, servidores, administradores e homelabs",
    "system": "Atualizações, boot, conserto, limpeza e backups",
    "network": "Wi-Fi, Bluetooth, impressoras e Flatpak",
    "security": "Firewall, hardening, proteção de dados e backups",
    "settings": "Configure tudo: tela, som, teclado, usuários, idioma e mais",
    "tools": "Diagnóstico, serviços, init, recuperação, ajuda e instalador",
}

UI_PT.update({
    "Search actions... (Ctrl+F)  e.g. kernel, printer, theme, init": "Buscar ações... (Ctrl+F)  ex.: kernel, impressora, tema, init",
    "Not installed": "Não instalado",
    "Installed": "Instalado",
    "Partly installed": "Parcialmente instalado",
    "The exact command is shown below. When you run it, a terminal opens with sudo and the result is written to /var/log/clover/central-clover.log.": "O comando exato aparece abaixo. Ao executar, um terminal abre com sudo e o resultado vai para /var/log/clover/central-clover.log.",
    "This tool opens in its own window.": "Esta ferramenta abre na própria janela.",
    "Copied!": "Copiado!",
    "_Cancel": "_Cancelar",
    "_Copy command": "_Copiar comando",
    "_Run in terminal": "_Executar no terminal",
    "_Open": "_Abrir",
    "_Close": "_Fechar",
    "Clover Control Center: {}": "Central Clover: {}",
    "About Clover": "Sobre o Clover",
    "About Clover Control Center": "Sobre a Central Clover",
    "Settings opened.": "Configurações abertas.",
    "Hello! What do you want to do?": "Olá! O que você quer fazer?",
    "Recommended Clover actions. Every action is safe to repeat and shows the exact command before it runs.": "Ações recomendadas do Clover. Todas podem ser repetidas com segurança e mostram o comando exato antes de rodar.",
    "Ready. Click an action to see the exact command first.": "Pronto. Clique numa ação para ver o comando exato antes.",
    "No action found for this search.": "Nenhuma ação encontrada nesta busca.",
    "Search": "Buscar",
    "No log yet. Run an action first.": "Ainda sem log. Execute uma ação primeiro.",
    "Control Center logs": "Logs da Central Clover",
    "show system information": "mostrar informações do sistema",
    "show Clover Control Center log": "mostrar o log da Central Clover",
    "GNU/Linux": "GNU/Linux",
    "Status of {s}": "Status de {s}",
    "Start {s}": "Iniciar {s}",
    "Stop {s}": "Parar {s}",
    "Restart {s}": "Reiniciar {s}",
    "Enable {s} at boot": "Habilitar {s} no boot",
    "Disable {s} at boot": "Desabilitar {s} no boot",
    "boot: yes": "boot: sim",
    "boot: no": "boot: não",
    "Welcome to Clover GNU/Linux": "Bem-vindo ao Clover GNU/Linux",
    "Welcome to Clover {release}": "Bem-vindo ao Clover {release}",
    "Live system: test everything from the USB stick and install to the disk when you want. SysVinit with optional runit, easy for everyone.": "Sistema live: teste tudo pelo pendrive e instale no disco quando quiser. SysVinit com runit opcional, fácil para todos.",
    "Installed and ready to use. SysVinit with optional runit, easy for everyone.": "Instalado e pronto para usar. SysVinit com runit opcional, fácil para todos.",
    "Clover GNU/Linux {release} - KDE Plasma 6 - native GTK 3 theme - SysVinit": "Clover GNU/Linux {release} - KDE Plasma 6 - tema GTK 3 nativo - SysVinit",
    "Clover Store": "Clover Store (Loja)",
    "Clover Control Center": "Central Clover",
    "Clover Help": "Ajuda do Clover",
    "Recovery and diagnosis": "Recuperação e diagnóstico",
    "GParted, TestDisk, smartctl, Timeshift, memtest and system diagnosis.": "GParted, TestDisk, smartctl, Timeshift, memtest e diagnóstico do sistema.",
    "Quick diagnosis": "Diagnóstico rápido",
    "Checks the boot system (init), APT, backports, GPU, memory and services.": "Verifica o sistema de boot (init), APT, backports, GPU, memória e serviços.",
    "Install Clover on the disk": "Instalar o Clover no disco",
    "Opens the installer (Calamares): choose the disk and go. Works on BIOS and UEFI.": "Abre o instalador (Calamares): escolha o disco e pronto. Funciona em BIOS e UEFI.",
    "Mode: Live (ISO) - the installer is available.": "Modo: Live (ISO) - o instalador está disponível.",
    "Mode: installed system - the install option is hidden.": "Modo: sistema instalado - a opção de instalar fica oculta.",
    "Open Clover Control Center": "Abrir a Central Clover",
    "Drivers, firmware, apps, Clover Breath themes, Clover For Everyone setups, settings and maintenance in one place.": "Drivers, firmware, apps, temas Clover Breath, conjuntos Clover For Everyone, configurações e manutenção em um só lugar.",
    "App store (KDE Discover)": "Loja de aplicativos (KDE Discover)",
    "Install, remove and update apps from the Clover, Devuan and Debian repositories. Flatpak apps appear when Flatpak is enabled.": "Instale, remova e atualize apps dos repositórios do Clover, Devuan e Debian. Apps do Flatpak aparecem quando o Flatpak está ativo.",
    "Quick guide: internet, apps, updates, themes, init freedom, drivers and recovery.": "Guia rápido: internet, apps, atualizações, temas, liberdade de init, drivers e recuperação.",
    "available actions:": "ações disponíveis:",
    "Control Center": "Central de Controle",
    "Overview": "Visão geral",
    "Yogurt package manager": "Gerenciador de pacotes Yogurt",
    "Search, install, remove and update packages from APT, Flatpak, Homebrew and AM, and build .deb packages from GitHub/GitLab releases.": "Pesquise, instale, remova e atualize pacotes do APT, Flatpak, Homebrew e AM, e gere pacotes .deb de releases GitHub/GitLab.",
    "Update the system": "Atualizar o sistema",
    "apt update + upgrade + autoremove + clean through the official Clover, Devuan and Debian repositories.": "apt update + upgrade + autoremove + clean pelos repositórios oficiais do Clover, Devuan e Debian.",
    "System settings": "Configurações do sistema",
    "Display, sound, keyboard, network, users, appearance and every KDE Plasma setting.": "Tela, som, teclado, rede, usuários, aparência e todas as configurações do KDE Plasma.",
    "Files (Dolphin)": "Arquivos (Dolphin)",
    "Browse disks, folders, USB drives and network shares.": "Navegue por discos, pastas, pendrives e compartilhamentos de rede.",
    "Web browser (Firefox)": "Navegador (Firefox)",
    "Firefox ESR with the Clover work and study bookmarks.": "Firefox ESR com os favoritos de trabalho e estudo do Clover.",
    "Terminal (Konsole)": "Terminal (Konsole)",
    "Open the Clover Konsole profile with the DejaVu Sans Mono 10 font.": "Abre o perfil Clover do Konsole com a fonte DejaVu Sans Mono 10.",
    "Not installed": "Não instalado",
    "Partly installed": "Parcialmente instalado",
    "Open Clover Store (Yogurt)": "Abrir o Clover Store (Yogurt)",
    "Update the system": "Atualizar o sistema",
    "Updates center": "Central de atualizações",
    "Yogurt package manager": "Gerenciador de pacotes Yogurt",
    "Repositories": "Repositórios",
    "Updates available": "Atualizações disponíveis",
    "Packages with updates": "Pacotes com atualizações",
    "Upgrade all with Yogurt": "Atualizar tudo com o Yogurt",
    "Update package lists": "Atualizar listas de pacotes",
    "Update lists and app catalog": "Atualizar listas e catálogo de apps",
    "Update settings": "Configurações de atualização",
    "Update the system (APT)": "Atualizar o sistema (APT)",
    "Source files": "Arquivos de fonte",
    "Active entries": "Entradas ativas",
    "Custom repositories": "Repositórios personalizados",
    "Add repository...": "Adicionar repositório...",
    "View source files": "Ver arquivos de fonte",
    "Add repository": "Adicionar repositório",
    "Add": "Adicionar",
    "Name": "Nome",
    "URI": "URI",
    "Suite / branch": "Suíte / branch",
    "Components": "Componentes",
    "Remove": "Remover",
    "No APT source found.": "Nenhuma fonte APT encontrada.",
    "APT source files": "Arquivos de fonte do APT",
    "No APT source file found.": "Nenhum arquivo de fonte APT encontrado.",
    "Creates /etc/apt/sources.list.d/clover-custom-NAME.list. Prefer signed repositories with https://.": "Cria /etc/apt/sources.list.d/clover-custom-NOME.list. Prefira repositórios assinados com https://.",
    "Name: use lowercase letters, digits and hyphens (2-33 characters).": "Nome: use letras minúsculas, números e hífens (2 a 33 caracteres).",
    "URI must start with http:// or https:// and have no spaces.": "A URI precisa começar com http:// ou https:// e não pode ter espaços.",
    "Suite: use letters, digits, dot, dash or slash.": "Suíte: use letras, números, ponto, hífen ou barra.",
    "Components: space-separated words (for example main contrib).": "Componentes: palavras separadas por espaço (por exemplo main contrib).",
    "Check the repository data": "Confira os dados do repositório",
    "Custom repositories live in /etc/apt/sources.list.d/clover-custom-*.list. Disable a repository by commenting its line or removing a custom file.": "Repositórios personalizados ficam em /etc/apt/sources.list.d/clover-custom-*.list. Desative um repositório comentando a linha ou removendo um arquivo personalizado.",
    "Hostname": "Nome do computador",
    "Interfaces": "Interfaces",
    "Default gateway": "Gateway padrão",
    "Wi-Fi": "Wi-Fi",
    "Present": "Presente",
    "Not found": "Não encontrado",
    "Network overview": "Visão de rede",
    "No network interface found.": "Nenhuma interface de rede encontrada.",
    "Network settings": "Configurações de rede",
    "Printers and scanners": "Impressoras e scanners",
    "Firewall status (UFW)": "Estado do firewall (UFW)",
    "Restart NetworkManager": "Reiniciar o NetworkManager",
    "Runs /etc/init.d/network-manager restart with admin approval.": "Roda /etc/init.d/network-manager restart com aprovação de administrador.",
    "Accounts": "Contas",
    "Administrators (sudo)": "Administradores (sudo)",
    "Current user": "Usuário atual",
    "Users and groups overview": "Usuários e grupos",
    "No local account found.": "Nenhuma conta local encontrada.",
    "Open Users settings": "Abrir configurações de Usuários",
    "Add user (terminal)": "Adicionar usuário (terminal)",
    "Change my password (terminal)": "Trocar minha senha (terminal)",
    "View /etc/group": "Ver /etc/group",
    "Runs adduser in a terminal with admin approval.": "Roda adduser em um terminal com aprovação de administrador.",
    "Runs passwd as your user in a terminal.": "Roda passwd como seu usuário em um terminal.",
    "Backups and restore": "Backups e restauração",
    "Backups": "Backups",
    "Total size": "Tamanho total",
    "Newest backup": "Backup mais recente",
    "None": "Nenhum",
    "Folder": "Pasta",
    "Create backup now": "Criar backup agora",
    "Open backup folder": "Abrir pasta de backups",
    "Restore newest (terminal)": "Restaurar o mais recente (terminal)",
    "No backup yet. Create one with the button above.": "Nenhum backup ainda. Crie um com o botão acima.",
    "Runs clover-backup as your user. It saves the home folder in ~/Clover-Backups.": "Roda clover-backup como seu usuário. Ele salva a pasta pessoal em ~/Clover-Backups.",
    "Runs clover-backup --restore in a terminal. It asks before overwriting files.": "Roda clover-backup --restore em um terminal. Ele pergunta antes de sobrescrever arquivos.",
    "Everything is up to date.": "Tudo está atualizado.",
    "Showing the first 200 of": "Mostrando os primeiros 200 de",
    "packages": "pacotes",
    "All actions show the exact command before they run. KDE Discover is an optional legacy fallback.": "Todas as ações mostram o comando exato antes de rodar. O KDE Discover é uma alternativa legada opcional.",
    "MAC": "MAC",
    "Categories": "Categorias",
    "Search actions": "Buscar ações",
    "Type to filter actions. Press Enter to open the first result.": "Digite para filtrar ações. Pressione Enter para abrir o primeiro resultado.",
    "Runs apt-get update to refresh the package lists.": "Roda apt-get update para atualizar as listas de pacotes.",
    "Runs yogurt upgrade in a terminal: apt-get update, apt-get upgrade, Flatpak update and cleaning.": "Roda yogurt upgrade em um terminal: apt-get update, apt-get upgrade, atualização do Flatpak e limpeza.",
    "Command sent to the terminal.": "Comando enviado ao terminal.",
    "Show updates": "Mostrar atualizações",
    "Clover Store (Yogurt)": "Loja do Clover (Yogurt)",
    "Search, install, remove and update APT packages, local .deb files and Flatpak apps. Build .deb packages from GitHub/GitLab releases and see available updates.": "Busque, instale, remova e atualize pacotes APT, arquivos .deb locais e apps Flatpak. Gere pacotes .deb de releases GitHub/GitLab e veja as atualizações disponíveis.",
})

CAT_DESC_PT.setdefault("home", CAT_DESC_PT.get("home", ""))

# --- Central Clover: id -> (titulo, descricao, selo) em pt-BR ---
ACTION_PT = {
    "update": ("Atualizar o sistema", "apt update + upgrade + autoremove + clean. Mantém o Clover atualizado.", "Manutenção"),
    "init": ("Sistema de boot (init)", "Abre o clover-init: SysVinit por padrão, runit opcional para o próximo boot. O systemd nunca é imposto.", "Init"),
    "doctor": ("Diagnóstico do sistema", "Verificação só de leitura: init, APT, backports, GPU, memória, serviços e firmware.", "Só leitura"),
    "office": ("LibreOffice Fresh", "Instala o LibreOffice Fresh dos backports: Writer, Calc, Impress, Draw, GTK3, com suporte a inglês e português.", "Escritório"),
    "kernel": ("Kernel atual (backports)", "Instala o kernel mais novo do excalibur-backports com headers. O kernel LTS continua no GRUB.", "Backports"),
    "zram": ("zram (mais swap)", "Usa zram com lz4, 75% da RAM e prioridade 100 pelo serviço SysVinit do Clover. Rápido em CPUs antigas e notebooks com pouca RAM.", "Pouca RAM"),
    "rescue": ("Ferramentas de recuperação", "Abre o clover-rescue: GParted, TestDisk, smartctl, ddrescue/fsarchiver, Timeshift e diagnóstico.", "Resgate"),
    "nvidia": ("Drivers NVIDIA", "Driver proprietário NVIDIA dos backports: nvidia-driver, nvidia-settings, nvidia-vulkan-icd e firmware-nvidia-gsp.", "Backports"),
    "graphics": ("Pilha gráfica (Mesa / Vulkan)", "Mesa, drivers Vulkan, aceleração de vídeo VA-API e ferramentas Mesa para GPUs Intel, AMD e NVIDIA.", "Gráficos"),
    "firmware": ("Firmware extra", "Wi-Fi, vídeo e Bluetooth: firmware-linux, nonfree, misc, iwlwifi, realtek, atheros, mediatek e Broadcom (MacBooks).", "Hardware"),
    "broadcom": ("Wi-Fi Broadcom (firmware / wl)", "Suporte a Wi-Fi Broadcom: firmware-brcm80211 (brcmfmac) e broadcom-sta-dkms 6.30.223.271-33 (wl, via dkms) do Debian 13, com SHA256 verificado, e firmware-b43-installer como alternativa.", "Hardware"),
    "lts": ("Kernel LTS (base 6.12)", "Mantém o kernel LTS do arquivo base Excalibur. Escolha-o no GRUB quando precisar.", "LTS"),
    "trim": ("TRIM em SSDs", "Roda fstrim em todos os sistemas de arquivos montados que aceitam discard (SSDs).", "SSD"),
    "battery": ("Bateria do notebook (TLP)", "Instala e inicia o TLP para melhorar a bateria em notebooks (Intel, AMD e outros).", "Notebook"),
    "webcam": ("Teste de webcam e microfone", "Instala o Cheese (webcam) e ferramentas do PipeWire para testar câmera e microfone.", "Câmera"),
    "yogurt": ("Gerenciador de pacotes Yogurt", "Abre o Yogurt, o gerenciador unificado do Clover: buscar, ver detalhes, instalar, remover, atualizar e melhorar pacotes do APT, Flatpak, Homebrew e AM, além de instalar arquivos .deb locais e gerar pacotes .deb de releases GitHub/GitLab. O terminal auxiliar mostra o comando exato.", "Pacotes"),
    "store": ("Clover Store (Yogurt)", "Abre o Yogurt, a Loja do Clover: buscar, instalar, remover e atualizar pacotes APT, arquivos .deb locais e apps Flatpak em uma janela. O Yogurt verifica e instala atualizações e mostra o comando exato. O KDE Discover continua como alternativa legada opcional.", "Loja"),
    "am": ("Apps AppImage (AM + AM-GUI)", "Gerencia apps AppImage com o AM (ivan-hc/AM): instala ou atualiza a loja gráfica AM-GUI, abre o AM-GUI, atualiza todos os apps AppImage ou abre o AM no terminal.", "AppImage"),
    "loja-catalogo": ("Atualizar índices e catálogo de apps", "Roda apt-get update para o Yogurt (pacotes APT, arquivos .deb e remotos Flatpak) e atualiza o catálogo AppStream usado nos ícones dos apps e na Loja Discover legada opcional.", "Loja"),
    "work": ("Trabalho e documentos", "Instala LibreOffice (Writer, Calc, Impress, Draw, GTK 3), fontes compatíveis com Word (Carlito, Caladea, Liberation), HomeBank para orçamento, KeePassXC para senhas, PDF Arranger e qpdf para PDFs, OCRmyPDF com Tesseract, Simple Scan e utilitários Poppler. Funciona offline em qualquer país; o pacote de português está incluído e o inglês já vem no LibreOffice.", "Trabalho"),
    "apps-extras": ("OnlyOffice e Zoom (Flatpak)", "Apps que o Debian não traz: ONLYOFFICE Desktop Editors (arquivos Word, Excel e PowerPoint) e reuniões Zoom, do Flathub. O Yogurt e o Clover Store gerenciam os apps Flatpak e suas atualizações.", "Flatpak"),
    "codecs": ("Codecs de multimídia", "Vídeo, áudio e streaming: ffmpeg, VLC e plugins do GStreamer (bad/ugly/libav/alsa).", "Multimídia"),
    "jogos": ("Steam e Lutris (Flatpak)", "Instala Flatpak/Flathub e o KCM do Flatpak, mais os apps Steam e Lutris. O Yogurt e o Clover Store gerenciam os apps Flatpak e suas atualizações. Use com o clover-gaming para melhor desempenho.", "Jogos"),
    "extras": ("Clover Extras (clover-extras)", "Metapacote para o que fica fora da ISO padrão (~1 GB): LibreOffice Fresh 26.x, GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio e ferramentas de desenvolvimento.", "Metapacote"),
    "gaming": ("Kit de jogos (clover-gaming)", "GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine e vm.max_map_count alto para Steam/Proton/Lutris.", "Jogos"),
    "dev": ("Desenvolvimento (clover-devel)", "Compiladores (GCC, G++, Clang/LLD), make, cmake, ninja, pkg-config, gdb, Rust (rustc e cargo), Python 3 com pip/venv e headers, Node.js com npm, git, jq, tree, shellcheck e vim-tiny.", "Metapacote"),
    "design": ("Design (clover-design)", "GIMP, Inkscape, Krita, Blender, Kdenlive e OBS Studio para imagem, vetor, 3D e vídeo.", "Metapacote"),
    "multimedia": ("Multimídia (clover-multimedia)", "VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp e plugins do GStreamer para tocar, editar, converter e baixar vídeo e áudio.", "Metapacote"),
    "vscode": ("VS Code (clover-vscode)", "Adiciona o repositório assinado da Microsoft (vscode.sources + chave microsoft.gpg) e instala o Visual Studio Code como pacote code. As atualizações vêm pelo APT; sem snap.", "Editor"),
    "vscodium": ("VSCodium (clover-vscodium)", "Adiciona o repositório assinado do VSCodium (vscodium.sources + chave vscodium.gpg) e instala o VSCodium como pacote codium: um VS Code livre, sem telemetria da Microsoft. Atualiza pelo APT.", "Editor"),
    "theme-breath": ("Clover Breath (padrão, baseado no Manjaro Breath)", "Visual padrão do Clover: esquema Clover Breath (cores originais do Manjaro Breath, sem verde extra), ícones Breeze com o logo do Clover nos menus Iniciar, estilo Plasma Clover Breath, decoração de janelas Breeze e tema GTK Breath para apps GTK.", "Padrão"),
    "theme-breath-dark": ("Clover Breath Dark", "Clover Breath escuro: esquema e estilo Plasma Clover Breath Dark (baseados no Manjaro Breath), ícones Breeze Dark com o logo do Clover, decoração Breeze e tema GTK Breath Dark. As opções clara e escura do KDE usam Clover Breath Light e Clover Breath Dark.", "Escuro"),
    "theme-breeze": ("Breeze (KDE Breeze + GTK Breeze)", "Visual opcional Breeze: cores e estilo Plasma Breeze originais, ícones Breeze (com o logo do Clover nos menus Iniciar) e tema GTK Breeze, para os apps GTK 3 seguirem o KDE.", "Claro"),
    "theme-breeze-dark": ("Breeze Dark (KDE Breeze Dark + GTK Breeze Dark)", "Cores e estilo Plasma Breeze Dark originais, ícones Breeze Dark (com o logo do Clover nos menus Iniciar) e tema GTK Breeze Dark para apps GTK 3.", "Escuro"),
    "everyone-student": ("Estudante (Clover For Everyone)", "Instala o kit de estudos: LibreOffice, Zotero, Anki, fontes de tipografia, ferramentas de PDF/OCR, anotações e as ferramentas de desenvolvimento do Clover para aulas de programação.", "Estudante"),
    "everyone-office": ("Escritório (Clover For Everyone)", "Instala o kit de escritório: LibreOffice, fontes compatíveis com Word, HomeBank, KeePassXC, PDF Arranger, OCRmyPDF, Tesseract, Simple Scan e Poppler.", "Escritório"),
    "everyone-musician": ("Músico (Clover For Everyone)", "Instala o kit de produção musical: Ardour, Audacity, Hydrogen, JACK/QjackCtl, PipeWire JACK, plugins LV2 (LSP, Calf), privilégios de tempo real e o grupo de áudio.", "Músico"),
    "everyone-gamer": ("Gamer (Clover For Everyone)", "Instala o kit de jogos: clover-gaming, Wine, Winetricks, GameMode, drivers Mesa Vulkan/OpenGL, ferramentas Vulkan e suporte a controles de jogo.", "Gamer"),
    "everyone-infra": ("Infraestrutura e redes (Clover For Everyone)", "Instala o kit de infra/redes: nmap, tcpdump, wireshark, sshfs, net-tools, dnsutils, ethtool, tmux e as ferramentas do Clover Server. O Clover Server é a edição dedicada a servidores.", "Infra"),
    "sddm-wallpaper": ("Papel de parede do Plasma no SDDM", "Copia o papel de parede atual do KDE Plasma para a tela de login (SDDM, tema Breeze), mantendo o logo do Clover. O novo fundo aparece na próxima tela de login.", "Sincronizar"),
    "migrar": ("Atualizar e sincronizar (sem reinstalar)", "Salva /etc, garante o repositório assinado, roda apt full-upgrade, sincroniza o papel de parede do Plasma com o SDDM, aplica tipografia e perfil do Konsole aos usuários existentes e confere a versão. Seus arquivos e programas continuam.", "Sem reinstalar"),
    "aptfix": ("Consertar pacotes (APT/dpkg)", "dpkg --configure -a, apt -f install, autoremove e clean: conserta instalações interrompidas.", "Conserto"),
    "repo": ("Repositório do Clover (APT assinado)", "Garante o repositório oficial do Clover (chave assinada + /etc/apt/sources.list.d/clover.list) e atualiza as listas de pacotes.", "Repositório"),
    "clean": ("Limpar caches e órfãos", "Remove pacotes órfãos, cache do APT, listas antigas e arquivos temporários. Libera espaço com segurança.", "Limpeza"),
    "grub": ("Regenerar o GRUB", "Roda update-grub para atualizar o menu de boot (kernels, memtest86+, nome Clover, outros sistemas).", "Boot"),
    "timeshift": ("Backups com Timeshift", "Instala o Timeshift se precisar e o abre para criar ou restaurar snapshots do sistema.", "Backup"),
    "backup": ("Backup da pasta pessoal (tar.gz)", "Cria um backup simples da sua pasta pessoal em ~/Clover-Backups, sem caches nem lixeira, lista os backups e restaura um deles.", "Backup"),
    "seguranca": ("Kit de segurança e backup", "Instala e ativa o firewall UFW (nega entrada, permite saída), instala o Timeshift e o rsync para backups e mostra o estado do firewall.", "Segurança"),
    "language": ("Idioma e região", "Abre as configurações de Idioma e Região para mudar idioma, formatos, fuso horário e teclado.", "Configurações"),
    "keyboard": ("Teclado", "Abre as configurações de Teclado: layouts, repetição e atalhos.", "Configurações"),
    "mouse": ("Mouse e touchpad", "Abre as configurações de Mouse e Touchpad: velocidade, rolagem, toque para clicar e gestos.", "Configurações"),
    "display": ("Tela e monitores", "Abre as configurações de Tela: resolução, escala, rotação, taxa de atualização e vários monitores.", "Configurações"),
    "sound": ("Som e microfone", "Abre as configurações de Som: dispositivos, volume, balanço e saída padrão.", "Configurações"),
    "network-settings": ("Configurações de rede", "Abre as configurações de Rede: Wi-Fi, cabo, VPN e proxy.", "Configurações"),
    "bluetooth": ("Bluetooth", "Instala BlueZ e Blueman, inicia o serviço Bluetooth (compatível com SysVinit) e habilita Configurações do Sistema > Bluetooth (bluedevil).", "Sem fio"),
    "printers": ("Impressoras e scanners", "Instala CUPS, drivers de impressora, scanners SANE e o app de Impressoras, e habilita o CUPS.", "Impressoras"),
    "firewall": ("Firewall simples (UFW)", "Instala o UFW com padrão seguro (nega entrada, permite saída), adiciona o KCM de Firewall e mostra o status.", "Segurança"),
    "firewall-status": ("Ver o firewall (UFW)", "Mostra o estado do firewall UFW, sem alterar regras.", "Status"),
    "flatpak": ("Flatpak + Flathub", "Instala o Flatpak, habilita o repositório Flathub e o KCM de permissões do Flatpak (Configurações do Sistema > Flatpak). O Yogurt e o Clover Store instalam, removem e atualizam apps Flatpak. O Clover não inclui Flatpak por padrão.", "Opcional"),
    "flatpak-update": ("Atualizar Flatpaks", "Roda flatpak update -y para atualizar todos os apps Flatpak instalados.", "Opcional"),
    "users": ("Usuários e contas", "Abre as configurações de Usuários para adicionar contas, trocar senhas e imagens.", "Configurações"),
    "clock": ("Data e hora", "Abre as configurações de Data e Hora: relógio, fuso horário e hora automática.", "Configurações"),
    "power": ("Energia e bateria", "Abre as configurações de Energia (powerdevil): suspensão, brilho da tela, comportamento da bateria e perfis de energia.", "Configurações"),
    "update-settings": ("Configurações de atualização", "Abre as configurações de Atualização de Software (kde-config-updates): baixar e instalar atualizações automaticamente ou perguntar antes.", "Configurações"),
    "gamma": ("Cor do monitor (gamma)", "Abre as configurações de Cor do Monitor (kgamma): ajusta gamma e brilho de cada monitor.", "Configurações"),
    "accessibility": ("Acessibilidade", "Abre as configurações de Acessibilidade: zoom, leitor de tela, teclas de aderência e alto contraste.", "Configurações"),
    "default-apps": ("Aplicativos padrão", "Abre as configurações de Aplicativos Padrão: navegador, e-mail, gerenciador de arquivos e mais.", "Configurações"),
    "look": ("Estilo do desktop (fontes, ícones, cursores, efeitos)", "Abre as configurações de Estilo do Plasma para ícones, cursores, fontes, decoração de janelas e efeitos. Use Aparência aqui para temas em um clique.", "Configurações"),
    "fonts": ("Fontes", "Abre as configurações de Fontes (kcm_fonts): muda fontes geral, largura fixa, pequena, barra de ferramentas e menu. O padrão do Clover é Noto Sans 10 e DejaVu Sans Mono 10 em 96 DPI.", "Configurações"),
    "tipografia": ("Aplicar tipografia aos perfis", "Aplica Noto Sans 10, 96 DPI, hinting leve e RGB subpixel no seu perfil do KDE e do GTK, sem sobrescrever preferências que você já definiu. Use depois de atualizar o sistema ou ao abrir um perfil antigo.", "Sincronizar"),
    "hardwareinfo": ("Informações de hardware", "Abre o KInfoCenter: CPU, memória, discos, GPU, rede e dispositivos.", "Info"),
    "services": ("Serviços (init)", "Gerenciador gráfico de serviços: status, iniciar, parar, reiniciar, habilitar ou desabilitar no boot.", "Serviços"),
    "help": ("Ajuda do Clover", "Guia rápido: internet, apps, atualizações, temas, liberdade de init, drivers e instalação.", "Ajuda"),
    "install": ("Instalar o Clover no disco", "Abre o instalador Calamares (ou o instalador simples) para copiar o sistema live para o disco.", "Instalador"),
    "logs": ("Logs da Central Clover", "Mostra as últimas linhas de /var/log/clover/central-clover.log, o histórico de comandos executados.", "Histórico"),
    "about": ("Sobre o Clover", "Informações do sistema (versão, kernel, init, memória, disco e nome do computador), com opção de copiar.", "Sistema"),
    "updates": ("Central de atualizações (Yogurt)", "Mostra todos os pacotes com atualização disponível (nome, versão nova e atual), roda yogurt upgrade, atualiza as listas do APT e abre o Clover Store (Yogurt). O Discover é uma alternativa legada opcional.", "Atualizações"),
    "repositories": ("Repositórios (fontes APT)", "Lista todas as fontes APT (Clover, Devuan, Debian e arquivos personalizados), adiciona um novo arquivo em /etc/apt/sources.list.d, remove repositórios personalizados e atualiza as listas de pacotes.", "Fontes"),
    "backup-center": ("Backups e restauração", "Mostra os backups da pasta pessoal em ~/Clover-Backups, cria um novo backup tar.gz, abre a pasta de backups e restaura o mais recente em um terminal.", "Backups"),
    "network-center": ("Visão de rede", "Mostra nome do computador, interfaces, MAC e endereços IPv4, gateway padrão e Wi-Fi, com botões para Configurações de rede, Bluetooth, Impressoras, Firewall e reiniciar o NetworkManager.", "Visão"),
    "accounts": ("Usuários e grupos", "Lista as contas locais com UID, pasta pessoal, shell e grupos, e abre as configurações de Usuários do KDE para adicionar contas, trocar senhas e imagens.", "Contas"),
    "hardening": ("Segurança e hardening", "Firewall (UFW), estado dos serviços e atalhos de proteção. No Clover Server mostra também os helpers do servidor; no Summit, o foco em estabilidade LTS.", "Segurança"),
    "server": ("Clover Server (helpers)", "Abre o clover-server: status, serviços, SSH, firewall e helpers de homelab da edição Server.", "Servidor"),
    "safety": ("Proteção contra acidentes (APT, rm, dd)", "Mostra as proteções: guarda do APT (sem systemd/snap e sem remover a base), wrapper do rm e funções interativas para sudo/rm/dd/mkfs/chmod/chown. Para executar mesmo assim: CLOVER_ALLOW_DESTRUCTIVE=1 comando.", "Proteção"),
    "enterprise": ("Painel enterprise", "Mostra computador, edição, kernel, tempo ligado, memória, disco, administradores, firewall, SSH, proteções e perfis enterprise instalados. Para empresas, escritórios, servidores e homelabs.", "Enterprise"),
    "enterprise-audit": ("Auditoria enterprise (somente leitura)", "Verifica proteções do APT e do shell, firewall, SSH, fail2ban, atualizações automáticas, backups, suíte de escritório e repositório Clover; mostra OK/TODO e os próximos comandos exatos.", "Auditoria"),
    "enterprise-office": ("Escritório e empresas (estações de trabalho)", "Instala LibreOffice, fontes compatíveis com Word, KeePassXC, HomeBank, PDF Arranger, qpdf, OCRmyPDF, Simple Scan, rsync e Timeshift para escritórios e empresas.", "Escritório"),
    "enterprise-server": ("Perfil servidor (SSH, firewall, hardening)", "Instala os helpers do Clover Server, OpenSSH, UFW, fail2ban, unattended-upgrades, chrony, Borg, tmux e htop, ativa o SSH no boot e aplica o hardening de SSH, kernel e firewall.", "Servidor"),
    "enterprise-homelab": ("Perfil homelab (arquivos, web e backup)", "Instala os helpers do Clover Server, OpenSSH, UFW, Samba, NFS, Avahi, Borg, Glances, tmux e htop, com os serviços ativados no boot para um laboratório em casa.", "Homelab"),
}

# --- Ajuda (clover-help) em pt-BR: tid -> (titulo, texto) ---
HELP_PT = {
    "start": ("Primeiros passos", """Bem-vindo ao Clover GNU/Linux 26.12

O Clover é uma distribuição Linux universal e amigável, baseada no Devuan
Excalibur (Debian 13 Trixie sem systemd). Funciona com SysVinit por padrão e
permite escolher o runit como alternativa no boot.

Onde clicar:
  - Central Clover (ícone na área de trabalho): drivers, firmware, apps,
    temas, configurações do desktop, atualizações, conserto, backup e
    ferramentas.
  - Instalar o Clover (só na ISO live): instala no disco com GRUB BIOS/UEFI.
  - Ajuda do Clover: este guia, sempre disponível offline.
  - Recuperação do Clover: GParted, TestDisk, smartctl, Timeshift e
    diagnóstico.

Tudo pode ser repetido com segurança e a Central sempre mostra o comando
exato antes de rodar. Você pode fechar qualquer janela e continuar.
"""),
    "themes": ("Temas: Clover Breath (padrão) e extras", """Clover Breath é o tema padrão do Clover (baseado no Manjaro Breath)

O Clover Breath é construído sobre o Manjaro Breath
(https://gitlab.manjaro.org/artwork/themes/breath, CC-BY-SA-4.0):
  - Esquemas de cor e estilos Plasma CloverBreath / CloverBreathDark: visual e
    cores originais do Manjaro Breath (os mesmos valores de Breath Light e
    Breath Dark), com o layout Breath e o logo do Clover.
  - Ícones Breeze / Breeze Dark com o logo do Clover nos menus Iniciar
    (Kickoff, Kicker e Dashboard).
  - Decoração de janelas Breeze (a mesma usada pelo Manjaro Breath).
  - Tema GTK Breath / Breath-Dark para apps GTK 2/3 e ferramentas do Clover.
  - Logo do Clover na tela de abertura do Breath; atalhos do Pamac trocados
    pelo KDE Discover.
Só os esquemas de cor, estilos Plasma e temas globais Clover Breath estão
instalados (Clover Breath, Clover Breath Light e Clover Breath Dark), sem
entradas Breath duplicadas no KDE. O papel de parede padrão é o Coast of
Emerald, no GRUB 2, no Plasma, no SDDM e no splash do KDE, com 45 imagens do
Clover e os papéis do Manjaro Breath (Bamboo, Bamboo at Night, North e
Foreland). O pack de papéis do Clover Breath (nos temas CloverBreath) tem
Coast of Emerald, Emerald Coast, Bliss, Lake e Yosemite Valley Daytime/Nighttime,
além dos outros papéis do Clover na grade comum.

A tipografia é alinhada de propósito: Noto Sans 10 no Qt e no GTK, DejaVu
Sans Mono 10 no perfil Clover do Konsole, hinting hintslight/RGB e 96 DPI
em /etc/fonts/conf.d/99-clover-hinting.conf, /etc/gtk-3.0/settings.ini,
/etc/gtk-4.0/settings.ini e kdeglobals.
O clover-typography-sync adiciona só as chaves que faltam no perfil.

Clover Breath (claro e escuro, padrão) e Breeze (claro e escuro) são os dois
visuais. Abra Central Clover > Aparência e clique num tema, ou rode:
  clover-look breath
  clover-look breath-dark
  clover-look breeze
  clover-look breeze-dark
  clover-look light     (igual a breath)
  clover-look dark      (igual a breath-dark)

O clover-look troca na hora o esquema de cores, os ícones Breeze, a decoração
Breeze, o estilo Plasma e o tema GTK. Sem logout e sem reiniciar.

Papéis de parede: 45 papéis de parede do Clover vêm no pacote base (fotos do Unsplash, imagens MIUI 12.5 Stock, imagens do projeto, Coast of Emerald, Noronha, Snowfall, Sugarloaf e Bliss atualizado). O padrão
é o Coast of Emerald, no GRUB 2, no desktop do Plasma, na tela de login do SDDM
(tema Breeze) e no splash do KDE. O pack do Clover Breath (temas CloverBreath)
traz Coast of Emerald, Emerald Coast, Bliss, Lake, Yosemite Valley Daytime e
Yosemite Valley Nighttime. Clique com o botão direito no desktop > Configurar
Desktop > Papel de parede e escolha qualquer imagem do Clover (Clover, Coast
of Emerald, Emerald Coast, Bliss, Lake, Yosemite Valley e outras).

Usar o papel de parede atual do Plasma na tela de login:
  clover-wallpaper-sync
Ele copia o papel de parede para o tema Breeze do SDDM e mantém o logo do
Clover (o novo fundo aparece na próxima tela de login).
"""),
    "settings": ("Configurar tudo", """Um lugar para cada configuração

Abra Central Clover > Configurações. Cada item abre a página certa:
  - Idioma e região
  - Teclado
  - Mouse e touchpad
  - Tela e monitores (kscreen)
  - Cor do monitor e gamma (kgamma)
  - Energia e bateria (powerdevil)
  - Configurações de atualização (kde-config-updates)
  - Bluetooth (bluedevil; ative o Bluetooth antes na Central)
  - Permissões do Flatpak e Firewall (depois de ativar Flatpak/UFW)
  - Som e microfone
  - Configurações de rede (Wi-Fi, cabo, VPN)
  - Usuários e contas
  - Data e hora
  - Acessibilidade (zoom, leitor de tela, teclas de aderência)
  - Aplicativos padrão
  - Estilo do desktop (ícones, cursores, fontes, efeitos)
  - Informações de hardware (KInfoCenter)

Ações de hardware e rede:
  - Impressoras e scanners (CUPS, SANE)
  - Bluetooth (BlueZ + Blueman)
  - Bateria do notebook (TLP)
  - Teste de webcam (Cheese)
  - Firewall simples (UFW)
"""),
    "init": ("Init: SysVinit (runit opcional)", """O Clover usa SysVinit por padrão

Padrão: SysVinit (PID 1 = /sbin/init). Você pode escolher o runit para o
próximo boot, ou voltar ao SysVinit a qualquer momento:

  clover-init status
  clover-init list
  clover-init set sysvinit
  clover-init set runit

O clover-init instala o pacote, grava /etc/clover-init.conf e adiciona o
parâmetro de kernel init=/sbin/runit-init ao GRUB por meio de
/etc/default/grub.d/99-clover-init.cfg.

Se o runit não iniciar, escolha a entrada do GRUB sem esse parâmetro: ela
sempre inicia o SysVinit. O systemd nunca é instalado nem exigido.

Serviços sem systemd:
  /etc/init.d/SERVICO status
  sudo /etc/init.d/SERVICO start|stop|restart
  sudo update-rc.d SERVICO defaults     (habilitar no boot)
  sudo update-rc.d SERVICO remove       (desabilitar no boot)
Ou use Central Clover > Ferramentas > Serviços.
"""),
    "internet": ("Internet e Wi-Fi", """Internet e Wi-Fi

1. Clique no ícone de rede na bandeja do sistema (canto inferior direito).
2. Escolha uma rede Wi-Fi e digite a senha.
3. Rede com cabo: conecte o cabo; o NetworkManager pega um endereço sozinho.

No terminal:
  nmcli device wifi list
  nmcli device wifi connect "NOME" password "SENHA"
  nmcli connection show
  ip a

Wi-Fi Broadcom: Central Clover > Hardware > Wi-Fi Broadcom. Instala
firmware-brcm80211 e broadcom-sta-dkms 6.30.223.271-33 (wl, .deb do Debian 13
com SHA256 verificado), com firmware-b43-installer como alternativa para
placas antigas.

Serviço de rede: /etc/init.d/network-manager (SysVinit).
"""),
    "apps": ("Programas e repositórios", """Instalar programas

Loja de aplicativos: o Clover Store é o Yogurt. Abra o menu de
aplicativos > Clover Store, o ícone Clover Store na área de trabalho ou Central
Clover > Software > Clover Store (Yogurt). Busque, instale, remova e atualize
programas APT, arquivos .deb locais e apps Flatpak. O Yogurt usa o APT
(repositórios do Clover, Devuan e Debian) e mostra o comando exato antes de
rodar. Atualizações: Yogurt > Atualizações ou Central Clover > Sistema >
Central de atualizações (Yogurt). Apps Flatpak: ative Flatpak + Flathub
(Central Clover > Rede > Flatpak + Flathub). O KDE Discover continua como
alternativa legada opcional.

Mais fácil para drivers, firmware e conjuntos de apps: a Central Clover.
No terminal (repositórios do sistema):
  sudo apt update
  sudo apt install NOME_DO_PACOTE
  apt search palavra

Metapacotes do Clover:
  clover-extras   LibreOffice Fresh 26.x, GIMP, Inkscape, Krita, Blender,
                  Kdenlive, OBS Studio e ferramentas de desenvolvimento
  clover-gaming   GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine
  clover-devel    GCC/G++ e Clang/LLD, make, cmake, ninja, gdb, Rust
                  (rustc e cargo), Python 3, Node.js/npm, git, jq, shellcheck
  clover-design   GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio
  clover-multimedia  VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp e
                  plugins do GStreamer
  clover-rescue   ferramentas de recuperação

Editores para programar (repositório do Clover + repositórios oficiais):
  sudo apt install clover-vscode && sudo apt install code     # VS Code
  sudo apt install clover-vscodium && sudo apt install codium  # VSCodium
Os pacotes clover-vscode e clover-vscodium adicionam as fontes APT assinadas
e as chaves (sem snap e sem scripts de instalação da internet). As
atualizações chegam com apt update && apt upgrade.
Na Central Clover > Software use VS Code (clover-vscode) ou VSCodium
(clover-vscodium).

Flatpak (apps universais):
  sudo apt install flatpak
  flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  flatpak install flathub NOME_DO_APP

Work, office and documents (any language/country):
  Central Clover > Software > Work and documents
  Instala LibreOffice, fontes compatíveis com Word, HomeBank, KeePassXC,
  PDF Arranger, qpdf, OCRmyPDF com Tesseract, Simple Scan e Poppler.
Apps fora do Debian (OnlyOffice e Zoom, do Flathub):
  Central Clover > Software > OnlyOffice e Zoom (Flatpak)

Incluídos: Firefox, Dolphin (arquivos), Konsole (terminal), Kate (texto),
Okular (PDF), Ark (zip), calculadora, visualizador de imagens e utilitários
do KDE.
"""),
    "work": ("Trabalho, escritório e documentos", """Trabalho, escritório e documentos

Funciona offline, sem nuvem e com os arquivos no seu computador. Serve para
qualquer país e idioma: o inglês já vem no LibreOffice e o pacote de
português está incluído.

Instale pela Central Clover > Software > Trabalho e documentos, ou:
  sudo apt install libreoffice-writer libreoffice-calc libreoffice-impress \\
    libreoffice-draw libreoffice-gtk3 libreoffice-l10n-pt-br \\
    fonts-crosextra-carlito fonts-crosextra-caladea fonts-liberation \\
    homebank keepassxc pdfarranger qpdf ocrmypdf tesseract-ocr \\
    simple-scan poppler-utils

Escritório (LibreOffice):
  - Writer, Calc, Impress e Draw para textos, planilhas e apresentações.
  - Fontes compatíveis com Word: Carlito, Caladea e Liberation.
  - ONLYOFFICE Desktop Editors (via Flatpak) para arquivos novos do Office.

Contas, senhas e documentos:
  - HomeBank: contas pessoais, contas a pagar e orçamento do mês.
  - KeePassXC: cofre de senhas e chaves (uma senha forte só).
  - PDF Arranger e qpdf: juntar, dividir ou girar PDFs.
  - OCRmyPDF com Tesseract: deixar PDFs digitalizados pesquisáveis.
  - Simple Scan: digitalizar documentos pelo scanner ou pela câmera.

Reuniões e trabalho remoto:
  - Zoom e ONLYOFFICE: Central Clover > Software > OnlyOffice e Zoom (Flatpak).
  - Imprimir e digitalizar: Central Clover > Rede > Impressoras.

Atualizações: mantenha o sistema em dia em Central Clover > Sistema >
Atualizar o sistema ou na Central de atualizações (Yogurt).
O KDE Discover continua como alternativa legada opcional.
"""),
    "update": ("Atualizar o sistema e o kernel", """Atualizar o sistema e o kernel

Segurança e correções:
  sudo apt update
  sudo apt upgrade
  sudo apt autoremove --purge

Ou Central Clover > Sistema > Atualizar o sistema, ou Central de
atualizações (Yogurt), ou:
  clover-update
  yogurt updates      (lista os pacotes com atualização disponível)
  yogurt upgrade      (atualiza tudo pelo Yogurt: APT e Flatpak)
O KDE Discover continua como alternativa legada opcional.

O repositório assinado do Clover já vem configurado:
  /etc/apt/sources.list.d/clover.list
  /usr/share/keyrings/clover-archive-keyring.gpg

Kernel mais novo (backports do Excalibur, opcional):
  sudo apt update
  sudo apt -t excalibur-backports install linux-image-amd64 linux-headers-amd64
  sudo update-grub

Os backports têm prioridade 100: nada dos backports instala sem você pedir.
O kernel LTS 6.12 continua no GRUB. Reinicie depois de atualizar o kernel.
"""),
    "migrar": ("Atualizar sem reinstalar (migração)", """Atualizar e sincronizar sem reinstalar

Para levar uma instalação existente à versão atual sem apagar arquivos nem
reinstalar o sistema:
  sudo clover-migrate            atualiza e sincroniza
  clover-migrate --check         versão atual e estado do repositório
  clover-migrate --dry-run       mostra os comandos, sem executar
  sudo clover-migrate --rollback restaura /etc do último backup

O que o clover-migrate faz:
  1. Salva /etc em /var/backups/clover (últimos 3 backups).
  2. Garante o repositório assinado (clover-archive-keyring e clover-repo).
  3. Roda apt-get update e apt-get full-upgrade.
  4. Reativa elogind e dbus no boot, se existirem.
  5. Aplica as versões novas dos arquivos de identidade (*.dpkg-dist).
  6. Sincroniza o papel de parede do Plasma com a tela de login (SDDM).
  7. Aplica tipografia, perfil do Konsole, pastas XDG e ícones aos usuários
     existentes, sem sobrescrever preferências.
  8. Confere a versão e avisa se houver um kernel novo esperando reinício.

Ele também aparece em Central Clover > Sistema > Atualizar e sincronizar
(sem reinstalar) e no menu Iniciar.

Se a tela de login ficar com outro fundo depois de trocar o papel de parede:
  clover-wallpaper-sync
"""),
    "hardware": ("Drivers, firmware, jogos e zram", """Drivers, firmware, jogos e zram

  - NVIDIA: Central Clover > Hardware > Drivers NVIDIA (nvidia-driver,
    nvidia-settings, nvidia-vulkan-icd, firmware-nvidia-gsp).
  - Wi-Fi Broadcom: firmware-brcm80211 + broadcom-sta-dkms 6.30.223.271-33.
  - Firmware extra: Central Clover > Hardware > Firmware extra.
  - Pilha gráfica: Mesa e drivers Vulkan para Intel, AMD e NVIDIA.
  - Impressoras, Bluetooth, scanner, webcam, bateria: Hardware/Rede.
  - Jogos: Central Clover > Software > Kit de jogos (clover-gaming) e
    Steam/Lutris (Flatpak). Use: gamemoderun %command% e MANGOHUD=1.
  - Pouca RAM: o zram já vem pronto (75% da RAM, lz4 com fallback zstd).

No terminal:
  /etc/init.d/zramswap status
  free -h
  lspci -k
  lsusb
"""),
    "enterprise": ("Empresas, servidores e homelabs", """Clover para empresas, escritórios, servidores e homelabs

Uma central para trabalho sério e para diversão:
  clover-enterprise                painel (computador, disco, memória, proteções)
  clover-enterprise audit          checklist somente leitura (OK / TODO)
  clover-enterprise list           perfis e pacotes
  clover-enterprise plan office    comandos exatos, não altera nada
  sudo clover-enterprise apply office
  sudo clover-enterprise apply server
  sudo clover-enterprise apply homelab

Perfis:
  office    LibreOffice, fontes compatíveis com Word, KeePassXC, HomeBank,
            PDF Arranger, qpdf, OCRmyPDF, Simple Scan, rsync e Timeshift.
  server    Helpers do Clover Server, OpenSSH, firewall UFW, fail2ban,
            unattended-upgrades, chrony, Borg, tmux, htop, login root do SSH
            desativado, hardening de kernel/rede e firewall ativado.
  homelab   OpenSSH, UFW, Samba, NFS, Avahi, Borg, Glances, tmux e htop,
            com os serviços ativados no boot.

O Clover Server (clover-server) também gerencia serviços, SSH, firewall,
usuários, compartilhamentos Samba e apps de homelab. Todos os comandos usam
SysVinit (update-rc.d e /etc/init.d), nunca systemctl. Use --dry-run para ver
cada comando antes. Abra Central Clover > Empresas e servidores para as mais
das mesmas ações com um clique.

Proteções contra acidentes:
  - A guarda do APT bloqueia systemd, snap e a remoção dos pacotes da base.
  - rm, dd, mkfs, wipefs, fdisk, parted, chmod e chown são verificados antes
    de rodar; rm -rf /, rm -rf /etc, dd of=/dev/sda e chmod -R 777 / são
    bloqueados, inclusive via sudo.
  - Veja o estado com: clover-safety status
  - Para executar mesmo assim: CLOVER_ALLOW_DESTRUCTIVE=1 comando
    e no APT: CLOVER_ALLOW_BREAK=1 apt ...
"""),
    "install": ("Instalar no disco e criar o pendrive", """Instalar o Clover no disco

1. Clique em Instalar o Clover na área de trabalho (abre o Calamares).
2. Escolha o disco (AVISO: o disco inteiro é apagado).
3. O instalador cria uma partição EFI (512 MB, FAT32) e uma partição raiz
   (ext4), copia o sistema, grava o fstab, instala o GRUB para UEFI e/ou
   BIOS, remove sobras do modo live e pede usuário e senha.
4. Digite a senha que quiser: sem tamanho mínimo, sem tamanho máximo e sem
   teste de dicionário ou força.

Gravar a ISO num pendrive:
  lsblk                      # confira o nome do pendrive (ex.: sdb)
  sudo dd if=clover-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync

A ISO inicia em BIOS e em UEFI.
"""),
    "shortcuts": ("Atalhos e dicas do dia a dia", """Atalhos e dicas do dia a dia

  - Meta (tecla Windows) abre o menu de aplicativos.
  - Painel inferior: menu à esquerda, apps fixados, gerenciador de tarefas,
    bandeja do sistema (rede, som, notificações, área de transferência,
    dispositivos) e relógio.
  - Botão direito no desktop > Configurar Desktop: trocar o papel de parede.
  - Na Central, abra uma ação para ver o comando exato antes de rodar.
    "Copiar comando" copia para você.
  - Ajuda com um comando:
      man COMANDO       ou       COMANDO --help
      df -h                      # espaço livre em disco
      free -h                    # memória e swap
      clover-doctor --text       # diagnóstico do sistema
      clover-init status         # sistema de boot
"""),
}
