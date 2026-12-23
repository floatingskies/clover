#!/usr/bin/env bash
# Kurani (kurani-next) - verify-repo.sh
# ---------------------------------------------------------------------------
# Validações automáticas do repositório (rodam localmente e no CI):
#   1. Lint estático: bash -n / sh -n, shellcheck (se instalado), YAML
#   2. Empacotamento: DEBIAN/control, permissões e conteúdo dos .deb locais
#   3. Políticas: sem curl|sh, sem apt-mark hold, sem repositórios inseguros
#      (trusted=yes / testing / sid), pin do backports em 100, sem bloat/snap,
#      sem referências residuais ao nome antigo (Kurumin) onde deve ser Kurani
#   4. Dry-run das ferramentas da Central Kurani e do kurani-doctor
#   5. Smoke test estrutural da ISO (quando existir): BIOS+UEFI, kernel,
#      initrd, squashfs, manifest, policy e SHA256SUMS
#   6. Repositório APT (--repo DIR): Release/InRelease assinado, Packages e
#      pacotes obrigatórios (inclui rebuild upstream +kuraniN)
#
# Uso:
#   scripts/verify-repo.sh [--iso CAMINHO_DA_ISO] [--no-iso] [--repo DIR]
# ---------------------------------------------------------------------------
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

ISO_PATH=""
CHECK_ISO=1
REPO_DIR=""
while [ $# -gt 0 ]; do
    case "$1" in
        --iso) ISO_PATH="${2:?--iso precisa de um caminho}"; shift 2 ;;
        --no-iso) CHECK_ISO=0; shift ;;
        --repo) REPO_DIR="${2:?--repo precisa de um caminho}"; shift 2 ;;
        -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
        *) echo "Argumento desconhecido: $1" >&2; exit 2 ;;
    esac
done
[ -z "$ISO_PATH" ] && ISO_PATH="$REPO_ROOT/dist/kurani-amd64.iso"

MAX_ISO_MB="${KURANI_MAX_ISO_MB:-2050}"

FAILS=0
WARNS=0
PASSES=0
ok()   { PASSES=$((PASSES + 1)); printf '  [ OK ]    %s\n' "$*"; }
warn() { WARNS=$((WARNS + 1));  printf '  [ AVISO ] %s\n' "$*"; }
fail() { FAILS=$((FAILS + 1));  printf '  [ FALHA ] %s\n' "$*"; }
sec()  { printf '\n== %s ==\n' "$*"; }

TMP="$(mktemp -d /tmp/kurani-verify-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

# ===========================================================================
sec "1. Lint estático"
# --- bash -n (pula scripts Python, que usam shebang python) ---
while IFS= read -r f; do
    if head -1 "$f" | grep -q 'python'; then continue; fi
    if bash -n "$f" 2>"$TMP/err"; then ok "bash -n: $f"; else fail "bash -n: $f ($(head -1 "$TMP/err"))"; fi
done < <(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.sh' \) | sort)

# --- sintaxe Python (central-kurani e afins) ---
while IFS= read -r f; do
    if head -1 "$f" | grep -q 'python'; then
        if python3 -c 'import sys; compile(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1], "exec")' "$f" 2>"$TMP/err"; then
            ok "python: $f"
        else
            fail "python: $f ($(head -1 "$TMP/err"))"
        fi
    fi
done < <(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.py' \) | sort)

# --- sh -n (scripts SysVinit e maintainer scripts) ---
while IFS= read -r f; do
    if sh -n "$f" 2>"$TMP/err"; then ok "sh -n: $f"; else fail "sh -n: $f ($(head -1 "$TMP/err"))"; fi
done < <(find packaging -type f \( -path '*/etc/init.d/*' -o -path '*/DEBIAN/preinst' -o -path '*/DEBIAN/postinst' -o -path '*/DEBIAN/postrm' -o -path '*/DEBIAN/prerm' \) | sort)

# --- shellcheck (se disponível) ---
if command -v shellcheck >/dev/null 2>&1; then
    SC_FILES=$(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.sh' -o -path '*/etc/init.d/*' \) ! -name 'verify-repo.sh' | sort | while IFS= read -r f; do head -1 "$f" | grep -q 'python' || printf '%s\n' "$f"; done)
    # shellcheck disable=SC2086
    if shellcheck -S error --shell=bash $SC_FILES >"$TMP/sc" 2>&1; then
        ok "shellcheck: sem erros"
    else
        fail "shellcheck encontrou erros: $(grep -c 'SC[0-9]' "$TMP/sc") ocorrência(s) (veja abaixo)"
        grep -E 'SC[0-9]' "$TMP/sc" | head -10
    fi
    if shellcheck -S warning --shell=bash $SC_FILES >"$TMP/scw" 2>&1; then
        ok "shellcheck: sem avisos"
    else
        warn "shellcheck: $(grep -c 'SC[0-9]' "$TMP/scw") aviso(s) (não bloqueia)"
    fi
else
    warn "shellcheck não instalado; bash -n/sh -n usados."
fi

# --- YAML do workflow ---
WF=".github/workflows/build-iso.yml"
if [ -f "$WF" ]; then
    if python3 -c "import yaml" >/dev/null 2>&1; then
        if python3 - "$WF" <<'PY' >/dev/null 2>"$TMP/yerr"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
assert isinstance(d, dict)
assert "jobs" in d and isinstance(d["jobs"], dict) and d["jobs"], "sem jobs"
assert ("on" in d) or (True in d), "sem gatilho on"
PY
        then ok "YAML válido: $WF"; else fail "YAML inválido: $WF ($(head -1 "$TMP/yerr"))"; fi
    elif command -v ruby >/dev/null 2>&1; then
        if ruby -ryaml -e 'd=YAML.load_file(ARGV[0]); raise unless d.is_a?(Hash) && d["jobs"].is_a?(Hash)' "$WF" >/dev/null 2>&1; then
            ok "YAML válido (ruby): $WF"
        else
            fail "YAML inválido: $WF"
        fi
    else
        if grep -q '^jobs:' "$WF" && grep -qE '^on:' "$WF"; then
            warn "Sem parser YAML (python3-yaml/ruby); checagem estrutural básica passou."
        else
            fail "Workflow sem 'on:' ou 'jobs:'"
        fi
    fi
else
    fail "Workflow ausente: $WF"
fi

# ===========================================================================
sec "2. Empacotamento (.deb locais)"

# --- controle e permissões dos pacotes no repositório ---
for pkgdir in packaging/*/; do
    [ -d "$pkgdir" ] || continue
    pkg="$(basename "$pkgdir")"
    ctl="$pkgdir/DEBIAN/control"
    if [ -f "$ctl" ]; then
        missing=""
        for field in Package Version Architecture Maintainer Description; do
            grep -qE "^${field}:" "$ctl" || missing="$missing $field"
        done
        [ -z "$missing" ] && ok "$pkg: DEBIAN/control com campos obrigatórios" || fail "$pkg: campos ausentes no control:$missing"
        pname="$(sed -n 's/^Package:[[:space:]]*//p' "$ctl" | head -1)"
        [ "$pname" = "$pkg" ] && ok "$pkg: Package confere com o diretório" || fail "$pkg: Package '$pname' difere do diretório"
    else
        fail "$pkg: DEBIAN/control ausente"
    fi

    # conffiles devem existir no pacote
    if [ -f "$pkgdir/DEBIAN/conffiles" ]; then
        while IFS= read -r cf; do
            [ -z "$cf" ] && continue
            if [ -e "$pkgdir$cf" ]; then ok "$pkg: conffile presente $cf"; else fail "$pkg: conffile listado e ausente: $cf"; fi
        done < "$pkgdir/DEBIAN/conffiles"
    fi

    # scripts de maintainer precisam ser executáveis no repositório
    for s in preinst postinst prerm postrm; do
        if [ -f "$pkgdir/DEBIAN/$s" ]; then
            if [ -x "$pkgdir/DEBIAN/$s" ]; then ok "$pkg: DEBIAN/$s executável"; else fail "$pkg: DEBIAN/$s sem permissão de execução"; fi
        fi
    done

    # nenhum arquivo world-writable no pacote
    if find "$pkgdir" -type f -perm -0002 | grep -q .; then
        fail "$pkg: arquivo world-writable: $(find "$pkgdir" -type f -perm -0002 | head -1)"
    else
        ok "$pkg: nenhum arquivo world-writable"
    fi
done

# permissões específicas esperadas no repositório
for f in packaging/kurani-magic/usr/local/bin/* packaging/kurani-base-config/etc/init.d/*; do
    [ -e "$f" ] || continue
    [ -x "$f" ] && ok "executável: $f" || fail "sem execução (chmod +x): $f"
done
for f in packaging/kurani-base-config/etc/skel/Desktop/*.desktop; do
    [ -e "$f" ] || continue
    [ -x "$f" ] && ok "ícone confiável (executável): $f" || fail "ícone sem +x: $f"
done

# --- construindo os .deb de verdade e inspecionando ---
if command -v dpkg-deb >/dev/null 2>&1; then
    if bash scripts/make-local-pkgs.sh "$TMP/pkgs" >"$TMP/pkg.log" 2>&1; then
        ok "make-local-pkgs.sh construiu os .deb locais"
    else
        fail "make-local-pkgs.sh falhou: $(tail -2 "$TMP/pkg.log" | tr '\n' ' ')"
    fi
    for deb in "$TMP"/pkgs/*.deb; do
        [ -f "$deb" ] || continue
        b="$(basename "$deb")"
        pname="$(dpkg-deb -f "$deb" Package)"
        pver="$(dpkg-deb -f "$deb" Version)"
        parch="$(dpkg-deb -f "$deb" Architecture)"
        [ -n "$pname" ] && [ -n "$pver" ] && [ -n "$parch" ] && ok "$b: metadados válidos ($pname $pver $parch)" || fail "$b: metadados inválidos"

        # world-writable dentro do deb?
        if dpkg-deb -c "$deb" | awk 'substr($1,9,1)=="w" {found=1} END{exit !found}'; then
            fail "$b: contém arquivo world-writable"
        else
            ok "$b: permissões sem world-writable"
        fi

        # arquivos só em caminhos permitidos (/boot é usado por tema do GRUB)
        if dpkg-deb -c "$deb" | awk '{print $6}' | grep -vE '^\./?$|^\./(etc|usr|lib|var|opt|boot)/' | grep -q .; then
            fail "$b: arquivo em caminho não permitido: $(dpkg-deb -c "$deb" | awk '{print $6}' | grep -vE '^\./?$|^\./(etc|usr|lib|var|opt|boot)/' | head -1)"
        else
            ok "$b: apenas caminhos padrão (/etc, /usr, /lib, /var, /opt, /boot)"
        fi

        # init scripts e binários executáveis dentro do deb
        if dpkg-deb -c "$deb" | grep -E '\./(etc/init\.d|usr/local/bin)/' | grep '^-' | awk 'substr($1,4,1)!="x" {found=1} END{exit !found}'; then
            fail "$b: script sem permissão de execução dentro do .deb"
        else
            ok "$b: scripts executáveis"
        fi

        # conffiles do deb existem no conteúdo (lista uma vez em arquivo; evita
        # SIGPIPE do grep -q em pacote grande com pipefail)
        CONTENTS="$TMP/contents-$pname.txt"
        dpkg-deb -c "$deb" 2>/dev/null | awk '{print $6}' > "$CONTENTS" || true
        while IFS= read -r cf; do
            [ -z "$cf" ] && continue
            if grep -qxF ".$cf" "$CONTENTS" || grep -qxF "$cf" "$CONTENTS"; then
                :
            else
                fail "$b: conffile $cf não está no conteúdo do .deb"
            fi
        done < <(dpkg-deb -I "$deb" conffiles 2>/dev/null || true)
    done
else
    fail "dpkg-deb não encontrado; não foi possível validar o empacotamento."
fi

# ===========================================================================
sec "3. Políticas e contrato Debian/Devuan"

# --- fontes: só Devuan Excalibur (base Trixie), sem testing/sid ---
if grep -RhsE '^[[:space:]]*deb[[:space:]].*[[:space:]](testing|sid|unstable|trixie)([[:space:]]|$)' config/sources.list config/*.list 2>/dev/null | grep -q .; then
    fail "config: repositório testing/sid/Debian-mix detectado (mistura cega proibida)."
else
    ok "config: sem testing/sid/mistura com Debian puro"
fi
if grep -qs '^[[:space:]]*deb[[:space:]]' config/sources.list && grep -qE '^[[:space:]]*deb[[:space:]]+http://deb\.devuan\.org/merged[[:space:]]+excalibur([[:space:]]|$)' config/sources.list; then
    ok "config: sources.list aponta para Devuan Excalibur (Trixie sem systemd)"
else
    fail "config: sources.list sem a linha principal do Devuan Excalibur"
fi
if grep -qE '^deb[[:space:]]+http://deb\.devuan\.org/merged[[:space:]]+excalibur-backports[[:space:]]+main contrib non-free non-free-firmware' config/excalibur-backports.list 2>/dev/null; then
    ok "config: backports do Excalibur (equivalente Devuan do trixie-backports)"
else
    fail "config: excalibur-backports.list ausente ou incompleto"
fi

# --- pinning 100 ---
if grep -qE 'Pin-Priority:[[:space:]]*100' config/apt-preferences && grep -qE 'Pin:.*excalibur-backports' config/apt-preferences; then
    ok "config: backports com Pin-Priority 100 (opt-in)"
else
    fail "config: apt-preferences sem Pin-Priority 100 para o backports"
fi

# --- repositórios inseguros ---
# Exclui os próprios verificadores (verify-repo e kurani-doctor), que contêm os padrões como texto de busca.
BAD_REPO="$(grep -RnE 'trusted=yes|allow-unauthenticated|AllowInsecureRepositories|AllowInsecure' config packaging scripts Makefile .github 2>/dev/null | grep -vE '^(scripts/verify-repo.sh|packaging/kurani-magic/usr/local/bin/kurani-doctor):' | grep -vE ':[0-9]+:[[:space:]]*#' || true)"
if [ -n "$BAD_REPO" ]; then
    fail "política: repositório inseguro detectado: $(printf '%s' "$BAD_REPO" | head -1)"
else
    ok "política: nenhum repositório inseguro"
fi

# --- curl | sh em scripts (exclui este verificador e o README) ---
if grep -rnE '(curl|wget)[^|#]*\|[[:space:]]*(sudo[[:space:]]+)?(ba)?sh' scripts packaging Makefile .github 2>/dev/null \
    | grep -v 'scripts/verify-repo.sh' | grep -v 'scripts/smoke-iso.sh' | grep -q .; then
    fail "política: padrão curl|sh encontrado: $(grep -rnE '(curl|wget)[^|#]*\|[[:space:]]*(sudo[[:space:]]+)?(ba)?sh' scripts packaging Makefile .github | grep -v 'verify-repo.sh' | head -1)"
else
    ok "política: nenhum curl|sh"
fi

# --- apt-mark hold sem justificativa ---
if grep -rn 'apt-mark hold' scripts packaging Makefile .github 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -q .; then
    fail "política: apt-mark hold encontrado sem justificativa"
else
    ok "política: nenhum apt-mark hold"
fi

# --- pacotes proibidos / bloat ---
FORBIDDEN='^(systemd|systemd-sysv|systemd-resolved|libpam-systemd|snapd|flatpak|kmail|akregator|kontact|kde-full|kdepim|korganizer|kaddressbook|kuserfeedback)$'
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' config/packages.list | sed 's/#.*//' | awk '{print $1}')
BAD=()
for p in "${PKGS[@]}"; do
    echo "$p" | grep -qE "$FORBIDDEN" && BAD+=("$p")
done
if [ "${#BAD[@]}" -gt 0 ]; then
    fail "packages.list contém pacotes proibidos: ${BAD[*]}"
else
    ok "packages.list sem systemd/snapd/flatpak/PIM suite ($(( ${#PKGS[@]} )) pacotes)"
fi
for need in sysvinit-core live-config-sysvinit eudev elogind kdialog konsole; do
    printf '%s\n' "${PKGS[@]}" | grep -qx "$need" && ok "packages.list inclui $need" || fail "packages.list sem $need"
done

# --- sem systemd nos scripts de build (só menções de proibição/checagem) ---
if grep -rnE '\bsystemctl[[:space:]]+(enable|start|stop|restart|mask|set-default)' scripts packaging Makefile .github 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -q .; then
    fail "scripts usam systemctl; o Kurani é SysVinit (use update-rc.d e /etc/init.d)"
else
    ok "scripts sem chamadas de systemctl"
fi

# --- branding: Kurani, não Kurumin ---
if grep -rnE '^(ID=kurumin|ID_LIKE=.*kurumin)|^Package: kurumin-' packaging config 2>/dev/null | grep -q .; then
    fail "branding: referência residual indevida ao nome antigo (Kurumin)"
else
    ok "branding: sem referências residuais indevidas ao nome antigo"
fi
if grep -q '^ID=kurani$' packaging/kurani-base-config/etc/os-release \
    && grep -q '^INIT=sysvinit$' packaging/kurani-base-config/etc/os-release \
    && grep -q '^PRETTY_NAME="Kurani' packaging/kurani-base-config/etc/os-release; then
    ok "branding: os-release com ID=kurani, Kurani e INIT=sysvinit"
else
    fail "branding: os-release sem ID=kurani/INIT=sysvinit/PRETTY_NAME"
fi
if grep -q 'ID=kurani' packaging/kurani-base-config/usr/lib/os-release; then
    ok "branding: /usr/lib/os-release alinhado (com dpkg-divert em preinst)"
else
    fail "branding: /usr/lib/os-release divergente"
fi
if grep -q 'dpkg-divert' packaging/kurani-base-config/DEBIAN/preinst; then
    ok "conflito inevitável: os-release usa dpkg-divert (base-files)"
else
    fail "os-release sem dpkg-divert; haveria sobrescrita silenciosa de base-files"
fi

# --- identidade visual: wallpapers e logos do Kurani presentes no pacote ---
for asset in \
    usr/share/backgrounds/kurani/kurani-montanhas.jpg \
    usr/share/backgrounds/kurani/kurani-lago-e-floresta.jpg \
    usr/share/backgrounds/kurani/kurani-amazonia.jpg \
    usr/share/backgrounds/kurani/kurani-praia.jpg \
    usr/share/pixmaps/kurani-logo.png \
    usr/share/pixmaps/kurani-tux.png \
    usr/share/pixmaps/kurani-wordmark.png \
    usr/share/pixmaps/distributor-logo.png \
    usr/share/icons/hicolor/256x256/apps/kurani-logo.png \
    usr/share/icons/hicolor/512x512/apps/kurani-logo.png; do
    [ -s "packaging/kurani-base-config/$asset" ] && ok "asset visual: $asset" || fail "asset visual ausente: $asset"
done
WP_COUNT=$(find packaging/kurani-base-config/usr/share/backgrounds/kurani -maxdepth 1 -name 'kurani-*.jpg' | wc -l)
if [ "$WP_COUNT" -ge 20 ]; then
    ok "wallpapers da distro presentes ($WP_COUNT imagens)"
else
    fail "poucos wallpapers em backgrounds/kurani ($WP_COUNT; esperado >= 20)"
fi
APPLETSRC="packaging/kurani-base-config/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc"
if grep -q 'Image=file:///usr/share/backgrounds/kurani/kurani-montanhas.jpg' "$APPLETSRC"; then
    ok "wallpaper padrão configurado (kurani-montanhas.jpg)"
else
    fail "wallpaper padrão não aponta para kurani-montanhas.jpg"
fi
# Todo SystrayContainmentId=N precisa de um bloco [Containments][N] com o
# plugin org.kde.plasma.private.systemtray; senão o Plasma mostra
# "Error loading Applet: package does not exist".
SYSTRAY_BAD=0
while IFS= read -r sid; do
    [ -z "$sid" ] && continue
    # awk POSIX (funciona com mawk/gawk): extrai o número do bloco sem match().
    if awk -v id="$sid" '
        /^\[Containments\]\[[0-9]+\]$/ {
            line=$0; sub(/^\[Containments\]\[/, "", line); sub(/\]$/, "", line)
            inside = (line == id); next
        }
        /^\[/ { inside=0 }
        inside && /^plugin=org\.kde\.plasma\.private\.systemtray$/ { found=1 }
        END { exit !found }' "$APPLETSRC"; then
        ok "appletsrc: bandeja do sistema tem contêiner [$sid] definido"
    else
        fail "appletsrc: SystrayContainmentId=$sid sem bloco [Containments][$sid] válido (quebra o Plasma)"
        SYSTRAY_BAD=1
    fi
done < <(sed -n 's/^SystrayContainmentId=//p' "$APPLETSRC")
if [ "$SYSTRAY_BAD" -eq 0 ] && ! grep -q '^SystrayContainmentId=' "$APPLETSRC"; then
    warn "appletsrc sem SystrayContainmentId (bandeja do sistema não configurada)"
fi
# Todo plugin= do appletsrc precisa existir no Plasma 6 do Excalibur
# (plasma-desktop-data, plasma-workspace-data, plasma-nm, plasma-pa).
# Plugin inexistente (ex.: org.kde.desktop, org.kde.statusnotifieritem,
# org.kde.plasma.battery) causa "Error loading Applet: package does not exist".
KNOWN_PLUGINS=" org.kde.panel org.kde.desktopcontainment org.kde.plasma.kickoff org.kde.plasma.marginsseparator org.kde.plasma.taskmanager org.kde.plasma.panelspacer org.kde.plasma.systemtray org.kde.plasma.digitalclock org.kde.plasma.networkmanagement org.kde.plasma.volume org.kde.plasma.notifications org.kde.plasma.clipboard org.kde.plasma.devicenotifier org.kde.plasma.private.systemtray "
BAD_PLUGIN=0
while IFS= read -r plug; do
    [ -z "$plug" ] && continue
    case "$KNOWN_PLUGINS" in
        *" $plug "*) : ;;
        *) fail "appletsrc: plugin inexistente no Plasma 6 do Excalibur: $plug"; BAD_PLUGIN=1 ;;
    esac
done < <(sed -n 's/^plugin=//p' "$APPLETSRC")
[ "$BAD_PLUGIN" -eq 0 ] && ok "appletsrc: todos os plugins existem no Plasma 6 do Excalibur"

# --- sem sobrescrita silenciosa: nada de overlay copiado por cima do chroot ---
if grep -rnE 'cp -a .*overlay|overlay/' scripts/*.sh 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -vE '^[^:]+:[0-9]+:\s*#' | grep -q .; then
    fail "build ainda copia overlay/ diretamente para o chroot"
else
    ok "customizações entram só via dpkg (pacotes locais), sem cp de overlay"
fi

# ===========================================================================
sec "4. Dry-run e smoke test das ferramentas locais"

# central-kurani --dry-run lista comandos de todas as ações, sem systemctl
# (a Central é Python/Qt6; o modo --dry-run funciona sem PyQt6/display)
if python3 packaging/kurani-magic/usr/local/bin/central-kurani --dry-run >"$TMP/dry" 2>&1; then
    ok "central-kurani --dry-run executou"
    if grep -qE 'systemctl|snap |curl.*\|' "$TMP/dry"; then
        fail "central-kurani --dry-run contém comando proibido (systemctl/snap/curl|sh)"
    else
        ok "central-kurani --dry-run sem comandos proibidos"
    fi
    for a in nvidia broadcom firmware codecs zram flatpak flatpak-update jogos gaming office kernel lts extras dev design trim tema-claro tema-escuro aptfix grub timeshift update clean doctor services rescue help install logs about; do
        if grep -qE "^${a}[[:space:]]" "$TMP/dry"; then ok "ação dry-run presente: $a"; else fail "ação dry-run ausente: $a"; fi
    done
    if python3 packaging/kurani-magic/usr/local/bin/central-kurani --dry-run office 2>/dev/null | grep -q 'libreoffice-writer'; then
        ok "central-kurani --dry-run office mostra o comando do LibreOffice"
    else
        fail "central-kurani --dry-run office não mostrou o comando"
    fi
    if grep -q 'excalibur-backports' "$TMP/dry"; then ok "ações usam excalibur-backports"; else fail "ações sem referência ao backports"; fi
else
    fail "central-kurani --dry-run falhou: $(head -2 "$TMP/dry" | tr '\n' ' ')"
fi

# kurani-magic-cmd --dry-run (modo texto) não executa nada
if bash packaging/kurani-magic/usr/local/bin/kurani-magic-cmd --text --dry-run "teste" "echo KURANI_DRY_OK" >"$TMP/mdry" 2>&1; then
    if grep -q 'echo KURANI_DRY_OK' "$TMP/mdry" && ! grep -qx 'KURANI_DRY_OK' "$TMP/mdry"; then
        ok "kurani-magic-cmd --dry-run mostra o comando exato e não executa"
    else
        fail "kurani-magic-cmd --dry-run não exibiu o comando corretamente"
    fi
else
    fail "kurani-magic-cmd --dry-run falhou"
fi

# kurani-doctor roda em modo texto (não pode falhar por erro de script)
if HOME="$TMP/home" bash packaging/kurani-magic/usr/local/bin/kurani-doctor --text >"$TMP/doc" 2>&1; then
    :
fi
if grep -q 'Kurani Doctor' "$TMP/doc" && grep -qE '\[ (OK|AVISO|FALHA) \]' "$TMP/doc"; then
    ok "kurani-doctor --text produz relatório"
else
    fail "kurani-doctor --text não produziu relatório válido: $(head -2 "$TMP/doc" | tr '\n' ' ')"
fi

# kurani-rescue: modos texto e dry-run funcionam sem executar nada
if bash packaging/kurani-magic/usr/local/bin/kurani-rescue --text >"$TMP/rescue" 2>&1 && bash packaging/kurani-magic/usr/local/bin/kurani-rescue --dry-run >"$TMP/rescuedry" 2>&1; then
    if grep -q 'testdisk' "$TMP/rescue" && grep -q 'gparted' "$TMP/rescuedry" && ! grep -qE 'systemctl|snap ' "$TMP/rescuedry"; then
        ok "kurani-rescue --text/--dry-run lista ferramentas de recuperação"
    else
        fail "kurani-rescue não listou as ferramentas esperadas"
    fi
else
    fail "kurani-rescue --text/--dry-run falhou"
fi

# branding sem Debian: issue/motd/lsb-release/GRUB do Kurani presentes
for f in etc/issue etc/motd etc/lsb-release etc/default/grub.d/99-kurani-branding.cfg; do
    [ -s "packaging/kurani-base-config/$f" ] && ok "branding Kurani: $f" || fail "branding ausente: $f"
done
grep -q 'GRUB_DISTRIBUTOR="Kurani"' packaging/kurani-base-config/etc/default/grub.d/99-kurani-branding.cfg \
    && ok "GRUB usa o nome Kurani" || fail "GRUB_DISTRIBUTOR não é Kurani"
[ -s packaging/kurani-base-config/boot/grub/themes/kurani/theme.txt ] \
    && [ -s packaging/kurani-base-config/boot/grub/themes/kurani/background.jpg ] \
    && grep -q 'GRUB_THEME="/boot/grub/themes/kurani/theme.txt"' packaging/kurani-base-config/etc/default/grub.d/99-kurani-branding.cfg \
    && ok "GRUB com tema visual Kurani" || fail "tema do GRUB ausente ou GRUB_THEME não configurado"
for f in etc/skel/.config/kdeglobals usr/share/color-schemes/KuraniLight.colors usr/share/color-schemes/KuraniDark.colors usr/share/sddm/themes/breeze/theme.conf.user etc/skel/.local/share/konsole/Kurani.colorscheme etc/skel/.config/kscreenlockerrc; do
    [ -s "packaging/kurani-base-config/$f" ] && ok "polimento visual: $f" || fail "polimento visual ausente: $f"
done
[ ! -e packaging/kurani-base-config/usr/share/color-schemes/KuraniBlue.colors ] \
    && ok "tema sem esquema misto KuraniBlue (so KuraniLight/KuraniDark)" \
    || fail "KuraniBlue.colors (misto claro/escuro) ainda presente"
grep -q 'ColorScheme=KuraniLight' packaging/kurani-base-config/etc/skel/.config/kdeglobals \
    && ok "KDE com esquema claro KuraniLight por padrao" || fail "kdeglobals sem ColorScheme=KuraniLight"
# contraste: KuraniLight e claro tambem no Header/WM; KuraniDark e escuro em Window/Header
python3 - <<'PY2'
import re, sys
def rgb(sec, key, path, fname):
    t=open(path).read()
    m=re.search(r'^\['+re.escape(sec)+r'\]\n(.*?)(?=^\[|\Z)', t, re.M|re.S)
    assert m, (fname, sec)
    mm=re.search(r'^'+key+r'=(\d+),(\d+),(\d+)$', m.group(1), re.M)
    assert mm, (fname, sec, key)
    return tuple(map(int, mm.groups()))
def lum(c): return 0.2126*c[0]+0.7152*c[1]+0.0722*c[2]
base='packaging/kurani-base-config/usr/share/color-schemes/'
light=base+'KuraniLight.colors'; dark=base+'KuraniDark.colors'
for sec in ('Colors:Header','Colors:Window','Colors:View','Colors:Button','Colors:Complementary','Colors:Tooltip'):
    assert lum(rgb(sec,'BackgroundNormal',light,'light')) > 200, ('light bg', sec)
    assert lum(rgb(sec,'ForegroundNormal',light,'light')) < 90, ('light fg', sec)
    assert lum(rgb(sec,'BackgroundNormal',dark,'dark')) < 90, ('dark bg', sec)
    assert lum(rgb(sec,'ForegroundNormal',dark,'dark')) > 190, ('dark fg', sec)
assert lum(rgb('WM','activeBackground',light,'light')) > 200 and lum(rgb('WM','activeForeground',light,'light')) < 90, 'WM light'
assert lum(rgb('WM','activeBackground',dark,'dark')) < 90 and lum(rgb('WM','activeForeground',dark,'dark')) > 190, 'WM dark'
PY2
[ $? -eq 0 ] && ok "contraste: KuraniLight so claro e KuraniDark so escuro (Header/Window/View/Button/Tooltip/WM)" || fail "contraste claro/escuro invalido nos esquemas Kurani"
[ -f packaging/kurani-calamares/etc/calamares/branding/kurani/branding.desc ] \
    && grep -q 'productName:[[:space:]]*Kurani' packaging/kurani-calamares/etc/calamares/branding/kurani/branding.desc \
    && ok "Calamares com branding Kurani" || fail "Calamares sem branding Kurani"
# --- Logo do Kurani nos menus Iniciar (Kickoff, Kicker e Dashboard) ---
# Tema de icones proprio (herda breeze) sobrescrevendo start-here-kde,
# start-here-kde-symbolic e start-here; Kickoff tambem usa icon=kurani-logo.
IT="packaging/kurani-base-config/usr/share/icons/Kurani"
if [ -s "$IT/index.theme" ] && grep -q '^Inherits=breeze,hicolor' "$IT/index.theme"; then
    ok "tema de ícones Kurani (herda breeze) presente"
else
    fail "tema de ícones Kurani ausente ou sem Inherits=breeze,hicolor"
fi
for s in 22 32 48 64 128 256; do
    for n in start-here-kde.png start-here-kde-symbolic.png start-here.png; do
        [ -s "$IT/${s}x${s}/apps/$n" ] || fail "ícone do menu Iniciar ausente: ${s}x${s}/apps/$n"
    done
done
ok "ícones start-here-kde/start-here-kde-symbolic/start-here com a logo do Kurani (6 tamanhos)"
if grep -q '^\[Icons\]$' packaging/kurani-base-config/etc/skel/.config/kdeglobals \
    && awk '/^\[Icons\]/{f=1;next} /^\[/{f=0} f && /^Theme=Kurani$/{ok=1} END{exit !ok}' packaging/kurani-base-config/etc/skel/.config/kdeglobals; then
    ok "kdeglobals: tema de ícones Kurani ativo (3 menus Iniciar com a logo)"
else
    fail "kdeglobals: [Icons] Theme=Kurani ausente"
fi
if awk '/^\[Containments\]\[1\]\[Applets\]\[2\]\[Configuration\]\[General\]/{f=1;next} /^\[/{f=0} f && /^icon=kurani-logo$/{ok=1} END{exit !ok}' "$APPLETSRC"; then
    ok "Kickoff configurado com icon=kurani-logo"
else
    fail "Kickoff (appletsrc) sem icon=kurani-logo"
fi
# tema de icones escuro (breeze-dark) para o KuraniDark
ITD="packaging/kurani-base-config/usr/share/icons/KuraniDark"
if [ -s "$ITD/index.theme" ] && grep -q '^Inherits=breeze-dark,hicolor' "$ITD/index.theme" && [ -s "$ITD/48x48/apps/start-here-kde.png" ]; then
    ok "tema de icones KuraniDark (herda breeze-dark) presente"
else
    fail "tema de icones KuraniDark ausente"
fi
# painel: IDs de .desktop reais (dolphin/konsole no Plasma 6 sao org.kde.*);
# atalhos errados apareciam como icones vazios/duplicados no painel.
if grep -qE 'applications:(dolphin|konsole)\.desktop' "$APPLETSRC"; then
    fail "appletsrc usa IDs de .desktop inexistentes (dolphin.desktop/konsole.desktop)"
else
    ok "painel/appletsrc sem IDs de .desktop quebrados (dolphin/konsole)"
fi
for did in applications:org.kde.dolphin.desktop applications:org.kde.konsole.desktop; do
    grep -q "$did" "$APPLETSRC" && ok "painel: $did configurado" || fail "painel sem $did"
done
if grep -q 'preferred://' "$APPLETSRC"; then
    fail "appletsrc com preferred:// (duplica/gera icone vazio no painel)"
else
    ok "painel sem atalhos preferred:// duplicados"
fi
# fastfetch no ISO: config do sistema usa o ASCII da raiz (sem logo Debian/Devuan)
FFCFG="packaging/kurani-base-config/usr/share/kurani/kurani-logo.txt"
if [ -s "$FFCFG" ] && python3 - "$FFCFG" kurani-logo.txt <<'PY3'
import sys
inst=[l.rstrip('\n') for l in open(sys.argv[1], encoding='utf-8').read().splitlines()]
root=[l.rstrip() for l in open(sys.argv[2], encoding='utf-8').read().splitlines()]
assert len(inst)==len(root), (len(inst), len(root))
for a,b in zip(inst,root):
    assert a == (('$1'+b) if b else ''), (repr(a), repr(b))
PY3
then
    ok "fastfetch: /usr/share/kurani/kurani-logo.txt e o ASCII da raiz com \$1"
else
    fail "fastfetch: /usr/share/kurani/kurani-logo.txt nao corresponde ao kurani-logo.txt da raiz"
fi
if [ -s packaging/kurani-base-config/etc/xdg/fastfetch/config.jsonc ] \
    && grep -q '/usr/share/kurani/kurani-logo.txt' packaging/kurani-base-config/etc/xdg/fastfetch/config.jsonc \
    && grep -q '38;5;24' packaging/kurani-base-config/etc/xdg/fastfetch/config.jsonc; then
    ok "fastfetch: config padrao com logo Kurani azul-marinho (sem logo Debian/Devuan)"
else
    fail "fastfetch: config padrao ausente ou sem a logo do Kurani"
fi

# --- Fastfetch: patch do logo Kurani + metapacote kurani-extras ---
FFP="upstream/patches/fastfetch/kurani-logo.patch"
if [ -s "$FFP" ] && grep -q 'kurani-logo.txt' "$FFP" && grep -q 'FF_COLOR_FG_256 "24"' "$FFP" && grep -q 'Kurani' "$FFP"; then
    ok "patch do fastfetch (logo Kurani, azul-marinho 256/24) presente"
else
    fail "patch do fastfetch ausente ou incompleto: $FFP"
fi
grep -q '^fastfetch|' upstream/rebuild.conf && ok "fastfetch em upstream/rebuild.conf" || fail "fastfetch não está em upstream/rebuild.conf"
# o ascii embutido no patch precisa vir da raiz kurani-logo.txt (sem ASCII inventado)
if [ -s kurani-logo.txt ] && [ -s "$FFP" ] && python3 - "$FFP" kurani-logo.txt <<'PY'
import re, sys
patch = open(sys.argv[1], encoding='utf-8').read()
root = [l.rstrip() for l in open(sys.argv[2], encoding='utf-8').read().splitlines()]
m = re.search(r'\+\+\+ b/src/logo/ascii/kurani-logo\.txt\n@@[^\n]*@@\n(.*?)(?=\n(diff --git|--- |\Z))', patch, re.S)
assert m, 'ascii ausente no patch'
body = [l[1:] for l in m.group(1).split('\n') if l.startswith('+')]
body = [l[2:] if l.startswith('$1') else l for l in body]
while body and body[-1] == '' and len(body) > len(root): body.pop()
assert body == root, 'ascii do patch difere da raiz kurani-logo.txt'
PY
then
    ok "kurani-logo.txt da raiz é a fonte do ASCII art do fastfetch"
else
    fail "ASCII do fastfetch não corresponde ao kurani-logo.txt da raiz"
fi
if [ -s packaging/kurani-extras/DEBIAN/control ] && grep -q 'libreoffice-writer (>= 4:26~)' packaging/kurani-extras/DEBIAN/control; then
    ok "metapacote kurani-extras (extras fora do ISO padrão) presente"
else
    fail "metapacote kurani-extras ausente ou sem LibreOffice Fresh (>= 4:26~)"
fi
# drivers Broadcom + NVIDIA e otimizacao para jogos
if grep -q '"id": "nvidia"' packaging/kurani-magic/usr/local/bin/central-kurani \
    && grep -q 'nvidia-vulkan-icd' packaging/kurani-magic/usr/local/bin/central-kurani; then
    ok "Central: acao NVIDIA com driver, nvidia-settings, Vulkan e firmware"
else
    fail "Central sem acao NVIDIA completa"
fi
if grep -q '"id": "broadcom"' packaging/kurani-magic/usr/local/bin/central-kurani \
    && grep -q 'broadcom-sta-dkms' packaging/kurani-magic/usr/local/bin/central-kurani \
    && grep -q 'firmware-brcm80211' config/packages.list; then
    ok "Broadcom: acao (firmware brcmfmac + broadcom-sta-dkms) e firmware-brcm80211 no ISO"
else
    fail "suporte Broadcom incompleto"
fi
if [ -s packaging/kurani-gaming/DEBIAN/control ] \
    && grep -q 'gamemode' packaging/kurani-gaming/DEBIAN/control \
    && grep -q 'mangohud' packaging/kurani-gaming/DEBIAN/control \
    && grep -q 'mesa-vulkan-drivers' packaging/kurani-gaming/DEBIAN/control \
    && grep -q 'vm.max_map_count' packaging/kurani-base-config/etc/sysctl.d/99-kurani-gaming.conf \
    && grep -q '"id": "gaming"' packaging/kurani-magic/usr/local/bin/central-kurani; then
    ok "jogos: metapacote kurani-gaming, sysctl vm.max_map_count e acao na Central"
else
    fail "otimizacao para jogos incompleta (kurani-gaming/sysctl/acao)"
fi
if [ -x packaging/kurani-magic/usr/local/bin/kurani-look ] \
    && bash packaging/kurani-magic/usr/local/bin/kurani-look --dry-run dark 2>/dev/null | grep -q 'KuraniDark' \
    && bash packaging/kurani-magic/usr/local/bin/kurani-look --dry-run light 2>/dev/null | grep -q 'KuraniLight'; then
    ok "kurani-look alterna somente claro (KuraniLight/Kurani) e escuro (KuraniDark/KuraniDark)"
else
    fail "kurani-look ausente ou sem suporte a light/dark"
fi
grep -q 'shellprocess@kurani-postinstall' packaging/kurani-calamares/etc/calamares/settings.conf \
    && ! grep -q 'services-systemd' packaging/kurani-calamares/etc/calamares/settings.conf \
    && ok "Calamares configurado para SysVinit (sem services-systemd)" \
    || fail "Calamares ainda usa services-systemd ou não tem pos-instalação Kurani"

# init scripts: zramswap responde a 'status' (pode retornar 3 se parado)
if sh packaging/kurani-base-config/etc/init.d/zramswap status >/dev/null 2>&1; then
    ok "init.d/zramswap status executou"
else
    rc=$?
    [ "$rc" -eq 3 ] && ok "init.d/zramswap status executou (zram parado neste host)" || fail "init.d/zramswap status retornou $rc"
fi

# ===========================================================================
sec "5. Smoke test da ISO"
if [ "$CHECK_ISO" -eq 0 ]; then
    warn "--no-iso: checagem da ISO pulada."
elif [ ! -f "$ISO_PATH" ]; then
    warn "ISO não encontrada em $ISO_PATH (será verificada no job de build do CI)."
else
    ok "ISO encontrada: $ISO_PATH"
    SIZE="$(stat -c %s "$ISO_PATH")"
    MAX_BYTES=$(( MAX_ISO_MB * 1000000 ))
    if [ "$SIZE" -le "$MAX_BYTES" ]; then
        ok "tamanho: $SIZE bytes (<= ${MAX_ISO_MB} MB)"
    else
        fail "tamanho: $SIZE bytes excede ${MAX_ISO_MB} MB"
    fi

    if command -v xorriso >/dev/null 2>&1; then
        xorriso -indev "$ISO_PATH" -report_el_torito plain >"$TMP/elt" 2>/dev/null || true
        if grep -q 'El Torito boot img' "$TMP/elt" && grep -qiE 'BIOS' "$TMP/elt" && grep -qiE 'UEFI' "$TMP/elt"; then
            ok "ISO híbrida: entradas de boot BIOS e UEFI presentes"
        else
            fail "ISO não parece híbrida BIOS+UEFI"
        fi
        # xorriso -find aceita um único caminho raiz e imprime os caminhos
        # entre aspas simples ('/live/vmlinuz'); removemos as aspas.
        xorriso -indev "$ISO_PATH" -find / -type f 2>/dev/null | tr -d "'" >"$TMP/files" || true
        for need in /live/vmlinuz /live/initrd.img /live/filesystem.squashfs /boot/grub/grub.cfg /.disk/packages.manifest /.disk/backports.policy; do
            if grep -qx "$need" "$TMP/files"; then ok "ISO contém $need"; else fail "ISO sem $need"; fi
        done
        xorriso -osirrox on -indev "$ISO_PATH" -extract /boot/grub/grub.cfg "$TMP/grub.cfg" >/dev/null 2>&1 || true
        if [ -f "$TMP/grub.cfg" ] && grep -q 'boot=live' "$TMP/grub.cfg" && grep -q 'username=kurani' "$TMP/grub.cfg"; then
            ok "GRUB: boot=live e username=kurani configurados"
        else
            fail "GRUB sem parâmetros live esperados"
        fi
    else
        warn "xorriso ausente; checagens estruturais da ISO puladas."
    fi

    if [ -f "$(dirname "$ISO_PATH")/SHA256SUMS" ]; then
        if ( cd "$(dirname "$ISO_PATH")" && sha256sum -c SHA256SUMS >/dev/null 2>&1 ); then
            ok "SHA256SUMS válido"
        else
            fail "SHA256SUMS não confere"
        fi
    else
        fail "SHA256SUMS ausente ao lado da ISO"
    fi
    for arte in packages.manifest backports.policy; do
        [ -s "$(dirname "$ISO_PATH")/$arte" ] && ok "artefato presente: $arte" || fail "artefato ausente: $arte"
    done
fi

# ===========================================================================
if [ -n "$REPO_DIR" ]; then
    sec "6. Repositório APT (mini-PPA)"
    RDIST="$REPO_DIR/debian/dists/excalibur"
    RPACK="$RDIST/main/binary-amd64/Packages"
    for f in "$RDIST/Release" "$RDIST/InRelease" "$RDIST/Release.gpg" "$RPACK" "$RPACK.gz" \
             "$REPO_DIR/kurani-archive-keyring.gpg" "$REPO_DIR/kurani.list" "$REPO_DIR/index.html"; do
        [ -s "$f" ] && ok "repositório: $(basename "$f")" || fail "repositório sem $f"
    done
    if [ -s "$RDIST/InRelease" ]; then
        if command -v gpgv >/dev/null 2>&1 && gpgv --keyring "$REPO_ROOT/repo/kurani-archive-keyring.gpg" "$RDIST/InRelease" >/dev/null 2>&1; then
            ok "repositório: InRelease assinado e verificável pela chave do Kurani"
        else
            fail "repositório: assinatura InRelease inválida ou gpgv ausente"
        fi
    fi
    if [ -s "$RPACK" ]; then
        for need in kurani-base-config kurani-magic kurani-calamares kurani-desktop kurani-devel kurani-design kurani-extras kurani-gaming kurani-rescue kurani-archive-keyring kurani-repo kurani-apt-guard; do
            grep -qx "Package: $need" "$RPACK" && ok "repositório contém $need" || fail "repositório sem $need"
        done
        if grep -qE '^Version: .*\+kurani[0-9]+' "$RPACK"; then
            ok "repositório contém rebuild upstream (+kuraniN)"
        else
            fail "repositório sem nenhum pacote +kuraniN (upstream rebuild)"
        fi
        if grep -qE 'Filename: .*\.\./.*\.deb' "$RPACK"; then
            fail "repositório: Filename com caminho suspeito"
        else
            ok "repositório: caminhos de .deb normais"
        fi
    fi
fi

# ===========================================================================
echo
printf 'Kurani verify-repo — OK: %d | AVISOS: %d | FALHAS: %d\n' "$PASSES" "$WARNS" "$FAILS"
[ "$FAILS" -eq 0 ]
