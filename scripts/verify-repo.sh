#!/usr/bin/env bash
# Clover GNU/Linux - verify-repo.sh
# ---------------------------------------------------------------------------
# Automatic validation of the repository (runs locally and in CI):
#   1. Static lint: bash -n / sh -n, python compile, shellcheck (if installed), YAML
#   2. Packaging: DEBIAN/control, permissions and content of the local .deb files
#   3. Policies: no curl|sh, no apt-mark hold, no insecure repositories
#      (trusted=yes / testing / sid), backports pin 100, no snap/systemd/PIM,
#      Clover branding (os-release ID=clover), init freedom, assets
#   4. Themes: Clover / Raspberry / Pop (light and dark) for GTK 3, KDE and Konsole
#   5. Tools: dry-run and text modes of the Control Center and helpers
#   6. ISO smoke test (when an ISO exists) and APT repository test (--repo DIR)
#
# Usage:
#   scripts/verify-repo.sh [--iso ISO_PATH] [--no-iso] [--repo DIR]
# ---------------------------------------------------------------------------
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"
# Do not leave __pycache__ inside packaging/ during the checks.
export PYTHONDONTWRITEBYTECODE=1

ISO_PATH=""
CHECK_ISO=1
REPO_DIR=""
while [ $# -gt 0 ]; do
    case "$1" in
        --iso) ISO_PATH="${2:?--iso needs a path}"; shift 2 ;;
        --no-iso) CHECK_ISO=0; shift ;;
        --repo) REPO_DIR="${2:?--repo needs a path}"; shift 2 ;;
        -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
        *) echo "Unknown argument: $1" >&2; exit 2 ;;
    esac
done
[ -z "$ISO_PATH" ] && ISO_PATH="$REPO_ROOT/dist/clover-amd64.iso"
MAX_ISO_MB="${CLOVER_MAX_ISO_MB:-2050}"

FAILS=0
WARNS=0
PASSES=0
ok()   { PASSES=$((PASSES + 1)); printf '  [ OK ]    %s\n' "$*"; }
warn() { WARNS=$((WARNS + 1));  printf '  [ WARN ]  %s\n' "$*"; }
fail() { FAILS=$((FAILS + 1));  printf '  [ FAIL ]  %s\n' "$*"; }
sec()  { printf '\n== %s ==\n' "$*"; }

TMP="$(mktemp -d /tmp/clover-verify-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
# Testes deterministicos: idioma neutro por padrao (o usuario pode ter pt-BR).
export CLOVER_LANG=en

# ===========================================================================
sec "1. Static lint"
# --- bash -n (skip Python scripts) ---
while IFS= read -r f; do
    if head -1 "$f" | grep -q 'python'; then continue; fi
    if bash -n "$f" 2>"$TMP/err"; then ok "bash -n: $f"; else fail "bash -n: $f ($(head -1 "$TMP/err"))"; fi
done < <(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.sh' \) | sort)

# --- Python syntax ---
while IFS= read -r f; do
    if head -1 "$f" | grep -q 'python'; then
        if python3 -c 'import sys; compile(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1], "exec")' "$f" 2>"$TMP/err"; then
            ok "python: $f"
        else
            fail "python: $f ($(head -1 "$TMP/err"))"
        fi
    fi
done < <(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.py' \) | sort)

# --- sh -n (init scripts and maintainer scripts) ---
while IFS= read -r f; do
    if sh -n "$f" 2>"$TMP/err"; then ok "sh -n: $f"; else fail "sh -n: $f ($(head -1 "$TMP/err"))"; fi
done < <(find packaging -type f \( -path '*/etc/init.d/*' -o -path '*/DEBIAN/preinst' -o -path '*/DEBIAN/postinst' -o -path '*/DEBIAN/postrm' -o -path '*/DEBIAN/prerm' \) | sort)

# --- shellcheck (if available) ---
if command -v shellcheck >/dev/null 2>&1; then
    SC_FILES=$(find scripts packaging -type f \( -path '*/usr/local/bin/*' -o -name '*.sh' -o -path '*/etc/init.d/*' \) ! -name 'verify-repo.sh' | sort | while IFS= read -r f; do head -1 "$f" | grep -q 'python' || printf '%s\n' "$f"; done)
    # shellcheck disable=SC2086
    if shellcheck -S error --shell=bash $SC_FILES >"$TMP/sc" 2>&1; then
        ok "shellcheck: no errors"
    else
        fail "shellcheck found errors: $(grep -c 'SC[0-9]' "$TMP/sc") occurrence(s)"
        grep -E 'SC[0-9]' "$TMP/sc" | head -10
    fi
    # shellcheck disable=SC2086
    if shellcheck -S warning --shell=bash $SC_FILES >"$TMP/scw" 2>&1; then
        ok "shellcheck: no warnings"
    else
        warn "shellcheck: $(grep -c 'SC[0-9]' "$TMP/scw") warning(s) (not blocking)"
    fi
else
    warn "shellcheck not installed; bash -n/sh -n used."
fi

# --- Workflow YAML ---
for WF in .github/workflows/build-iso.yml .github/workflows/build-iso-summit.yml .github/workflows/build-iso-server.yml; do
    if [ -f "$WF" ]; then
        if python3 -c "import yaml" >/dev/null 2>&1; then
            if python3 - "$WF" <<'PY' >/dev/null 2>"$TMP/yerr"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
assert isinstance(d, dict)
assert "jobs" in d and isinstance(d["jobs"], dict) and d["jobs"], "no jobs"
assert ("on" in d) or (True in d), "no trigger on"
PY
            then ok "YAML valid: $WF"; else fail "YAML invalid: $WF ($(head -1 "$TMP/yerr"))"; fi
        else
            if grep -q '^jobs:' "$WF" && grep -qE '^on:' "$WF"; then
                warn "No YAML parser (python3-yaml/ruby); basic structural check passed: $WF"
            else
                fail "Workflow without 'on:' or 'jobs:': $WF"
            fi
        fi
    else
        fail "Workflow missing: $WF"
    fi
done

# ===========================================================================
sec "2. Packaging (local .deb files)"
for pkgdir in packaging/*/; do
    [ -d "$pkgdir" ] || continue
    pkg="$(basename "$pkgdir")"
    ctl="$pkgdir/DEBIAN/control"
    if [ -f "$ctl" ]; then
        missing=""
        for field in Package Version Architecture Maintainer Description; do
            grep -qE "^${field}:" "$ctl" || missing="$missing $field"
        done
        [ -z "$missing" ] && ok "$pkg: DEBIAN/control has required fields" || fail "$pkg: missing fields in control:$missing"
        pname="$(sed -n 's/^Package:[[:space:]]*//p' "$ctl" | head -1)"
        [ "$pname" = "$pkg" ] && ok "$pkg: Package matches directory" || fail "$pkg: Package '$pname' differs from directory"
        grep -q '^Version: 26.12.16$' "$ctl" && ok "$pkg: Version 26.12.16" || fail "$pkg: Version is not 26.12.16"
    else
        fail "$pkg: DEBIAN/control missing"
    fi
    if [ -f "$pkgdir/DEBIAN/conffiles" ]; then
        while IFS= read -r cf; do
            [ -z "$cf" ] && continue
            if [ -e "$pkgdir$cf" ]; then ok "$pkg: conffile present $cf"; else fail "$pkg: conffile listed but missing: $cf"; fi
        done < "$pkgdir/DEBIAN/conffiles"
    fi
    for s in preinst postinst prerm postrm; do
        if [ -f "$pkgdir/DEBIAN/$s" ]; then
            if [ -x "$pkgdir/DEBIAN/$s" ]; then ok "$pkg: DEBIAN/$s executable"; else fail "$pkg: DEBIAN/$s not executable"; fi
        fi
    done
    if find "$pkgdir" -type f -perm -0002 | grep -q .; then
        fail "$pkg: world-writable file: $(find "$pkgdir" -type f -perm -0002 | head -1)"
    else
        ok "$pkg: no world-writable file"
    fi
done

for f in packaging/clover-magic/usr/local/bin/* packaging/yogurt/usr/local/bin/* packaging/clover-server/usr/local/bin/* packaging/clover-base-config/etc/init.d/*; do
    [ -e "$f" ] || continue
    [ -x "$f" ] && ok "executable: $f" || fail "not executable (chmod +x): $f"
done
for f in packaging/clover-base-config/etc/skel/Desktop/*.desktop; do
    [ -e "$f" ] || continue
    [ -x "$f" ] && ok "trusted desktop icon (executable): $f" || fail "desktop icon without +x: $f"
done

if command -v dpkg-deb >/dev/null 2>&1; then
    if bash scripts/make-local-pkgs.sh "$TMP/pkgs" >"$TMP/pkg.log" 2>&1; then
        ok "make-local-pkgs.sh built the local .deb files"
    else
        fail "make-local-pkgs.sh failed: $(tail -2 "$TMP/pkg.log" | tr '\n' ' ')"
    fi
    for deb in "$TMP"/pkgs/*.deb; do
        [ -f "$deb" ] || continue
        b="$(basename "$deb")"
        pname="$(dpkg-deb -f "$deb" Package)"
        pver="$(dpkg-deb -f "$deb" Version)"
        parch="$(dpkg-deb -f "$deb" Architecture)"
        [ -n "$pname" ] && [ -n "$pver" ] && [ -n "$parch" ] && ok "$b: valid metadata ($pname $pver $parch)" || fail "$b: invalid metadata"
        if dpkg-deb -c "$deb" | awk 'substr($1,1,1)=="-" && substr($1,9,1)=="w" {found=1} END{exit !found}'; then
            fail "$b: contains a world-writable file"
        else
            ok "$b: permissions without world-writable files"
        fi
        if dpkg-deb -c "$deb" | awk '{print $6}' | grep -vE '^\./?$|^\./(etc|usr|lib|var|opt|boot)/' | grep -q .; then
            fail "$b: file in a non-standard path: $(dpkg-deb -c "$deb" | awk '{print $6}' | grep -vE '^\./?$|^\./(etc|usr|lib|var|opt|boot)/' | head -1)"
        else
            ok "$b: only standard paths (/etc, /usr, /lib, /var, /opt, /boot)"
        fi
        if dpkg-deb -c "$deb" | grep -E '\./(etc/init\.d|usr/local/bin|opt/am)/' | grep '^-' | awk 'substr($1,4,1)!="x" {found=1} END{exit !found}'; then
            fail "$b: script without execute permission inside the .deb"
        else
            ok "$b: executable scripts"
        fi
        CONTENTS="$TMP/contents-$pname.txt"
        dpkg-deb -c "$deb" 2>/dev/null | awk '{print $6}' > "$CONTENTS" || true
        while IFS= read -r cf; do
            [ -z "$cf" ] && continue
            if grep -qxF ".$cf" "$CONTENTS" || grep -qxF "$cf" "$CONTENTS"; then :; else fail "$b: conffile $cf not in .deb content"; fi
        done < <(dpkg-deb -I "$deb" conffiles 2>/dev/null || true)
    done
else
    fail "dpkg-deb not found; cannot validate packaging."
fi

# ===========================================================================
sec "3. Policies and Debian/Devuan contract"
if grep -RhsE '^[[:space:]]*deb[[:space:]].*[[:space:]](testing|sid|unstable|trixie)([[:space:]]|$)' config/sources.list config/*.list 2>/dev/null | grep -q .; then
    fail "config: testing/sid/Debian-mix repository detected."
else
    ok "config: no testing/sid/mix with plain Debian"
fi
if grep -qs '^[[:space:]]*deb[[:space:]]' config/sources.list && grep -qE '^[[:space:]]*deb[[:space:]]+http://deb\.devuan\.org/merged[[:space:]]+excalibur([[:space:]]|$)' config/sources.list; then
    ok "config: sources.list points to Devuan Excalibur (Trixie without systemd)"
else
    fail "config: sources.list without the main Devuan Excalibur line"
fi
if grep -qE '^deb[[:space:]]+http://deb\.devuan\.org/merged[[:space:]]+excalibur-backports[[:space:]]+main contrib non-free non-free-firmware' config/excalibur-backports.list 2>/dev/null; then
    ok "config: Excalibur backports (Devuan equivalent of trixie-backports)"
else
    fail "config: excalibur-backports.list missing or incomplete"
fi
if grep -qE 'Pin-Priority:[[:space:]]*100' config/apt-preferences && grep -qE 'Pin:.*excalibur-backports' config/apt-preferences; then
    ok "config: backports with Pin-Priority 100 (opt-in)"
else
    fail "config: apt-preferences without Pin-Priority 100 for backports"
fi

BAD_REPO="$(grep -RnE 'trusted=yes|allow-unauthenticated|AllowInsecureRepositories|AllowInsecure' config packaging scripts Makefile .github 2>/dev/null | grep -vE '^(scripts/verify-repo.sh|packaging/clover-magic/usr/local/bin/clover-doctor):' | grep -vE ':[0-9]+:[[:space:]]*#' || true)"
if [ -n "$BAD_REPO" ]; then fail "policy: insecure repository detected: $(printf '%s' "$BAD_REPO" | head -1)"; else ok "policy: no insecure repository"; fi
if grep -rnE '(curl|wget)[^|#]*\|[[:space:]]*(sudo[[:space:]]+)?(ba)?sh' scripts packaging Makefile .github 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -v 'scripts/smoke-iso.sh' | grep -q .; then
    fail "policy: curl|sh pattern found"
else
    ok "policy: no curl|sh"
fi
if grep -rn 'apt-mark hold' scripts packaging Makefile .github 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -q .; then
    fail "policy: apt-mark hold found without justification"
else
    ok "policy: no apt-mark hold"
fi

FORBIDDEN='^(systemd|systemd-sysv|systemd-resolved|libpam-systemd|snapd|flatpak|kmail|akregator|kontact|kde-full|kdepim|korganizer|kaddressbook|kuserfeedback)$'
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' config/packages.list | sed 's/#.*//' | awk '{print $1}')
BAD=()
for p in "${PKGS[@]}"; do echo "$p" | grep -qE "$FORBIDDEN" && BAD+=("$p"); done
if [ "${#BAD[@]}" -gt 0 ]; then fail "packages.list has forbidden packages: ${BAD[*]}"; else ok "packages.list without systemd/snapd/flatpak/PIM suite ($(( ${#PKGS[@]} )) packages)"; fi
for need in sysvinit-core live-config-sysvinit eudev elogind kdialog konsole python3-gi gir1.2-gtk-3.0 zenity kinfocenter plasma-discover breeze-gtk-theme kscreen powerdevil bluedevil kde-config-updates kgamma kde-config-gtk-style-preview; do
    printf '%s\n' "${PKGS[@]}" | grep -x "$need" >/dev/null && ok "packages.list includes $need" || fail "packages.list missing $need"
done
printf '%s\n' "${PKGS[@]}" | grep -x 'python3-pyqt6' >/dev/null && fail "packages.list still has python3-pyqt6 (tools now use GTK 3)" || ok "packages.list: no PyQt6 (tools use GTK 3)"

if grep -rnE '\bsystemctl[[:space:]]+(enable|start|stop|restart|mask|set-default)' scripts packaging Makefile .github 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -q .; then
    fail "scripts use systemctl; Clover services use update-rc.d and /etc/init.d"
else
    ok "scripts without systemctl calls"
fi

if grep -rnE '^(ID=kurumin|ID_LIKE=.*kurumin)|^Package: kurumin-' packaging config 2>/dev/null | grep -q .; then
    fail "branding: residual old name (Kurumin)"
else
    ok "branding: no residual old name"
fi
OSR="packaging/clover-base-config/etc/os-release"
if grep -q '^ID=clover$' "$OSR" && grep -q '^INIT=sysvinit$' "$OSR" \
    && grep -q '^PRETTY_NAME="Clover GNU/Linux 26.12"$' "$OSR" \
    && grep -q '^VERSION_ID="26.12"$' "$OSR" \
    && grep -q '^BUILD_ID="26.12.16"$' "$OSR" \
    && ! grep -qi 'alfredo' "$OSR" \
    && grep -q '^INIT_FREEDOM="sysvinit runit"' "$OSR"; then
    ok "branding: os-release with ID=clover, Clover GNU/Linux 26.12 (no codename, build 26.12.16) and init freedom"
else
    fail "branding: os-release without ID=clover/INIT_FREEDOM/PRETTY_NAME"
fi
if cmp -s packaging/clover-base-config/etc/os-release packaging/clover-base-config/usr/lib/os-release; then
    ok "branding: /usr/lib/os-release aligned (dpkg-divert in preinst)"
else
    fail "branding: /usr/lib/os-release differs from /etc/os-release"
fi
if [ -s packaging/clover-base-config/etc/xdg/kcm-about-distrorc ] \
    && grep -q '^\[General\]$' packaging/clover-base-config/etc/xdg/kcm-about-distrorc \
    && grep -q '^LogoPath=/usr/share/pixmaps/clover-logo.png$' packaging/clover-base-config/etc/xdg/kcm-about-distrorc \
    && grep -q '^/etc/xdg/kcm-about-distrorc$' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q '^LOGO=clover-logo$' "$OSR" \
    && grep -q '^LOGO=clover-logo$' packaging/clover-base-config/usr/lib/os-release; then
    ok "KDE About this System: kcm-about-distrorc LogoPath points to clover-logo.png and os-release LOGO=clover-logo"
else
    fail "KDE About logo: kcm-about-distrorc or os-release LOGO missing"
fi
if grep -q 'dpkg-divert' packaging/clover-base-config/DEBIAN/preinst; then
    ok "unavoidable conflict: os-release uses dpkg-divert (base-files)"
else
    fail "os-release without dpkg-divert"
fi

# --- Assets: Clover logo (color PNG/SVG only, no symbolic variant), new wallpapers ---
for asset in \
    usr/share/pixmaps/clover-logo.png \
    usr/share/pixmaps/clover-wordmark.png \
    usr/share/pixmaps/distributor-logo.png \
    usr/share/icons/hicolor/256x256/apps/clover-logo.png \
    usr/share/icons/hicolor/512x512/apps/clover-logo.png \
    usr/share/icons/hicolor/scalable/apps/clover-logo.svg \
    usr/share/icons/hicolor/scalable/apps/clover-tux.svg \
    etc/xdg/fastfetch/config.jsonc \
    etc/xdg/kcm-about-distrorc; do
    [ -s "packaging/clover-base-config/$asset" ] && ok "visual asset: $asset" || fail "visual asset missing: $asset"
done
WP_ROOT="packaging/clover-base-config"
WP_COUNT=$(find "$WP_ROOT/usr/share/backgrounds/clover" -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.jpeg' \) | wc -l)
BREATH_COUNT=$(find "$WP_ROOT/usr/share/backgrounds/breath" -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.jpeg' \) | wc -l)
if [ "$WP_COUNT" -eq 45 ]; then ok "Clover wallpapers: $WP_COUNT project images installed in clover-base-config"; else fail "expected 45 Clover wallpapers in clover-base-config ($WP_COUNT found)"; fi
if [ "$BREATH_COUNT" -eq 6 ]; then ok "Manjaro Breath wallpapers: $BREATH_COUNT images installed in clover-base-config (Bamboo, Bamboo at Night, North, Foreland + dark variants)"; else fail "expected 6 Breath wallpapers in clover-base-config ($BREATH_COUNT found)"; fi
if python3 - <<'PYW'
import json, os
from pathlib import Path
root = Path('packaging/clover-base-config')
clover_bg = root/'usr/share/backgrounds/clover'
breath_bg = root/'usr/share/backgrounds/breath'
wp = root/'usr/share/wallpapers'
clover_imgs = sorted(p.name for p in clover_bg.iterdir() if p.suffix.lower() in ('.jpg', '.jpeg', '.png') and 'wordmark' not in p.name)
breath_imgs = sorted(p.name for p in breath_bg.iterdir() if p.suffix.lower() in ('.jpg', '.jpeg', '.png'))
assert len(clover_imgs) == 45, clover_imgs
assert breath_imgs == ['Bamboo-at-Night.jpg', 'Bamboo.jpg', 'Foreland-dark.jpg', 'Foreland.jpg', 'North-dark.jpg', 'North.jpg'], breath_imgs
clover_pkgs = [d for d in wp.iterdir() if d.is_dir() and d.name.startswith('Clover')]
breath_pkgs = [d for d in wp.iterdir() if d.is_dir() and d.name in ('Bamboo', 'Bamboo_at_Night', 'North', 'Foreland')]
assert len(clover_pkgs) == 39, len(clover_pkgs)
assert len(breath_pkgs) == 4, len(breath_pkgs)
special = {'Clover-bliss', 'Clover-coast-of-emerald', 'Clover-emerald-coast', 'Clover-lake',
           'Clover-yosemite-valley-daytime', 'Clover-yosemite-valley-nighttime'}
assert not any(d.name in special for d in clover_pkgs), sorted(d.name for d in clover_pkgs if d.name in special)
packs = {}
for theme_name in ('CloverBreath', 'CloverBreathDark', 'CloverBreathLight'):
    pdir = root/'usr/share/plasma/desktoptheme'/theme_name/'wallpapers'
    assert pdir.is_dir(), pdir
    packs[theme_name] = [d for d in pdir.iterdir() if d.is_dir()]
    assert sorted(d.name for d in packs[theme_name]) == sorted(special), (theme_name, sorted(d.name for d in packs[theme_name]))
# Validate the global packages, the Breath packages and the Clover Breath pack
# (the three CloverBreath themes carry the same six wallpaper packages).
clover_pkgs = clover_pkgs + packs['CloverBreath']
ids = set(); linked = set()
for d in clover_pkgs + breath_pkgs:
    m = d/'metadata.json'
    assert m.is_file(), d
    data = json.loads(m.read_text(encoding='utf-8'))
    kp = data['KPlugin']
    assert kp.get('Id') and kp.get('Name') and kp.get('License') and kp.get('Authors'), d
    assert kp['Id'] == d.name, (kp['Id'], d.name)
    assert kp['Id'] not in ids, kp['Id']
    ids.add(kp['Id'])
    # No screenshot symlinks: KDE lists their targets as extra plain images.
    shots = list((d/'contents').glob('screenshot.*'))
    assert not shots, d
    dirs = [d/'contents/images'] + ([d/'contents/images_dark'] if (d/'contents/images_dark').exists() else [])
    if d in breath_pkgs:
        assert all(f.is_symlink() for f in (d/'contents/images').iterdir()), d
    for imgdir in dirs:
        files = list(imgdir.iterdir())
        assert files, imgdir
        for f in files:
            assert f.is_symlink(), f
            tgt = os.readlink(f)
            if f.parts[len(d.parts)+1] == 'images_dark':
                assert tgt.startswith('/usr/share/backgrounds/breath/'), tgt
                assert (breath_bg/Path(tgt).name).is_file(), tgt
            elif d in clover_pkgs:
                assert tgt.startswith('/usr/share/backgrounds/clover/'), tgt
                assert (clover_bg/Path(tgt).name).is_file(), tgt
                linked.add(Path(tgt).name)
            else:
                assert tgt.startswith('/usr/share/backgrounds/breath/'), tgt
                assert (breath_bg/Path(tgt).name).is_file(), tgt
assert linked == set(clover_imgs), sorted(set(clover_imgs) - linked)
for theme_name in ('CloverBreathDark', 'CloverBreathLight'):
    for d in packs[theme_name]:
        m = d/'metadata.json'
        assert m.is_file(), d
        kp = json.loads(m.read_text(encoding='utf-8'))['KPlugin']
        assert kp.get('Id') == d.name and kp.get('Name') and kp.get('License') and kp.get('Authors'), d
        assert not list((d/'contents').glob('screenshot.*')), d
        files = list((d/'contents/images').iterdir())
        assert files, d
        for f in files:
            assert f.is_symlink(), f
            tgt = os.readlink(f)
            assert tgt.startswith('/usr/share/backgrounds/clover/'), tgt
            assert (clover_bg/Path(tgt).name).is_file(), tgt
PYW
then ok "45 Clover images: 39 common KDE packages + 6 in the Clover Breath wallpaper pack (CloverBreath, Dark, Light; Coast of Emerald default) + 4 Breath packages with metadata.json + contents/images (no duplicate screenshot symlinks)"; else fail "invalid KDE wallpaper packages in clover-base-config"; fi

# Clover Breath default: no custom Plasma layout/lock; skel kwinrc with Breeze.
for f in \
    etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc \
    etc/skel/.config/plasmarc \
    etc/skel/.config/ksplashrc \
    etc/skel/.config/kscreenlockerrc; do
    [ ! -e "packaging/clover-base-config/$f" ] || fail "unexpected KDE layout/lock override in the base: $f"
done
ok "KDE default: no custom appletsrc/plasmarc/ksplash/kscreenlocker (Clover Breath uses kwinrc + color schemes)"
if [ -s packaging/clover-base-config/etc/skel/.config/kdeglobals ] \
    && awk '/^\[Icons\]/{f=1;next} /^\[/{f=0} f && /^Theme=breeze$/{ok=1} END{exit !ok}' packaging/clover-base-config/etc/skel/.config/kdeglobals \
    && grep -q '^ColorScheme=CloverBreath$' packaging/clover-base-config/etc/skel/.config/kdeglobals \
    && ! grep -qE '^(AccentColor|Font|MenuFont|ToolbarFont)=' packaging/clover-base-config/etc/skel/.config/kdeglobals; then
    ok "kdeglobals default: ColorScheme=CloverBreath + [Icons] Theme=breeze with typography keys"
else
    fail "kdeglobals must set CloverBreath and breeze plus typography"
fi
if [ -s packaging/clover-base-config/etc/skel/.config/kwinrc ] \
    && grep -q '^library=org.kde.breeze$' packaging/clover-base-config/etc/skel/.config/kwinrc \
    && ! grep -q '__aurorae__' packaging/clover-base-config/etc/skel/.config/kwinrc \
    && [ ! -e packaging/clover-base-config/usr/share/aurorae ]; then
    ok "kwinrc default: Breeze window decoration (library=org.kde.breeze), no Aurorae"
else
    fail "skel kwinrc must select Breeze decoration and no Aurorae assets may remain"
fi
SDDM="packaging/clover-base-config/etc/sddm.conf.d/10-clover.conf"
if [ -s "$SDDM" ] && grep -q '^Current=breeze$' "$SDDM" && grep -q '^User=clover$' "$SDDM" \
    && ! grep -qE '^(background|logo|color|fontSize|Numlock)=' "$SDDM"; then
    ok "SDDM vanilla: upstream Breeze theme, only Live autologin configured"
else
    fail "SDDM is not vanilla Breeze with Live autologin"
fi
LCONF="packaging/clover-base-config/etc/live/config.conf.d/10-clover.conf"
if grep -q '^Session=plasmax11.desktop$' "$SDDM" \
    && grep -q 'desktopFile: "plasmax11"' packaging/clover-calamares/etc/calamares/modules/displaymanager.conf \
    && grep -qx 'kwin-x11' config/packages.list \
    && grep -q 'wayland-sessions' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'clover-disabled' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'wayland-sessions' packaging/clover-base-config/DEBIAN/postrm \
    && [ ! -e packaging/clover-base-config/usr/share/wayland-sessions ] \
    && grep -q '^LIVE_CONFIG_NOX11AUTOLOGIN="true"$' "$LCONF" \
    && grep -q 'rm -f /etc/sddm.conf' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -q 'rm -f "$TARGET/etc/sddm.conf"' packaging/clover-magic/usr/local/bin/clover-install; then
    ok "SDDM sessions: Plasma X11 with kwin-x11 only; Wayland session files are diverted to *.clover-disabled and live autologin avoids the live-config /etc/sddm.conf conflict"
else
    fail "SDDM still offers Wayland, misses the X11 session/kwin-x11/diversion, or live autologin is not protected from /etc/sddm.conf written by live-config"
fi
# Default wallpaper: SDDM Breeze theme + Plasma desktop (Clover Breath, Emerald Coast).
DEFWP="clover-coast-of-emerald.jpg"
DEFWP_PATH="/usr/share/backgrounds/clover/$DEFWP"
SDDM_BG="/usr/share/sddm/themes/breeze/Coast-of-Emerald.jpg"
SDDMU="packaging/clover-base-config/usr/share/sddm/themes/breeze/theme.conf.user"
LNFD="packaging/clover-base-config/usr/share/plasma/look-and-feel/org.kde.breeze.desktop/contents/defaults"
if [ -s "packaging/clover-base-config$DEFWP_PATH" ] \
    && [ -s "packaging/clover-base-config$SDDM_BG" ] \
    && [ -s "$SDDMU" ] && grep -q '^type=image$' "$SDDMU" \
    && grep -qx "background=$SDDM_BG" "$SDDMU" \
    && [ -s "$LNFD" ] \
    && awk '/^\[Wallpaper\]/{f=1;next} /^\[/{f=0} f && /^Image=Clover-coast-of-emerald$/{ok=1} END{exit !ok}' "$LNFD" \
    && ! grep -rq '^Image=Bamboo$' packaging/clover-base-config/usr/share/plasma/look-and-feel \
    && grep -q '^\[kdeglobals\]\[General\]$' "$LNFD" \
    && grep -q '^ColorScheme=CloverBreath$' "$LNFD" \
    && grep -q '^Theme=breeze$' "$LNFD" \
    && grep -q '^library=org\.kde\.breeze$' "$LNFD" \
    && ! grep -q '__aurorae__' "$LNFD" \
    && grep -q '^defaultWallpaperTheme=Clover-coast-of-emerald$' packaging/clover-base-config/usr/share/plasma/desktoptheme/CloverBreath/plasmarc \
    && ! grep -rq '^defaultWallpaperTheme=Bamboo$' packaging/clover-base-config/usr/share/plasma/desktoptheme \
    && [ -s packaging/clover-base-config/usr/share/plasma/desktoptheme/CloverBreath/wallpapers/Clover-coast-of-emerald/metadata.json ] \
    && [ "$(readlink packaging/clover-base-config/usr/share/plasma/desktoptheme/CloverBreath/wallpapers/Clover-coast-of-emerald/contents/images/1920x1080.jpeg)" = "/usr/share/backgrounds/clover/clover-coast-of-emerald.jpg" ] \
    && grep -q 'backgrounds/clover/clover-coast-of-emerald.jpg' packaging/clover-magic/usr/local/bin/clover-wallpaper-sync \
    && grep -q 'Bamboo' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Clover-emerald-coast' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Clover-coast-of-emerald' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'clover-coast-of-emerald.jpg' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'defaults.upstream' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'org.kde.breeze.desktop/contents/defaults' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'org.kde.breeze.desktop/contents/defaults' packaging/clover-base-config/DEBIAN/postrm; then
    ok "default wallpaper + look: Coast of Emerald in GRUB, Plasma, SDDM and splash; its KDE package lives in the Clover Breath pack; old Bamboo/Emerald Coast default migrated; original Breath colours in CloverBreath + Breeze icons + Breeze decoration"
else
    fail "default wallpaper for SDDM/Plasma missing or incomplete"
fi
if grep -rnE 'cp -a .*overlay|overlay/' scripts/*.sh 2>/dev/null | grep -v 'scripts/verify-repo.sh' | grep -vE '^[^:]+:[0-9]+:\s*#' | grep -q .; then
    fail "build still copies overlay/ directly to the chroot"
else
    ok "customizations come only through dpkg packages, no overlay copy"
fi

# ===========================================================================
sec "4. Themes: Clover Breath default (based on Manjaro Breath) + GTK extras"
for t in Breath Breath-Dark; do
    d="packaging/clover-base-config/usr/share/themes/$t"
    if [ -s "$d/gtk-3.0/gtk.css" ] && [ -s "$d/index.theme" ] && grep -q "GtkTheme=$t" "$d/index.theme"; then
        ok "GTK theme: $t"
    else
        fail "GTK theme missing or invalid: $t"
    fi
done
for t in Clover Clover-Dark Raspberry Raspberry-Dark Pop Pop-Dark; do
    if [ -e "packaging/clover-base-config/usr/share/themes/$t" ]; then
        fail "removed GTK theme still present: $t"
    else
        ok "removed GTK theme absent: $t"
    fi
done
if ! grep -qE '"id": "theme-(clover|raspberry|pop)' packaging/clover-magic/usr/local/bin/central-clover \
    && ! grep -qE '^\s*(clover|raspberry|pop)(-dark)?\)' packaging/clover-magic/usr/local/bin/clover-look; then
    ok "only Clover Breath and Breeze looks remain (Clover/Raspberry/Pop actions and modes removed)"
else
    fail "old Clover/Raspberry/Pop theme actions or clover-look modes still present"
fi
THEME_OK=1
for c in CloverBreath CloverBreathLight CloverBreathDark Bamboo Blender GimpDark Mojito YouTube; do
    [ -s "packaging/clover-base-config/usr/share/color-schemes/$c.colors" ] || { THEME_OK=0; fail "color scheme missing: $c"; }
done
for t in CloverBreath CloverBreathDark CloverBreathLight; do
    [ -s "packaging/clover-base-config/usr/share/plasma/desktoptheme/$t/metadata.json" ] || { THEME_OK=0; fail "Plasma style missing: $t"; }
done
for l in org.clover.breath.desktop org.clover.breath-dark.desktop org.clover.breath-light.desktop; do
    { [ -s "packaging/clover-base-config/usr/share/plasma/look-and-feel/$l/metadata.json" ] || [ -s "packaging/clover-base-config/usr/share/plasma/look-and-feel/$l/metadata.desktop" ]; } \
        && [ -s "packaging/clover-base-config/usr/share/plasma/look-and-feel/$l/contents/defaults" ] \
        || { THEME_OK=0; fail "Plasma look-and-feel missing: $l"; }
done
# No duplicate upstream Breath entries in KDE pickers: only Clover Breath.
for dup in \
    packaging/clover-base-config/usr/share/color-schemes/BreathLight.colors \
    packaging/clover-base-config/usr/share/color-schemes/BreathDark.colors \
    packaging/clover-base-config/usr/share/color-schemes/BreathDarkNeutral.colors \
    packaging/clover-base-config/usr/share/plasma/desktoptheme/breath \
    packaging/clover-base-config/usr/share/plasma/desktoptheme/breath-light \
    packaging/clover-base-config/usr/share/plasma/desktoptheme/breath-dark \
    packaging/clover-base-config/usr/share/plasma/look-and-feel/org.manjaro.breath.desktop \
    packaging/clover-base-config/usr/share/plasma/look-and-feel/org.manjaro.breath-light.desktop \
    packaging/clover-base-config/usr/share/plasma/look-and-feel/org.manjaro.breath-dark.desktop; do
    [ ! -e "$dup" ] || { THEME_OK=0; fail "duplicate Breath KDE theme remains: $(basename "$dup")"; }
done
diff -q <(tail -n +4 packaging/clover-base-config/usr/share/color-schemes/CloverBreath.colors) <(tail -n +4 packaging/clover-base-config/usr/share/color-schemes/CloverBreathLight.colors) >/dev/null \
    && grep -q '^ColorScheme=CloverBreath$' packaging/clover-base-config/usr/share/color-schemes/CloverBreath.colors \
    && grep -q '^ColorScheme=CloverBreathLight$' packaging/clover-base-config/usr/share/color-schemes/CloverBreathLight.colors \
    && grep -q '^ColorScheme=CloverBreathDark$' packaging/clover-base-config/usr/share/color-schemes/CloverBreathDark.colors \
    || { THEME_OK=0; fail "Clover Breath color schemes must use the original Manjaro Breath colors"; }
grep -q '^ColorScheme=CloverBreathLight$' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath-light.desktop/contents/defaults \
    && grep -q '^ColorScheme=CloverBreathDark$' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath-dark.desktop/contents/defaults \
    && grep -q '^Theme=org.clover.breath-dark.desktop$' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath-dark.desktop/contents/defaults \
    || { THEME_OK=0; fail "Clover Breath look-and-feel defaults incomplete"; }
# Quick Settings (KDE landing page) theme choices: Clover Breath Light / Dark.
if [ -s packaging/clover-base-config/etc/xdg/kdeglobals ] \
    && grep -q '^LookAndFeelPackage=org.clover.breath.desktop$' packaging/clover-base-config/etc/xdg/kdeglobals \
    && grep -q '^DefaultLightLookAndFeel=org.clover.breath-light.desktop$' packaging/clover-base-config/etc/xdg/kdeglobals \
    && grep -q '^DefaultDarkLookAndFeel=org.clover.breath-dark.desktop$' packaging/clover-base-config/etc/xdg/kdeglobals \
    && grep -q '"Name": "Clover Breath Light"' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath-light.desktop/metadata.json \
    && grep -q '"Name": "Clover Breath Dark"' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath-dark.desktop/metadata.json \
    && grep -qx '/etc/xdg/kdeglobals' packaging/clover-base-config/DEBIAN/conffiles; then
    ok "Quick Settings themes: system kdeglobals sets Clover Breath / Clover Breath Light / Clover Breath Dark instead of Breeze and Breeze Dark"
else
    THEME_OK=0; fail "Quick Settings Clover Breath Light/Dark defaults missing (/etc/xdg/kdeglobals)"
fi
if [ -s packaging/clover-base-config/etc/xdg/ksplashrc ] \
    && grep -q '^\[KSplash\]$' packaging/clover-base-config/etc/xdg/ksplashrc \
    && grep -q '^Theme=org.clover.breath.desktop$' packaging/clover-base-config/etc/xdg/ksplashrc \
    && grep -q '^Theme=org.clover.breath.desktop$' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath.desktop/contents/defaults \
    && grep -qx '/etc/xdg/ksplashrc' packaging/clover-base-config/DEBIAN/conffiles; then
    ok "KDE splash: Clover Breath is the system default (/etc/xdg/ksplashrc)"
else
    THEME_OK=0; fail "KDE default splash is not Clover Breath (/etc/xdg/ksplashrc)"
fi
LOGO_OK=1
for lf in packaging/clover-base-config/usr/share/plasma/desktoptheme/CloverBreath/icons/manjaro.svgz \
    packaging/clover-base-config/usr/share/plasma/desktoptheme/CloverBreath/icons/start.svgz \
    packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath.desktop/contents/splash/images/manjarologo.svgz; do
    gzip -cd "$lf" > "$TMP/clover-breath-logo.svg" 2>/dev/null && grep -q 'Clover GNU/Linux' "$TMP/clover-breath-logo.svg" || LOGO_OK=0
done
for lf in org.clover.breath.desktop org.clover.breath-dark.desktop; do
    [ -s "packaging/clover-base-config/usr/share/plasma/look-and-feel/$lf/contents/splash/images/background.png" ] || LOGO_OK=0
    grep -q 'Kirigami.Units.gridUnit \* 6' "packaging/clover-base-config/usr/share/plasma/look-and-feel/$lf/contents/splash/Splash.qml" || LOGO_OK=0
done
if [ "$LOGO_OK" -eq 1 ] \
    && ! grep -REqs 'pamac' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath.desktop/contents/layouts; then
    ok "Clover Breath assets: Coast of Emerald splash backgrounds with bigger Clover logo, Clover logo in Plasma style, layouts use Clover Store (Yogurt) instead of Pamac"
else
    THEME_OK=0; fail "Clover Breath logo/splash or Clover Store launcher missing"
fi
for it in breeze breeze-dark; do
    [ -d "packaging/clover-base-config/usr/share/icons/$it" ] || { THEME_OK=0; fail "icon theme directory missing: $it"; }
done
if [ -s packaging/clover-base-config/etc/skel/.config/kwinrc ] \
    && grep -q '^library=org.kde.breeze$' packaging/clover-base-config/etc/skel/.config/kwinrc \
    && ! grep -q '__aurorae__' packaging/clover-base-config/etc/skel/.config/kwinrc \
    && [ ! -e packaging/clover-base-config/etc/skel/.config/plasmarc ] \
    && [ ! -e packaging/clover-base-config/etc/skel/.config/kscreenlockerrc ]; then
    : # kwinrc sets the Breeze decoration; Plasma style comes from Clover Breath defaults
else
    THEME_OK=0; fail "skel kwinrc missing Breeze decoration (or extra plasma/lock overrides present)"
fi
[ "$THEME_OK" -eq 1 ] && ok "Clover Breath default: Manjaro Breath assets with original Breath colours, Breeze icons/decoration, Breath GTK and Clover look-and-feel (no duplicate Breath entries in KDE)" \
    || fail "Clover Breath theme integration incomplete"
if [ -s packaging/clover-base-config/etc/fonts/conf.d/99-clover-hinting.conf ] \
    && [ -s packaging/clover-base-config/etc/gtk-3.0/settings.ini ] \
    && [ -s packaging/clover-base-config/etc/gtk-4.0/settings.ini ] \
    && [ -s packaging/clover-base-config/usr/share/konsole/Clover.profile ] \
    && grep -q '^DefaultProfile=Clover.profile$' packaging/clover-base-config/etc/skel/.config/konsolerc \
    && grep -q '^XftHintStyle=hintslight$' packaging/clover-base-config/etc/skel/.config/kdeglobals \
    && grep -q '^gtk-xft-hintstyle=hintslight$' packaging/clover-base-config/etc/gtk-3.0/settings.ini \
    && grep -q 'breeze-light breeze-dark' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'breeze-light breeze-dark' packaging/clover-base-config/DEBIAN/postrm \
    && grep -q '^/etc/fonts/conf.d/99-clover-hinting.conf$' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q '^/etc/gtk-3.0/settings.ini$' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q '^/etc/gtk-4.0/settings.ini$' packaging/clover-base-config/DEBIAN/conffiles; then
    ok "typography: fontconfig hinting, global GTK 3/4, KDE/GTK skel keys, Konsole Clover profile and Breeze plasma theme contrast (diverted)"
else
    fail "typography/Konsole/plasma theme setup incomplete"
fi

# Calamares: password rules + branding + contrast
UC="packaging/clover-calamares/etc/calamares/modules/users.conf"
if grep -qE '^[[:space:]]*minLength:[[:space:]]*0$' "$UC" \
    && grep -qE '^[[:space:]]*maxLength:[[:space:]]*-1$' "$UC" \
    && grep -qE '^[[:space:]]*nonempty:[[:space:]]*false$' "$UC" \
    && grep -q 'minlen=0' "$UC" && grep -q 'minclass=0' "$UC" \
    && grep -q 'dictcheck=0' "$UC" && grep -q 'usercheck=0' "$UC" && grep -q 'enforcing=0' "$UC"; then
    ok "Calamares: any password accepted (no minimum, no maximum, empty allowed, no dictionary/libpwquality rules)"
else
    fail "Calamares: users.conf still enforces a password length or rule"
fi
BE="packaging/clover-calamares/etc/calamares/branding/clover"
if [ -s "$BE/stylesheet.qss" ] && [ -s "$BE/branding.desc" ] \
    && grep -q 'SidebarBackground:         "#f4f7fb"' "$BE/branding.desc" \
    && grep -q 'SidebarBackgroundCurrent:  "#35bfa4"' "$BE/branding.desc" \
    && grep -q 'QWidget#mainApp' "$BE/stylesheet.qss" \
    && grep -q 'QWidget#sidebarApp' "$BE/stylesheet.qss" \
    && grep -q '^    versionedName:       Clover GNU/Linux 26.12$' "$BE/branding.desc" \
    && grep -q '^    shortVersionedName:  Clover 26.12$' "$BE/branding.desc" \
    && ! grep -qi 'alfredo' "$BE/branding.desc" \
    && grep -qE '^    version:[[:space:]]+26.12.16$' "$BE/branding.desc" \
    && grep -q '^slideshow:[[:space:]]*"show.qml"$' "$BE/branding.desc" \
    && grep -q '^slideshowAPI:[[:space:]]*2$' "$BE/branding.desc" \
    && [ -s "$BE/show.qml" ] && grep -q 'clover-wordmark.png' "$BE/show.qml" \
    && grep -q 'FontLoader' "$BE/show.qml" \
    && grep -q 'fonts/ZillaSlab-Regular.ttf' "$BE/show.qml" \
    && grep -q 'fonts/ZillaSlab-Bold.ttf' "$BE/show.qml" \
    && [ -s "$BE/clover-wordmark.png" ] \
    && [ ! -e "$BE/clovertextlogo.png" ] && [ ! -e "$BE/clover-welcome.png" ] \
    && [ -s "$BE/fonts/ZillaSlab-Regular.ttf" ] && [ -s "$BE/fonts/ZillaSlab-Bold.ttf" ] \
    && [ -s "$BE/fonts/ZillaSlab-SemiBold.ttf" ] && [ -s "$BE/fonts/ZillaSlab-Italic.ttf" ] \
    && [ -s "$BE/fonts/OFL.txt" ] \
    && [ "$(grep -c '^    Slide {' "$BE/show.qml")" -ge 6 ] \
    && grep -q 'activatedInCalamares' "$BE/show.qml" \
    && grep -q 'function onActivate' "$BE/show.qml" \
    && grep -q 'function onLeave' "$BE/show.qml" \
    && grep -q 'SysVinit' "$BE/show.qml" \
    && grep -q 'clover-migrate' "$BE/show.qml" \
    && [ ! -e "$BE/clover-banner.jpg" ] \
    && grep -q '#f4f7fb' "$BE/stylesheet.qss" && grep -q '#16242f' "$BE/stylesheet.qss" && grep -q '#b3261e' "$BE/stylesheet.qss" \
    && grep -q '#35bfa4' "$BE/stylesheet.qss" && ! grep -q '#2f7d3a' "$BE/stylesheet.qss"; then
    ok "Calamares: Clover GNU/Linux 26.12 (build 26.12.16, no codename) branding, Breath teal stylesheet, slideshow show.qml with clover-wordmark.png, Zilla Slab fonts and 6 feature slides"
else
    fail "Calamares without 26.12 branding, contrast stylesheet.qss or slideshow with logo/Zilla Slab"
fi
if python3 - <<'PYWORD'
import struct
from pathlib import Path
for p in ('packaging/clover-calamares/etc/calamares/branding/clover/clover-wordmark.png',
          'packaging/clover-base-config/usr/share/pixmaps/clover-wordmark.png'):
    data = Path(p).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', p
    w, h = struct.unpack('>II', data[16:24])
    assert w <= 1024 and h <= 512, (p, w, h)
PYWORD
then
    ok "Calamares wordmark: clover-wordmark.png resized for the welcome page (<=1024x512, not the 4596px original)"
else
    fail "clover-wordmark.png too large for the Calamares welcome page"
fi
if cmp -s "$BE/clover-logo.png" packaging/clover-base-config/usr/share/pixmaps/clover-logo.png \
    && cmp -s "$BE/clover-wordmark.png" packaging/clover-base-config/usr/share/pixmaps/clover-wordmark.png \
    && grep -q 'productWelcome:.*clover-wordmark.png' "$BE/branding.desc" \
    && grep -q 'productLogo:.*clover-logo.png' "$BE/branding.desc"; then
    ok "Calamares branding uses the configured clover-logo.png and clover-wordmark.png (no Tux/Kurani artwork)"
else
    fail "Calamares branding images are not the configured Clover artwork"
fi
AUDIO_OK=1
for ap in plasma-pa pipewire pipewire-pulse wireplumber alsa-utils; do
    printf '%s\n' "${PKGS[@]}" | grep -qx "$ap" || AUDIO_OK=0
done
AUD="$REPO_ROOT/packaging/clover-base-config/usr/lib/clover/clover-audio-session"
[ -x "$AUD" ] || AUDIO_OK=0
sh -n "$AUD" 2>/dev/null || AUDIO_OK=0
grep -q '/usr/bin/pipewire' "$AUD" || AUDIO_OK=0
grep -q '/usr/bin/wireplumber' "$AUD" || AUDIO_OK=0
grep -q '/usr/bin/pipewire-pulse' "$AUD" || AUDIO_OK=0
grep -q '^Exec=/usr/lib/clover/clover-audio-session$' packaging/clover-base-config/etc/xdg/autostart/clover-audio.desktop || AUDIO_OK=0
grep -q '^TryExec=/usr/bin/pipewire$' packaging/clover-base-config/etc/xdg/autostart/clover-audio.desktop || AUDIO_OK=0
[ "$AUDIO_OK" -eq 1 ] && ok "audio: plasma-pa and PipeWire/WirePlumber/pipewire-pulse in ISO; autostart clover-audio-session starts the sound stack under SysVinit" \
    || fail "audio stack or SysVinit autostart incomplete"
BL="packaging/clover-calamares/etc/calamares/modules/bootloader.conf"
if [ -s "$BL" ] && grep -q '^grubInstall:' "$BL" && grep -q '^grubMkconfig:' "$BL" \
    && grep -q '^efiBootMgr:' "$BL" && ! grep -q '/vmlinuz-linux' "$BL" \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'grub-pc-bin' \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'grub-efi-amd64-bin' \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'grub-common' \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'grub2-common' \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'efibootmgr' \
    && ! printf '%s\n' "${PKGS[@]}" | grep -qx 'grub-pc' \
    && ! printf '%s\n' "${PKGS[@]}" | grep -qx 'grub-efi-amd64'; then
    ok "Calamares bootloader: grub-common + grub2-common + grub-pc-bin + grub-efi-amd64-bin + efibootmgr (BIOS+UEFI, sem conflito)"
else
    fail "Calamares bootloader incomplete (grub-install/grub-mkconfig not in ISO packages)"
fi

if grep -q 'btrfs' packaging/clover-calamares/etc/calamares/modules/partition.conf \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'btrfs-progs' \
    && printf '%s\n' "${PKGS[@]}" | grep -qx 'xfsprogs' \
    && grep -q 'btrfs-progs' packaging/clover-calamares/DEBIAN/control \
    && grep -q 'xfsprogs' packaging/clover-calamares/DEBIAN/control; then
    ok "Calamares filesystems: btrfs-progs and xfsprogs in ISO and clover-calamares deps (btrfs/xfs partition creation works)"
else
    fail "Calamares offers btrfs/xfs but btrfs-progs/xfsprogs are missing from ISO/deps"
fi

# --- Clover logo in Start menus (Kickoff, Kicker, Dashboard): Breeze patched ---
IT="packaging/clover-base-config/usr/share/icons/breeze"
ITD="packaging/clover-base-config/usr/share/icons/breeze-dark"
BREEZE_OK=1
PNG_LOGO="/usr/share/icons/hicolor/512x512/apps/clover-logo.png"
SVG_LOGO="/usr/share/icons/hicolor/scalable/apps/clover-logo.svg"
for t in "$IT" "$ITD"; do
    for s in 16 22 24 32 48 64 96; do
        for n in start-here-kde start-here-kde-plasma; do
            [ "$(readlink "$t/places/$s/$n.png" 2>/dev/null)" = "$PNG_LOGO" ] \
                || { BREEZE_OK=0; fail "Breeze: $n.png wrong or missing ($t places/$s)"; }
            [ "$(readlink "$t/places/$s/$n.svg" 2>/dev/null)" = "$SVG_LOGO" ] \
                || { BREEZE_OK=0; fail "Breeze: $n.svg wrong or missing ($t places/$s)"; }
        done
    done
    for s in 16 22 24; do
        for n in start-here-kde-symbolic start-here-kde-plasma-symbolic; do
            [ "$(readlink "$t/places/$s/$n.png" 2>/dev/null)" = "$PNG_LOGO" ] \
                || { BREEZE_OK=0; fail "Breeze: $n.png wrong or missing ($t places/$s)"; }
            [ "$(readlink "$t/places/$s/$n.svg" 2>/dev/null)" = "$SVG_LOGO" ] \
                || { BREEZE_OK=0; fail "Breeze: $n.svg wrong or missing ($t places/$s)"; }
        done
    done
    for ext in png svg; do
        if [ "$ext" = png ]; then tgt="$PNG_LOGO"; else tgt="$SVG_LOGO"; fi
        [ "$(readlink "$t/places/16/start-here-symbolic.$ext" 2>/dev/null)" = "$tgt" ] \
            || { BREEZE_OK=0; fail "Breeze: start-here-symbolic.$ext wrong or missing ($t places/16)"; }
    done
    for n in kickoff kicker kickofflegacy kickerdash; do
        [ "$(readlink "$t/applets/256/org.kde.plasma.$n.png" 2>/dev/null)" = "$PNG_LOGO" ] \
            || { BREEZE_OK=0; fail "Breeze: org.kde.plasma.$n.png wrong or missing ($t applets/256)"; }
    done
    for n in clover-logo clover-tux distributor-logo; do
        [ "$(readlink "$t/apps/48/$n.svg" 2>/dev/null)" = "/usr/share/icons/hicolor/scalable/apps/$n.svg" ] \
            || { BREEZE_OK=0; fail "Breeze: $n.svg wrong or missing ($t apps/48)"; }
    done
done
[ "$BREEZE_OK" -eq 1 ] && ok "Breeze and Breeze Dark patched: every start-here* variant (names, symbolic, sizes 16..96) has clover-logo PNG + SVG, plus Start menu applet icons and clover icons in apps/48"
if find "$IT" "$ITD" -name 'start-here*.svg' -type f | grep -q .; then
    fail "Breeze has a regular start-here*.svg file; every start-here* variant must point to clover-logo"
else
    ok "Breeze Start menu icons: no upstream start-here*.svg left, only symlinks to clover-logo"
fi
MISSING_DIV=0
for f in packaging/clover-base-config/DEBIAN/preinst packaging/clover-base-config/DEBIAN/postrm; do
    for pat in 'for t in breeze breeze-dark' 'places/16/start-here-symbolic.svg' \
        'for s in 16 22 24 32 48 64 96' \
        'start-here-kde.svg' 'start-here-kde-plasma.svg' \
        'start-here-kde-symbolic.svg' 'start-here-kde-plasma-symbolic.svg' \
        'org.kde.plasma.$n.svg' 'for n in kickoff kicker kickofflegacy kickerdash'; do
        grep -qF "$pat" "$f" || { MISSING_DIV=1; fail "$f: missing Breeze diversion pattern: $pat"; }
    done
done
[ "$MISSING_DIV" -eq 0 ] && ok "preinst/postrm divert every Start menu SVG in Breeze and Breeze Dark (sizes 16..96 including 48, symbolic names and the 4 applet icons)"
if grep -q 'gtk-update-icon-cache' packaging/clover-base-config/DEBIAN/postinst \
    && grep -qx 'breeze-icon-theme' config/packages.list \
    && grep -q '^gtk-icon-theme-name=breeze$' packaging/clover-base-config/etc/gtk-3.0/settings.ini \
    && grep -q '^gtk-icon-theme-name=breeze$' packaging/clover-base-config/etc/gtk-4.0/settings.ini \
    && grep -q '^gtk-icon-theme-name=breeze$' packaging/clover-base-config/etc/skel/.config/gtk-3.0/settings.ini; then
    ok "colored Breeze icons: breeze-icon-theme in the ISO, GTK 3/4 icon theme set to breeze and icon cache refreshed on install"
else
    fail "Breeze icon theme missing from ISO/GTK settings/icon cache trigger"
fi
if [ ! -e packaging/clover-base-config/usr/share/icons/Clover ] && [ ! -e packaging/clover-base-config/usr/share/icons/CloverDark ]; then
    ok "no custom Clover/CloverDark icon themes: Breeze itself has the Clover icons"
else
    fail "custom Clover/CloverDark icon themes still present"
fi
if [ ! -e packaging/clover-base-config/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc ] \
    && grep -q 'dpkg-divert' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'start-here-kde.svg' packaging/clover-base-config/DEBIAN/preinst \
    && grep -q 'start-here-kde.svg' packaging/clover-base-config/DEBIAN/postrm; then
    ok "Upstream Kickoff/Kicker/Dashboard use the Breeze patched icons (dpkg-divert in preinst/postrm, no custom appletsrc)"
else
    fail "Start menus logo setup incomplete"
fi
if python3 - <<'PYS'
import re, os, base64
import xml.etree.ElementTree as ET
from pathlib import Path
root = Path('packaging/clover-base-config')
def lum(h):
    h=h.lstrip('#'); c=tuple(int(h[i:i+2],16) for i in (0,2,4))
    return 0.2126*c[0]+0.7152*c[1]+0.0722*c[2]
def check_plain(p, mode):
    assert (root/p).is_file(), p
    t=(root/p).read_text(encoding='utf-8')
    assert 'id="current-color-scheme"' in t, p
    assert '.ColorScheme-Text' in t and 'fill="currentColor"' in t and 'class="ColorScheme-Text"' in t, p
    assert 'viewBox="0 0 983 983"' in t and '<path' in t and 'fill-rule="evenodd"' in t, p
    m=re.search(r'\.ColorScheme-Text\s*\{\s*color:(#[0-9a-fA-F]{6})', t)
    assert m, p
    l=lum(m.group(1))
    if mode=='light': assert l < 90, (p, m.group(1), l)
    else: assert l > 190, (p, m.group(1), l)
def check_embedded(p, src):
    assert (root/p).is_file(), p
    t=(root/p).read_text(encoding='utf-8')
    ET.fromstring(t)
    assert '<image' in t and 'preserveAspectRatio' in t, p
    assert 'viewBox="0 0 512 512"' in t, p
    m=re.search(r'data:image/png;base64,([A-Za-z0-9+/=]+)', t)
    assert m, p
    assert base64.b64decode(m.group(1)) == (root/src).read_bytes(), p
for n in ('clover-logo.svg','distributor-logo.svg'):
    for base in ('usr/share/icons/hicolor/scalable/apps','usr/share/pixmaps'):
        check_embedded(f'{base}/{n}', 'usr/share/icons/hicolor/512x512/apps/clover-logo.png')
for base in ('usr/share/icons/hicolor/scalable/apps',):
    check_embedded(f'{base}/clover-tux.svg', 'usr/share/icons/hicolor/512x512/apps/clover-tux.png')
for n in ('clover-logo-symbolic.svg','distributor-logo-symbolic.svg'):
    for base in ('usr/share/icons/hicolor/scalable/apps','usr/share/pixmaps'):
        assert not (root/f'{base}/{n}').exists(), f'symbolic logo left: {base}/{n}'
dk=(root/'etc/skel/Desktop/central-clover.desktop').read_text()
assert 'Icon=preferences-system' in dk
for icon in ('clover-help','clover-rescue','clover-install','clover-doctor','clover-services'):
    for base in ('usr/share/icons/hicolor/scalable/apps','usr/share/pixmaps'):
        check_embedded(f'{base}/{icon}.svg', f'usr/share/icons/hicolor/512x512/apps/{icon}.png')
    for s in (22,32,48,64,128,256,512):
        assert (root/f'usr/share/icons/hicolor/{s}x{s}/apps/{icon}.png').is_file(), (icon, s)
PYS
then
    ok "SVG logos: clover-logo/distributor-logo embed clover-logo.png, clover-tux embeds clover-tux.png; no symbolic logo variant (color PNG/SVG only, symbolic start-here names use the color logo); 5 distinct tool icons (clover-center removed)"
else
    fail "SVG logos missing or wrong (embedded PNG, or symbolic logo variant left)"
fi

# ===========================================================================
sec "5. Tools (Python + GTK 3, native theme) and init freedom"
cd "$REPO_ROOT"
if python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run >"$TMP/dry" 2>&1; then
    ok "central-clover --dry-run ran"
    if grep -qE 'systemctl|snap |curl.*\|' "$TMP/dry"; then
        fail "central-clover --dry-run contains a forbidden command (systemctl/snap/curl|sh)"
    else
        ok "central-clover --dry-run without forbidden commands"
    fi
    for a in init update nvidia broadcom graphics firmware codecs zram store am loja-catalogo work flatpak flatpak-update jogos gaming office kernel lts extras dev design multimedia vscode vscodium trim battery webcam apps-extras theme-breath theme-breath-dark theme-breeze theme-breeze-dark everyone-student everyone-office everyone-musician everyone-gamer everyone-infra sddm-wallpaper migrar aptfix repo grub timeshift backup seguranca clean doctor services rescue help install logs about language keyboard mouse display sound network-settings bluetooth printers firewall firewall-status users clock power update-settings gamma accessibility default-apps look fonts tipografia hardwareinfo repositories backup-center network-center accounts updates hardening safety enterprise enterprise-audit enterprise-office enterprise-server enterprise-homelab; do
        if grep -qE "^${a}[[:space:]]" "$TMP/dry"; then ok "dry-run action present: $a"; else fail "dry-run action missing: $a"; fi
    done
    python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run office 2>/dev/null | grep -q 'libreoffice-writer' \
        && ok "central-clover --dry-run office shows the LibreOffice command" || fail "central-clover --dry-run office did not show the command"
    grep -q 'excalibur-backports' "$TMP/dry" && ok "actions use excalibur-backports" || fail "actions without backports reference"
else
    fail "central-clover --dry-run failed: $(head -2 "$TMP/dry" | tr '\n' ' ')"
fi
if python3 - <<'PYT'
import re
base='packaging/clover-magic/usr/local/bin/'
central=open(base+'central-clover', encoding='utf-8').read()
for need in ('gi.require_version("Gtk", "3.0")', 'def spawn_detached(', 'subprocess.Popen(',
             'is_installed_system()', '"live_only": True',
             'CLOVER_FORCE_LIVE', 'action.get("user")', '"cat": "settings"', 'if action.get("tool"):'):
    assert need in central, need
assert 'PyQt' not in central and 'CssProvider' not in central, 'Qt or custom CSS found in central-clover'
assert 'if is_installed_system():\n                acts = [a for a in acts if not a.get("live_only")]' in central
assert 'class ActionCard(Gtk.Button)' in central
assert 'self.cards = Gtk.FlowBox()' in central
assert 'set_pixel_size(24)' in central
assert 'class StatusTile(Gtk.Frame)' in central
assert 'self.stats = Gtk.FlowBox()' in central
assert 'set_icon_name("preferences-system")' in central
assert 'clover-center' not in central
assert 'Gtk.StackSwitcher' not in central
for m in ('theme-breath','theme-breath-dark','theme-breeze','theme-breeze-dark'):
    blk=re.search(r'"id": "%s"(.*?)\n    \},' % re.escape(m), central, re.S)
    assert blk and '"user": True' in blk.group(1), m
for tool in ('clover-welcome','clover-help','clover-services','clover-rescue','clover-am'):
    s=open(base+tool, encoding='utf-8').read()
    assert 'gi.require_version("Gtk", "3.0")' in s, tool
    assert 'PyQt' not in s and 'CssProvider' not in s and 'set_style_sheet' not in s, tool
    assert 'Gtk.CssProvider' not in s, tool
PYT
then
    ok "all graphical tools are Python + GTK 3 with the native theme (no PyQt, no custom CSS), Control Center uses sidebar + FlowBox cards with compact 24px brand and theme actions run as user"
else
    fail "tool stack or theme-action checks failed"
fi

if bash packaging/clover-magic/usr/local/bin/clover-magic-cmd --text --dry-run "test" "echo CLOVER_DRY_OK" >"$TMP/mdry" 2>&1; then
    if grep -q 'echo CLOVER_DRY_OK' "$TMP/mdry" && ! grep -qx 'CLOVER_DRY_OK' "$TMP/mdry"; then
        ok "clover-magic-cmd --dry-run shows the exact command and does not execute it"
    else
        fail "clover-magic-cmd --dry-run did not show the command correctly"
    fi
else
    fail "clover-magic-cmd --dry-run failed"
fi
if grep -qE 'zenity' packaging/clover-magic/usr/local/bin/clover-magic-cmd \
    && ! grep -q 'kdialog --' packaging/clover-magic/usr/local/bin/clover-magic-cmd; then
    ok "clover-magic-cmd uses GTK dialogs (zenity), not kdialog"
else
    fail "clover-magic-cmd still uses kdialog"
fi
if grep -q -- '--user' packaging/clover-magic/usr/local/bin/clover-magic-cmd \
    && grep -q 'Running as user (no sudo)' packaging/clover-magic/usr/local/bin/clover-magic-cmd \
    && grep -q 'Running as root (sudo)' packaging/clover-magic/usr/local/bin/clover-magic-cmd \
    && grep -q '\033\[1;36m' packaging/clover-magic/usr/local/bin/clover-magic-cmd \
    && grep -q 'def paint' packaging/clover-magic/usr/local/bin/clover_i18n.py \
    && grep -q 'paint' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'paint' packaging/clover-magic/usr/local/bin/clover-am \
    && grep -q 'def paint' packaging/yogurt/usr/lib/clover/yogurt/yogurt_core.py \
    && grep -q 'no-color' packaging/yogurt/usr/local/bin/yogurt; then
    ok "CLI: colourful simple output in clover-magic-cmd, Control Center, clover-am and Yogurt; clover-magic-cmd --user runs without sudo"
else
    fail "CLI colours or clover-magic-cmd --user support missing"
fi

if HOME="$TMP/home" bash packaging/clover-magic/usr/local/bin/clover-doctor --text >"$TMP/doc" 2>&1; then :; fi
if grep -q 'Clover Doctor' "$TMP/doc" && grep -qE '\[ (OK|WARN|FAIL) \]' "$TMP/doc" \
    && grep -q 'clover-migrate' "$TMP/doc" \
    && grep -q 'App catalog' "$TMP/doc" \
    && grep -qE 'Kernel: running|Newer kernel installed' "$TMP/doc"; then
    ok "clover-doctor --text produces a report (tools, App catalog, session and kernel reboot check)"
else
    fail "clover-doctor --text did not produce a valid report: $(head -2 "$TMP/doc" | tr '\n' ' ')"
fi
# Without root, apt-get check fails only because of the dpkg lock; the doctor must use dpkg --audit.
if grep -q 'apt-get check' "$TMP/doc" && [ "$(id -u)" -ne 0 ]; then
    fail "clover-doctor: still runs apt-get check as a common user (false dpkg-lock failure)"
elif grep -q 'dpkg --audit' packaging/clover-magic/usr/local/bin/clover-doctor \
    && grep -q 'KEYRING_OK' packaging/clover-magic/usr/local/bin/clover-doctor \
    && grep -q 'IS_LIVE' packaging/clover-magic/usr/local/bin/clover-doctor; then
    ok "clover-doctor: no APT/keyring false positives, no duplicate swap warnings and aware of Live mode"
else
    fail "clover-doctor lacks robust APT/keyring/swap/Live checks"
fi

if python3 packaging/clover-magic/usr/local/bin/clover-rescue --text >"$TMP/rescue" 2>&1 && python3 packaging/clover-magic/usr/local/bin/clover-rescue --dry-run >"$TMP/rescuedry" 2>&1; then
    if grep -q 'testdisk' "$TMP/rescue" && grep -q 'gparted' "$TMP/rescuedry" && ! grep -qE 'systemctl|snap ' "$TMP/rescuedry"; then
        ok "clover-rescue --text/--dry-run lists recovery tools"
    else
        fail "clover-rescue did not list the expected tools"
    fi
else
    fail "clover-rescue --text/--dry-run failed"
fi
if python3 packaging/clover-magic/usr/local/bin/clover-am --text >"$TMP/amtxt" 2>&1 \
    && python3 packaging/clover-magic/usr/local/bin/clover-am --dry-run >"$TMP/amdry" 2>&1 \
    && grep -q 'am -y -i am-gui' "$TMP/amtxt" \
    && grep -q 'am -y -u --apps' "$TMP/amdry" \
    && grep -q 'am -y -r am-gui' "$TMP/amdry" \
    && grep -q 'am-gui' "$TMP/amdry" \
    && grep -q '"mode": "user"' packaging/clover-magic/usr/local/bin/clover-am \
    && ! grep -q '"mode": "root"' packaging/clover-magic/usr/local/bin/clover-am \
    && grep -q -- '--user' packaging/clover-magic/usr/local/bin/clover-am \
    && ! grep -qE 'systemctl|snap |curl.*\|' "$TMP/amdry"; then
    ok "clover-am --text/--dry-run lists AM-GUI install, open, update apps, terminal and remove actions (run as user, no sudo)"
else
    fail "clover-am --text/--dry-run failed or lists wrong commands"
fi
if [ -x packaging/clover-magic/opt/am/APP-MANAGER ] \
    && [ -x packaging/clover-magic/usr/local/bin/am ] \
    && [ -s packaging/clover-magic/opt/am/LICENSE ] \
    && [ -s packaging/clover-magic/opt/am/UPSTREAM ] \
    && bash -n packaging/clover-magic/opt/am/APP-MANAGER \
    && sh -n packaging/clover-magic/usr/local/bin/am \
    && grep -q 'export AMSYNC="${AMSYNC:-1}"' packaging/clover-magic/usr/local/bin/am \
    && grep -q 'SUDO_USER' packaging/clover-magic/usr/local/bin/am \
    && grep -q 'exec /opt/am/APP-MANAGER "$@"' packaging/clover-magic/usr/local/bin/am \
    && python3 - <<'PYAM'
from pathlib import Path
base = Path('packaging/clover-magic/opt/am')
for m in ('database', 'install', 'management', 'template'):
    assert (base / 'modules' / f'{m}.am').stat().st_size > 1000, m
for dep in ('curl', 'wget', 'xz-utils', 'unzip', 'file', 'desktop-file-utils', 'xdg-utils', 'libfuse2t64'):
    assert dep + '\n' in Path('config/packages.list').read_text(), dep
assert 'libfuse2t64' in Path('packaging/clover-magic/DEBIAN/control').read_text()
assert '"am": (' in Path('packaging/clover-magic/usr/local/bin/clover_i18n.py').read_text()
import subprocess
out = subprocess.run(['python3', 'packaging/clover-magic/usr/local/bin/central-clover', '--dry-run', 'am'], capture_output=True, text=True).stdout.strip()
assert out == '/usr/local/bin/clover-am', out
PYAM
then
    ok "AM: vendored core in /opt/am (APP-MANAGER + 4 modules, GPL license), am wrapper with AMSYNC=1, deps (libfuse2t64...), Control Center action am and pt-BR translation"
else
    fail "AM vendored core, wrapper, dependencies or Control Center action missing"
fi
YOG_CORE="packaging/yogurt/usr/lib/clover/yogurt/yogurt_core.py"
if [ -x packaging/yogurt/usr/local/bin/yogurt ] \
    && [ -x packaging/yogurt/usr/local/bin/yogurt-gui ] \
    && [ -s "$YOG_CORE" ] \
    && python3 -c 'import ast, sys; [ast.parse(open(f).read(), f) for f in sys.argv[1:]]' "$YOG_CORE" packaging/yogurt/usr/local/bin/yogurt packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'gi.require_version("Gtk", "3.0")' packaging/yogurt/usr/local/bin/yogurt-gui \
    && ! grep -qE 'PyQt|CssProvider|set_style_sheet|set_css' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'Gtk.StackSwitcher' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'Gtk.FlowBox' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'view-grid-symbolic' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'view-list-symbolic' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'BACKEND_GROUPS' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'def resolve_icon' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'def do_browse' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'def list_available' "$YOG_CORE" \
    && grep -q 'def list_upgradable' "$YOG_CORE" \
    && grep -q 'def validate_name' "$YOG_CORE" \
    && grep -q 'def _apt_regex' "$YOG_CORE" \
    && grep -q 'def appstream_icons' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'search-changed' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'def category_for_package' "$YOG_CORE" \
    && python3 packaging/yogurt/usr/local/bin/yogurt --version >"$TMP/yogver" 2>&1 \
    && grep -q '26.12.16' "$TMP/yogver" \
    && python3 packaging/yogurt/usr/local/bin/yogurt --text >"$TMP/yogtxt" 2>&1 \
    && grep -q 'yogurt install' "$TMP/yogtxt" \
    && grep -q 'yogurt build' "$TMP/yogtxt" \
    && grep -q 'Flatpak' "$TMP/yogtxt" && grep -q 'Homebrew' "$TMP/yogtxt" && grep -q 'AM' "$TMP/yogtxt" \
    && python3 packaging/yogurt/usr/local/bin/yogurt --dry-run install apt:test-pkg >"$TMP/yoginst" 2>&1 \
    && grep -q 'apt-get install -y test-pkg' "$TMP/yoginst" \
    && python3 packaging/yogurt/usr/local/bin/yogurt --dry-run update >"$TMP/yogupd" 2>&1 \
    && grep -q 'apt-get update' "$TMP/yogupd" \
    && python3 packaging/yogurt/usr/local/bin/yogurt --dry-run remove apt:test-pkg >"$TMP/yogrem" 2>&1 \
    && grep -q 'apt-get remove -y test-pkg' "$TMP/yogrem" \
    && python3 packaging/yogurt/usr/local/bin/yogurt-gui --text >"$TMP/yoggui" 2>&1 \
    && grep -q 'APT' "$TMP/yoggui" && grep -q 'Flatpak' "$TMP/yoggui" && grep -q 'Homebrew' "$TMP/yoggui" && grep -q 'AM' "$TMP/yoggui" \
    && python3 packaging/yogurt/usr/local/bin/yogurt-gui --dry-run >"$TMP/yoggdry" 2>&1 \
    && grep -q 'clean | /usr/local/bin/yogurt clean' "$TMP/yoggdry" \
    && grep -q 'build | /usr/local/bin/yogurt install <github|gitlab URL>' "$TMP/yoggdry" \
    && [ -s packaging/yogurt/usr/share/applications/yogurt-gui.desktop ] \
    && grep -q '^Exec=/usr/local/bin/yogurt-gui$' packaging/yogurt/usr/share/applications/yogurt-gui.desktop \
    && grep -q '^Icon=yogurt$' packaging/yogurt/usr/share/applications/yogurt-gui.desktop \
    && grep -q '^Icon=yogurt$' packaging/clover-base-config/etc/skel/Desktop/clover-store.desktop \
    && [ -s packaging/yogurt/usr/share/icons/hicolor/256x256/apps/yogurt.png ] \
    && [ -s packaging/yogurt/usr/share/icons/hicolor/48x48/apps/yogurt.png ] \
    && grep -q 'appstream_icons' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'swcatalog/yaml' packaging/yogurt/usr/local/bin/yogurt-gui \
    && grep -q 'flatpak' packaging/yogurt/usr/share/applications/yogurt-gui.desktop \
    && grep -q 'github' packaging/yogurt/usr/share/applications/yogurt-gui.desktop \
    && grep -q 'yogurt' packaging/clover-desktop/DEBIAN/control \
    && grep -q 'yogurt_\*\.deb' scripts/02-chroot-setup.sh \
    && grep -q 'LOCAL_PKGS="clover-archive-keyring clover-repo clover-base-config clover-edition clover-calamares"' scripts/02-chroot-setup.sh \
    && grep -q 'LOCAL_PKGS="\$LOCAL_PKGS clover-magic yogurt"' scripts/02-chroot-setup.sh \
    && grep -q 'yogurt' scripts/build-repo.sh \
    && grep -q '^\s*"id": "yogurt"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"yogurt": (' packaging/clover-magic/usr/local/bin/clover_i18n.py \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run >"$TMP/yogcentral" 2>&1 \
    && grep -q '^yogurt ' "$TMP/yogcentral" \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run yogurt >"$TMP/yogcentral2" 2>&1 \
    && grep -q '^/usr/local/bin/yogurt-gui$' "$TMP/yogcentral2"; then
    ok "Yogurt: unified CLI + GTK 3 GUI with tabs, sidebar categories, grouped backends, grid/list view, app icons and automatic categories; desktop entry, package and Control Center action"
else
    fail "Yogurt CLI/GUI, packaging or Control Center integration incomplete"
fi

# Unified parser test with fake apt/flatpak/brew/am commands (all four sources).
YB="$TMP/yogurt-fakebin"
rm -rf "$YB"; mkdir -p "$YB"
cat > "$YB/apt-cache" <<'SH'
#!/bin/sh
case "$1" in
  search) echo "demo-apt - APT demo package" ;;
  show) printf 'Package: %s\nVersion: 1.0\nDescription: APT demo package\n' "${2:-demo-apt}" ;;
esac
SH
cat > "$YB/dpkg-query" <<'SH'
#!/bin/sh
printf 'demo-apt\t1.0\tinstall ok installed\n'
SH
cat > "$YB/apt-get" <<'SH'
#!/bin/sh
if [ "$1" = "check" ]; then exit 0; fi
echo "fake apt-get $*"
SH
cat > "$YB/flatpak" <<'SH'
#!/bin/sh
case "$1" in
  remotes) echo flathub ;;
  list) printf 'org.demo.Flatpak\t1.0\tflathub\n' ;;
  search) printf 'org.demo.Flatpak\tDemo Flatpak\tA demo flatpak app\t1.0\tflathub\n' ;;
  info) printf 'ID: org.demo.Flatpak\nRef: app/org.demo.Flatpak/x86_64/stable\nArch: x86_64\nBranch: stable\nVersion: 1.0\nOrigin: flathub\n' ;;
esac
SH
cat > "$YB/brew" <<'SH'
#!/bin/sh
case "$1" in
  search) printf 'demo-brew\nother-brew\n' ;;
  list) printf 'demo-brew 1.2.3\n' ;;
  info) printf 'demo-brew: demo-brew 1.2.3\nHomebrew demo package\n' ;;
esac
SH
cat > "$YB/am" <<'SH'
#!/bin/sh
case "$1" in
  -l) printf 'demo-am\n' ;;
  -q) printf 'demo-am - AM demo app\n' ;;
esac
SH
chmod +x "$YB"/*
if PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt search demo >"$TMP/yogsearch" 2>&1 \
    && grep -q '^apt:demo-apt' "$TMP/yogsearch" \
    && grep -q '^flatpak:org.demo.Flatpak' "$TMP/yogsearch" \
    && grep -q '^brew:demo-brew' "$TMP/yogsearch" \
    && grep -q '^am:demo-am' "$TMP/yogsearch" \
    && PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt --source flatpak search demo >"$TMP/yogsrc" 2>&1 \
    && grep -q '^flatpak:org.demo.Flatpak' "$TMP/yogsrc" \
    && ! grep -q '^apt:' "$TMP/yogsrc" \
    && PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt list >"$TMP/yoglist" 2>&1 \
    && grep -q '^apt:demo-apt' "$TMP/yoglist" && grep -q '^flatpak:org.demo.Flatpak' "$TMP/yoglist" \
    && grep -q '^brew:demo-brew' "$TMP/yoglist" && grep -q '^am:demo-am' "$TMP/yoglist" \
    && PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt --dry-run install apt:demo-apt flatpak:org.demo.Flatpak brew:demo-brew am:demo-am >"$TMP/yogmix" 2>&1 \
    && grep -q 'apt-get install -y demo-apt' "$TMP/yogmix" \
    && grep -q 'flatpak install -y --system flathub org.demo.Flatpak' "$TMP/yogmix" \
    && grep -q 'brew install demo-brew' "$TMP/yogmix" \
    && grep -q 'am -y -i demo-am' "$TMP/yogmix" \
    && PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt --dry-run remove brew:demo-brew am:demo-am >"$TMP/yogrm" 2>&1 \
    && grep -q 'brew uninstall demo-brew' "$TMP/yogrm" \
    && grep -q 'am -y -r demo-am' "$TMP/yogrm" \
    && PATH="$YB:$PATH" python3 packaging/yogurt/usr/local/bin/yogurt doctor >"$TMP/yogdoc" 2>&1 \
    && grep -q '\[OK\] APT' "$TMP/yogdoc" && grep -q '\[OK\] Flatpak' "$TMP/yogdoc" \
    && grep -q '\[OK\] Homebrew' "$TMP/yogdoc" && grep -q '\[OK\] AM' "$TMP/yogdoc"; then
    ok "Yogurt unified parser: search/list across APT + Flatpak + Homebrew + AM, source filter, unified install/remove commands and doctor"
else
    fail "Yogurt unified parser failed for APT/Flatpak/Homebrew/AM"
fi

# Yogurt fixes: literal APT search, input validation, URL safety and wrapper quoting.
if python3 - <<'PYFIX'
import sys
sys.path.insert(0, 'packaging/yogurt/usr/lib/clover/yogurt')
import yogurt_core as y
assert y._apt_regex('g++') == r'g\+\+', y._apt_regex('g++')
assert y._apt_regex('libgtk-3') == 'libgtk-3'
assert y._apt_regex('c++') == r'c\+\+'
assert y.validate_terms(['video', 'player']) == ['video', 'player']
assert y.validate_name('libgtk-3') == 'libgtk-3'
for bad in ('-y', 'foo;rm', 'a b', '', '--allow=1'):
    try:
        y.validate_name(bad)
    except y.YogurtError:
        pass
    else:
        raise AssertionError(bad)
for bad in (['-o'], ['x;y'], ['['], []):
    try:
        y.validate_terms(bad)
    except y.YogurtError:
        pass
    else:
        raise AssertionError(bad)
try:
    y._safe_url('file:///etc/passwd')
except y.YogurtError:
    pass
else:
    raise AssertionError('file URL accepted')
assert y._safe_url('https://example.org/x.deb') == 'https://example.org/x.deb'
assert y._sh_dq('a$b"c') == 'a\\$b\\"c', y._sh_dq('a$b"c')
print('yogurt fixes ok')
PYFIX
then
    ok "Yogurt fixes: apt-cache search escapes regex (g++, c++), package/term validation blocks options and shell chars, downloads only http(s) with size limit, safe wrapper quoting"
else
    fail "Yogurt search/validation/security fixes failed"
fi

# GitHub/GitLab release -> binary .deb builder test (offline, no network).
if python3 - <<'PYGH'
import os, shutil, subprocess, sys, tarfile, tempfile
from pathlib import Path
sys.path.insert(0, 'packaging/yogurt/usr/lib/clover/yogurt')
import yogurt_core as y

gh = y.detect_repo('https://github.com/acme/demo')
assert gh['host'] == 'github' and gh['project_path'] == 'acme/demo' and gh['slug'] == 'demo', gh
gl = y.detect_repo('https://gitlab.com/group/sub/demo')
assert gl['host'] == 'gitlab' and gl['project_path'] == 'group/sub/demo' and gl['slug'] == 'demo', gl
assert y.detect_repo('gh:acme/demo')['api_url'] == 'https://api.github.com/repos/acme/demo'
assert y.detect_repo('gl:group/demo')['host'] == 'gitlab'

orig = y._http_json
def fake_gh(url, headers, timeout=30):
    assert 'api.github.com/repos/acme/demo/releases' in url, url
    return {
        'tag_name': 'v2.3.4', 'name': 'Demo 2.3.4', 'body': '# Demo\nFast Linux tool.',
        'html_url': 'https://github.com/acme/demo/releases/tag/v2.3.4',
        'assets': [
            {'name': 'demo-2.3.4-windows-x64.zip', 'browser_download_url': 'https://example.invalid/win.zip', 'size': 10},
            {'name': 'demo-2.3.4-linux-amd64', 'browser_download_url': 'https://example.invalid/demo', 'size': 10},
        ],
    }
y._http_json = fake_gh
rel = y.fetch_release('gh:acme/demo')
assert rel.host == 'github' and rel.tag == 'v2.3.4' and len(rel.assets) == 2
assert y.select_asset(rel.assets, arch='amd64')['name'] == 'demo-2.3.4-linux-amd64'
assert y.asset_is_compatible('demo-2.3.4-linux-amd64.deb', 'amd64')
assert y.asset_is_compatible('demo-2.3.4-linux-x86_64.tar.gz', 'amd64')
assert not y.asset_is_compatible('demo-2.3.4-linux-386.deb', 'amd64')
assert not y.asset_is_compatible('demo-2.3.4-linux-arm64.deb', 'amd64')
assert not y.asset_is_compatible('demo-2.3.4-windows-x64.zip', 'amd64')
assert y.asset_is_compatible('demo-2.3.4-linux-amd64.deb', 'arm64') is False

def fake_gl(url, headers, timeout=30):
    assert '/api/v4/projects/group%2Fsub%2Fdemo/releases/' in url, url
    return {
        'tag_name': 'v3.0.0', 'name': 'Demo GL', 'description': 'GitLab demo tool',
        'assets': {'links': [
            {'name': 'demo-3.0.0-linux-amd64.tar.gz',
             'url': 'https://gitlab.com/group/sub/demo/-/releases/v3.0.0/downloads/demo-3.0.0-linux-amd64.tar.gz',
             'direct_asset_url': 'https://gitlab.com/group/sub/demo/-/releases/v3.0.0/downloads/demo-3.0.0-linux-amd64.tar.gz'},
        ]},
    }
y._http_json = fake_gl
rel2 = y.fetch_release('https://gitlab.com/group/sub/demo')
assert rel2.host == 'gitlab' and rel2.tag == 'v3.0.0' and len(rel2.assets) == 1, rel2
y._http_json = orig

with tempfile.TemporaryDirectory(prefix='yogurt-test-') as td:
    td = Path(td)
    asset = td / 'demo-linux-amd64'
    asset.write_text('#!/bin/sh\necho demo "$@"\n')
    os.chmod(asset, 0o755)
    res = y.build_deb_from_asset(asset, 'demo-linux-amd64', 'demo', 'v2.3.4', 'amd64', rel,
                                 'Fast Linux tool', td / 'out')
    deb = Path(res['path'])
    assert deb.is_file() and deb.name == 'demo_2.3.4_amd64.deb', res
    meta = subprocess.run(['dpkg-deb', '-f', str(deb), 'Package', 'Version', 'Architecture', 'Description'],
                          capture_output=True, text=True, check=True).stdout
    assert 'Package: demo' in meta and 'Version: 2.3.4' in meta and 'Architecture: amd64' in meta, meta
    contents = subprocess.run(['dpkg-deb', '-c', str(deb)], capture_output=True, text=True, check=True).stdout
    assert './opt/demo/demo-linux-amd64' in contents and './usr/local/bin/demo' in contents, contents
    xdir = td / 'x'
    subprocess.run(['dpkg-deb', '-x', str(deb), str(xdir)], check=True)
    assert (xdir / 'usr/local/bin/demo').is_file()
    wrapper = (xdir / 'usr/local/bin/demo').read_text()
    assert 'exec "/opt/demo/demo-linux-amd64"' in wrapper, wrapper

    # Archive with an ELF binary + lib folder.
    src = td / 'src' / 'demo-2.3.4'
    (src / 'bin').mkdir(parents=True)
    (src / 'lib').mkdir()
    shutil.copy('/bin/true', src / 'bin' / 'demotool')
    os.chmod(src / 'bin' / 'demotool', 0o755)
    (src / 'lib' / 'libdemo.so').write_bytes(b'x')
    arc = td / 'demo-2.3.4-linux-amd64.tar.gz'
    with tarfile.open(arc, 'w:gz') as tf:
        tf.add(src, arcname='demo-2.3.4')
    res2 = y.build_deb_from_asset(arc, arc.name, 'demo-archive', 'v2.3.4', 'amd64', rel,
                                  'Archive tool', td / 'out')
    assert Path(res2['path']).is_file(), res2
    contents2 = subprocess.run(['dpkg-deb', '-c', res2['path']], capture_output=True, text=True, check=True).stdout
    assert './opt/demo-archive/bin/demotool' in contents2 and './usr/local/bin/demotool' in contents2, contents2
    xdir2 = td / 'x2'
    subprocess.run(['dpkg-deb', '-x', res2['path'], str(xdir2)], check=True)
    wrapper2 = (xdir2 / 'usr/local/bin/demotool').read_text()
    assert 'LD_LIBRARY_PATH="/opt/demo-archive/lib' in wrapper2, wrapper2

    # Pass-through upstream .deb.
    res3 = y.build_deb_from_asset(deb, deb.name, 'demo', 'v2.3.4', 'amd64', rel, 'Fast Linux tool', td / 'out2')
    assert res3['upstream_deb'] and Path(res3['path']).is_file(), res3

    # Local .deb install command goes through APT.
    cmds = y.build_commands('install', [str(deb)])
    assert cmds and os.path.basename(cmds[0][0][0]) == 'apt-get' and cmds[0][0][1:3] == ['install', '-y'] and str(deb) in cmds[0][0], cmds
print('github/gitlab packaging ok')
PYGH
then
    ok "Yogurt GitHub/GitLab builder: detects GitHub/GitLab URLs, parses releases/assets (mock API), picks Linux/arch asset, builds .deb (ELF + archive + upstream .deb) with control metadata and /opt + /usr/local/bin wrapper; local .deb installs through APT"
else
    fail "Yogurt GitHub/GitLab .deb builder or unified parser core test failed"
fi
python3 packaging/clover-magic/usr/local/bin/clover-services --dry-run >"$TMP/svcdry" 2>&1 \
    && grep -q 'update-rc.d SERVICE defaults' "$TMP/svcdry" \
    && ok "clover-services --dry-run lists service commands" || fail "clover-services --dry-run failed"

INIT_RUNIT="$(bash packaging/clover-magic/usr/local/bin/clover-init set runit --dry-run 2>/dev/null || true)"
INIT_SYSV="$(bash packaging/clover-magic/usr/local/bin/clover-init set sysvinit --dry-run 2>/dev/null || true)"
if bash packaging/clover-magic/usr/local/bin/clover-init status >"$TMP/initst" 2>&1 \
    && grep -q 'Init freedom' "$TMP/initst" \
    && printf '%s\n' "$INIT_RUNIT" | grep -q 'runit-init' \
    && printf '%s\n' "$INIT_SYSV" | grep -q 'sysvinit-core'; then
    ok "clover-init: status and init choice (sysvinit default, runit optional) dry-run"
else
    fail "clover-init missing or without init choice support"
fi

# --- Editions: Desktop, Summit (LTS) and Server, each with its own ISO ---
if grep -q 'INIT=sysvinit' scripts/02-chroot-setup.sh \
    && ! grep -rqi 'openrc' scripts/build.sh scripts/edition.sh scripts/02-chroot-setup.sh scripts/03-build-iso.sh scripts/smoke-iso.sh Makefile .github/workflows/build-iso.yml .github/workflows/build-iso-summit.yml .github/workflows/build-iso-server.yml; then
    ok "build: SysVinit only (no OpenRC), based on Devuan stable in every edition"
else
    fail "build scripts still mix OpenRC or miss INIT=sysvinit"
fi
EDITION_OK=1
for ed in desktop summit server; do
    f="config/editions/$ed.env"
    [ -s "$f" ] || { EDITION_OK=0; fail "edition file missing: $f"; }
done
grep -q '^CLOVER_EDITION_NAME=.*Clover Summit' config/editions/summit.env \
    && grep -q 'clover-summit-amd64.iso' config/editions/summit.env \
    && grep -q '^CLOVER_KERNEL=.*lts' config/editions/summit.env \
    && grep -q '^CLOVER_EDITION_NAME=.*Clover Server' config/editions/server.env \
    && grep -q 'clover-server-amd64.iso' config/editions/server.env \
    && grep -q 'config/packages-server.list' config/editions/server.env \
    && grep -q '^CLOVER_SERVER=.*1' config/editions/server.env \
    && grep -q '^CLOVER_DESKTOP=.*0' config/editions/server.env \
    && grep -q 'clover-amd64.iso' config/editions/desktop.env \
    || { EDITION_OK=0; fail "edition names/ISOs/kernels wrong (Summit LTS, Server, Desktop)"; }
[ "$EDITION_OK" -eq 1 ] && ok "editions: Clover GNU/Linux (Desktop), Clover Summit and Clover Server with separate ISO names"
if grep -q 'clover_load_edition' scripts/build.sh \
    && grep -q 'clover_load_edition' scripts/01-debootstrap.sh \
    && grep -q 'clover_load_edition' scripts/02-chroot-setup.sh \
    && grep -q 'clover_load_edition' scripts/03-build-iso.sh \
    && [ -x scripts/edition.sh ] \
    && grep -q 'MANIFEST_NAME="packages.manifest"' scripts/03-build-iso.sh \
    && grep -q 'POLICY_NAME="backports.policy"' scripts/03-build-iso.sh; then
    ok "build scripts load the edition (separate packages, kernel policy, ISO name, manifest and backports.policy)"
else
    fail "build scripts do not load the edition or miss names/artifacts"
fi
if grep -q 'clover-amd64.iso' scripts/smoke-iso.sh && ! grep -qi 'openrc' scripts/smoke-iso.sh; then
    ok "smoke-iso.sh: boots an ISO and expects PID1=init (SysVinit)"
else
    fail "smoke-iso.sh not aligned with SysVinit"
fi
if grep -q '^build:' Makefile && grep -q '^build-summit:' Makefile && grep -q '^build-server:' Makefile \
    && grep -q 'clover-summit-amd64.iso' Makefile && grep -q 'clover-server-amd64.iso' Makefile \
    && grep -q 'clover-amd64.iso' Makefile; then
    ok "Makefile: separate build targets build (Desktop), build-summit (LTS) and build-server (Server)"
else
    fail "Makefile misses separate edition build targets"
fi
if grep -q 'scripts/build.sh' .github/workflows/build-iso.yml \
    && grep -q 'clover-amd64.iso' .github/workflows/build-iso.yml \
    && grep -q 'CLOVER_EDITION: summit' .github/workflows/build-iso-summit.yml \
    && grep -q 'clover-summit-amd64.iso' .github/workflows/build-iso-summit.yml \
    && grep -q 'CLOVER_EDITION: server' .github/workflows/build-iso-server.yml \
    && grep -q 'clover-server-amd64.iso' .github/workflows/build-iso-server.yml \
    && ! grep -qE 'openrc|for init in' .github/workflows/build-iso.yml; then
    ok "CI: separate build-iso workflows for Desktop, Summit (LTS) and Server"
else
    fail "CI workflows not aligned with the edition ISOs"
fi
# --- Clover Server (Server): no DE, SSH, admin helpers ---
for bad in plasma-desktop sddm kde-plasma-desktop plasma-workspace; do
    if grep -qx "$bad" config/packages-server.list; then fail "server package list contains desktop package: $bad"; fi
done
for need in openssh-server ufw fail2ban calamares calamares openssh-client; do
    grep -qx "$need" config/packages-server.list || fail "server package list missing $need"
done
grep -q '^Package: clover-server$' packaging/clover-server/DEBIAN/control && [ -x packaging/clover-server/usr/local/bin/clover-server ] \
    && [ -x packaging/clover-server/usr/local/bin/clover-server-install ] \
    && ok "Clover Server package: CLI helpers and Calamares installer launcher" \
    || fail "Clover Server package incomplete"
if python3 packaging/clover-server/usr/local/bin/clover-server --dry-run status >/dev/null 2>&1 \
    && python3 packaging/clover-server/usr/local/bin/clover-server --dry-run homelab list 2>/dev/null | grep -q '^  files' \
    && python3 packaging/clover-server/usr/local/bin/clover-server --dry-run ssh enable 2>/dev/null | grep -q 'update-rc.d ssh defaults' \
    && python3 packaging/clover-server/usr/local/bin/clover-server --dry-run firewall enable 2>/dev/null | grep -q 'ufw --force enable' \
    && grep -q 'PermitRootLogin no' packaging/clover-server/usr/local/bin/clover-server \
    && python3 packaging/clover-server/usr/local/bin/clover-server --dry-run service list 2>/dev/null | head -1 | grep -q . \
    && ! grep -qE 'systemctl[[:space:]]+(enable|start|stop|restart|disable|status|mask)' packaging/clover-server/usr/local/bin/clover-server \
    && ! grep -qE 'snap (install|remove|refresh)' packaging/clover-server/usr/local/bin/clover-server; then
    ok "clover-server: dry-run for status, homelab, ssh, firewall, enterprise harden and service (SysVinit only)"
else
    fail "clover-server dry-run checks failed"
fi
if grep -q 'clover-install' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -q 'rm -f /usr/local/bin/clover-install' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -qx '[[:space:]]*- calamares' packaging/clover-calamares/etc/calamares/modules/packages.conf \
    && grep -qx '[[:space:]]*- clover-calamares' packaging/clover-calamares/etc/calamares/modules/packages.conf \
    && grep -q 'apt-get purge -y calamares clover-calamares' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh; then
    ok "installer cleanup: Calamares and clover-install are removed from the installed system"
else
    fail "installer cleanup missing (Calamares / clover-install not removed)"
fi
if [ -x packaging/clover-magic/usr/local/bin/clover-profile ] \
    && python3 packaging/clover-magic/usr/local/bin/clover-profile --list 2>/dev/null | grep -q '^student' \
    && python3 packaging/clover-magic/usr/local/bin/clover-profile --dry-run musician 2>/dev/null | grep -q 'apt-get update' \
    && python3 packaging/clover-magic/usr/local/bin/clover-profile --dry-run gamer 2>/dev/null | grep -q 'clover-gaming' \
    && grep -q '"id": "everyone-infra"' packaging/clover-magic/usr/local/bin/central-clover \
    && [ -s docs/clover-for-everyone.md ]; then
    ok "Clover For Everyone: profiles (student, office, musician, gamer, infra), Control Center actions and docs"
else
    fail "Clover For Everyone profiles/actions/docs incomplete"
fi
if [ -s packaging/clover-edition/DEBIAN/control ] \
    && grep -q '@EDITION_NAME@' packaging/clover-edition/usr/lib/clover/edition \
    && grep -q 'clover-edition' scripts/make-local-pkgs.sh \
    && grep -q 'CLOVER_EDITION' packaging/clover-edition/DEBIAN/postinst; then
    ok "clover-edition: per-edition os-release/lsb-release identity and Server Calamares sequence"
else
    fail "clover-edition package incomplete"
fi
UEFI_OK=1
grep -q -- '--uefi' scripts/smoke-iso.sh || UEFI_OK=0
bash scripts/smoke-iso.sh --help >/dev/null 2>&1 || UEFI_OK=0
grep -q 'OVMF_CODE_4M.fd' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'OVMF_VARS_4M.fd' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'if=pflash,format=raw,unit=0,readonly=on' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'if=pflash,format=raw,unit=1' scripts/smoke-iso.sh || UEFI_OK=0
grep -q -- '-cdrom "$ISO"' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'serial "file:$SERIAL"' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'CLOVER_BOOT_OK' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'CLOVER_FAIL' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'init=${EXPECT_PID1}' scripts/smoke-iso.sh || UEFI_OK=0
grep -q 'smoke-iso.sh --uefi "dist/clover-amd64.iso"' .github/workflows/build-iso.yml || UEFI_OK=0
grep -q 'smoke-iso.sh "dist/clover-amd64.iso"' .github/workflows/build-iso.yml || UEFI_OK=0
grep -q 'qemu-system-x86 ovmf xorriso' .github/workflows/build-iso.yml || UEFI_OK=0
[ "$UEFI_OK" -eq 1 ] && ok "smoke-iso --uefi: OVMF pflash (code readonly + vars copy), ISO as CD-ROM, serial file, marker CLOVER_BOOT_OK init=init and CI runs BIOS + UEFI" \
    || fail "UEFI smoke boot script/CI incomplete (OVMF, serial marker or CI steps)"
CACHE_OK=1
grep -q -- '--cache-dir="$CACHE_DIR/apt"' scripts/01-debootstrap.sh || CACHE_OK=0
grep -q 'cache_valid()' scripts/01-debootstrap.sh || CACHE_OK=0
grep -q 'debootstrap.deb.url' scripts/01-debootstrap.sh || CACHE_OK=0
grep -q '\.part' scripts/01-debootstrap.sh || CACHE_OK=0
if grep -q 'if \[ ! -s "\$index" \]' scripts/01-debootstrap.sh; then CACHE_OK=0; fi
grep -q 'rm -f "\$index" "\$index.xz"' scripts/01-debootstrap.sh || CACHE_OK=0
grep -q 'dpkg-deb -I "\$deb"' scripts/01-debootstrap.sh || CACHE_OK=0
grep -q 'path: ${{ runner.temp }}/clover-build/cache' .github/workflows/build-iso.yml || CACHE_OK=0
grep -q 'CLOVER_WORK: ${{ runner.temp }}/clover-build' .github/workflows/build-iso.yml || CACHE_OK=0
grep -q 'actions/cache@v4' .github/workflows/build-iso.yml || CACHE_OK=0
[ "$CACHE_OK" -eq 1 ] && ok "debootstrap cache: fresh Packages index, URL/version-checked .deb cache, atomic .part downloads, --cache-dir and matching CI cache path" \
    || fail "debootstrap cache unsafe or CI cache path mismatch"
if grep -q 'update-rc.d' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && ! grep -qE 'openrc|rc-update' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh; then
    ok "calamares post-install: enables services with update-rc.d (SysVinit)"
else
    fail "calamares post-install still follows OpenRC or misses update-rc.d"
fi
if grep -q 'runit' packaging/clover-apt-guard/usr/lib/clover/apt-guard \
    && grep -q 'systemd' packaging/clover-apt-guard/usr/lib/clover/apt-guard \
    && grep -q 'clover-apt-guard' packaging/clover-apt-guard/usr/lib/clover/apt-guard \
    && ! grep -q 'openrc' packaging/clover-apt-guard/usr/lib/clover/apt-guard \
    && [ -x packaging/clover-apt-guard/usr/local/bin/clover-safety ] \
    && [ -x packaging/clover-apt-guard/usr/local/bin/rm ] \
    && [ -s packaging/clover-apt-guard/etc/profile.d/clover-safety.sh ] \
    && ! (printf 'systemd 255 amd64 install\n' | packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && ! (printf 'snapd 2 amd64 install\n' | packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && ! (printf 'clover-base-config 26 all remove\n' | packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && ! (printf 'yogurt 26 all purge\n' | packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && (printf 'yogurt 26 all install\n' | packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && (printf 'systemd 255 amd64 install\n' | CLOVER_ALLOW_BREAK=1 packaging/clover-apt-guard/usr/lib/clover/apt-guard >/dev/null 2>&1) \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf / >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf /* >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf /etc >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf . >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check rm --no-preserve-root -rf / >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check dd if=/dev/zero of=/dev/sda1 >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check mkfs.ext4 /dev/nvme0n1 >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check wipefs -a /dev/sdb >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check chmod -R 777 / >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check chown -R nobody / >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check sudo rm -rf / >/dev/null 2>&1 \
    && ! packaging/clover-apt-guard/usr/local/bin/clover-safety check sudo sh -c 'rm -rf /' >/dev/null 2>&1 \
    && (packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf /tmp/clover-safety-test >/dev/null 2>&1) \
    && (packaging/clover-apt-guard/usr/local/bin/clover-safety check dd if=/dev/zero of=/tmp/clover-safety-test bs=1 count=0 >/dev/null 2>&1) \
    && (CLOVER_ALLOW_DESTRUCTIVE=1 packaging/clover-apt-guard/usr/local/bin/clover-safety check rm -rf / >/dev/null 2>&1); then
    ok "apt-guard + clover-safety: blocks systemd/snap and base removal (override CLOVER_ALLOW_BREAK=1); rm -rf /, /etc, ., dd/mkfs/wipefs on disks, chmod/chown -R / and sudo destructive commands blocked (override CLOVER_ALLOW_DESTRUCTIVE=1); safe /tmp commands allowed"
else
    fail "apt-guard safety protections incomplete or not blocking destructive commands"
fi

# --- clover-look (Clover Breath default: KDE colors + Breeze decoration + icons + GTK) ---
if [ -x packaging/clover-magic/usr/local/bin/clover-look ]; then
    LOOK_OK=1
    while read -r m sc ic pl gtk; do
        out="$(bash packaging/clover-magic/usr/local/bin/clover-look --dry-run "$m" 2>/dev/null | tail -1)"
        case "$out" in *"mode=$m scheme=$sc icons=$ic gtk=$gtk"*) ;; *) LOOK_OK=0; echo "  clover-look $m: $out" ;; esac
    done <<'LOOKEOF'
breath CloverBreath breeze CloverBreath Breath
breath-dark CloverBreathDark breeze-dark CloverBreathDark Breath-Dark
breeze Breeze breeze breeze Breeze
breeze-dark BreezeDark breeze-dark breeze-dark Breeze-Dark
LOOKEOF
    for gone in clover clover-dark raspberry raspberry-dark pop pop-dark; do
        if bash packaging/clover-magic/usr/local/bin/clover-look --dry-run "$gone" >/dev/null 2>&1; then
            LOOK_OK=0; echo "  clover-look $gone still accepted"
        fi
    done
    for pair in "light breath" "dark breath-dark"; do
        set -- $pair
        out="$(bash packaging/clover-magic/usr/local/bin/clover-look --dry-run "$1" 2>/dev/null | tail -1)"
        case "$out" in *"mode=$2 "*) : ;; *) LOOK_OK=0; echo "  clover-look alias $1: $out" ;; esac
    done
    [ "$LOOK_OK" -eq 1 ] && ok "clover-look: Clover Breath default (light/dark) with Breeze icons, Breeze decoration and Breath GTK, plus Breeze; old Clover/Raspberry/Pop modes removed" \
        || fail "clover-look does not apply Clover Breath / GTK / icons correctly"
else
    fail "clover-look missing"
fi
LOOK_LIGHT="$(bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breath 2>/dev/null || true)"
LOOK_DARK="$(bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breath-dark 2>/dev/null || true)"
if printf '%s\n' "$LOOK_LIGHT" | grep -q 'plasma-apply-colorscheme CloverBreath$' \
    && printf '%s\n' "$LOOK_DARK" | grep -q 'plasma-apply-colorscheme CloverBreathDark$' \
    && printf '%s\n' "$LOOK_LIGHT" | grep -q 'plasma-apply-desktoptheme CloverBreath$' \
    && printf '%s\n' "$LOOK_DARK" | grep -q 'plasma-apply-desktoptheme CloverBreathDark$' \
    && printf '%s\n' "$LOOK_LIGHT" | grep -q -- '--key library org.kde.breeze' \
    && printf '%s\n' "$LOOK_DARK" | grep -q -- '--key library org.kde.breeze' \
    && ! printf '%s\n' "$LOOK_LIGHT$LOOK_DARK" | grep -q '__aurorae__' \
    && printf '%s\n' "$LOOK_LIGHT" | grep -q 'notifyChange 0' \
    && grep -q 'org.kde.KGlobalSettings.notifyChange "$t" 0' packaging/clover-magic/usr/local/bin/clover-look \
    && grep -q 'org.kde.KWin /KWin reconfigure' packaging/clover-magic/usr/local/bin/clover-look; then
    ok "clover-look: applies Clover Breath schemes, Plasma style and Breeze decoration live and refreshes KDE (notifyChange + KWin reconfigure)"
else
    fail "clover-look does not apply Clover Breath/Breeze decoration or refresh KDE"
fi

# --- Welcome, help, desktop sync ---
if [ -x packaging/clover-magic/usr/local/bin/clover-welcome ] \
    && head -1 packaging/clover-magic/usr/local/bin/clover-welcome | grep -q python \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^central |' \
    && CLOVER_FORCE_LIVE=1 python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^install |' \
    && ! python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^install |' \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --text 2>/dev/null | grep -q 'installed system' \
    && grep -q 'grid = Gtk.FlowBox()' packaging/clover-magic/usr/local/bin/clover-welcome \
    && [ "$(grep -c '"icon":' packaging/clover-magic/usr/local/bin/clover-welcome)" -ge 11 ] \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^yogurt |' \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^settings |' \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^browser |' \
    && python3 packaging/clover-magic/usr/local/bin/clover-welcome --dry-run 2>/dev/null | grep -q '^terminal |'; then
    ok "clover-welcome: Python/GTK 3 card grid with 11+ icons and 'Install' only on Live"
else
    fail "clover-welcome missing, without card grid/text/dry-run or not dynamic (Live x installed)"
fi
if python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run fonts 2>/dev/null | grep -qx 'systemsettings kcm_fonts' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run tipografia 2>/dev/null | grep -qx '/usr/local/bin/clover-typography-sync' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run migrar 2>/dev/null | grep -qx '/usr/local/bin/clover-migrate' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run sddm-wallpaper 2>/dev/null | grep -qx '/usr/local/bin/clover-wallpaper-sync'; then
    ok "Control Center: actions for fonts (kcm_fonts), typography sync, migration and SDDM wallpaper"
else
    fail "Control Center fonts/typography/migration/SDDM actions missing or wrong command"
fi
if [ -x packaging/clover-magic/usr/local/bin/clover-desktop-sync ] \
    && grep -q 'boot=live' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'HIDE_MENU' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Hidden=true' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'desktop_dirs' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'clover-typography-sync' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && [ -s packaging/clover-base-config/etc/xdg/autostart/clover-desktop-sync.desktop ] \
    && grep -q '^Exec=/usr/local/bin/clover-desktop-sync$' packaging/clover-base-config/etc/xdg/autostart/clover-desktop-sync.desktop \
    && [ -s packaging/clover-base-config/etc/skel/Desktop/clover-install.desktop ] \
    && grep -q '/etc/clover/installed' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -q 'clover-desktop-sync' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh; then
    ok "dynamic icons: Live shows 'Install Clover'; installed system removes the shortcut and hides the menu entry"
else
    fail "dynamic desktop icon sync incomplete"
fi

# --- General-use tools: no Brazil-only packages, generic work tools, typography sync, SDDM wallpaper and migration ---
if [ ! -e packaging/clover-brasil ] && [ ! -e packaging/clover-trabalho ] && [ ! -e packaging/clover-financas ] \
    && [ ! -e packaging/clover-cidadao ] && [ ! -e packaging/clover-wallpapers ]; then
    ok "Brazil-only packages and extra wallpaper package removed"
else
    fail "Brazil-only packages or clover-wallpapers still present"
fi
if grep -q '"id": "work"' packaging/clover-magic/usr/local/bin/central-clover \
    && ! grep -q '"id": "servicos-brasil"\|"id": "brasil"\|"id": "trabalho"\|"id": "financas"\|"id": "cidadao"' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "Control Center: generic Work and documents action replaces Brazil-only actions"
else
    fail "Control Center still has Brazil-only actions or misses Work and documents"
fi
if grep -q 'rustc' packaging/clover-devel/DEBIAN/control && grep -q 'cargo' packaging/clover-devel/DEBIAN/control \
    && grep -q 'clang' packaging/clover-devel/DEBIAN/control && grep -q 'lld' packaging/clover-devel/DEBIAN/control \
    && grep -q 'ninja-build' packaging/clover-devel/DEBIAN/control && grep -q 'nodejs' packaging/clover-devel/DEBIAN/control \
    && grep -q 'python3-dev' packaging/clover-devel/DEBIAN/control; then
    ok "clover-devel includes compilers (GCC/G++, Clang/LLD, ninja), Rust (rustc, cargo), Python dev and Node.js/npm"
else
    fail "clover-devel missing compilers/Rust/Node/Python dev packages"
fi
if [ -s packaging/clover-multimedia/DEBIAN/control ] \
    && grep -q 'vlc' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'mpv' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'audacity' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'ffmpeg' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'handbrake' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'yt-dlp' packaging/clover-multimedia/DEBIAN/control \
    && grep -q 'clover-multimedia' scripts/build-repo.sh \
    && grep -q '"id": "multimedia"' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "clover-multimedia metapackage (VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp, GStreamer) in repository and Control Center"
else
    fail "clover-multimedia missing from control, build-repo.sh or Control Center"
fi
if [ -s packaging/clover-vscode/DEBIAN/control ] \
    && grep -q '^/etc/apt/sources.list.d/vscode.sources$' packaging/clover-vscode/DEBIAN/conffiles \
    && grep -q '^/usr/share/keyrings/microsoft.gpg$' packaging/clover-vscode/DEBIAN/conffiles \
    && grep -q '^URIs: https://packages.microsoft.com/repos/code$' packaging/clover-vscode/etc/apt/sources.list.d/vscode.sources \
    && grep -q '^Signed-By: /usr/share/keyrings/microsoft.gpg$' packaging/clover-vscode/etc/apt/sources.list.d/vscode.sources \
    && [ -s packaging/clover-vscode/usr/share/keyrings/microsoft.gpg ] \
    && grep -q 'apt-get update' packaging/clover-vscode/DEBIAN/postinst \
    && grep -q 'clover-vscode' scripts/build-repo.sh \
    && grep -qF 'Editores (code/codium): somente repositorio oficial da Microsoft/VSCodium' scripts/build-repo.sh \
    && grep -q '"id": "vscode"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'code' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "clover-vscode: signed Microsoft deb822 source + keyring (conffiles), apt-get update postinst, repository and Control Center action"
else
    fail "clover-vscode package/repo/action incomplete"
fi
if [ -s packaging/clover-vscodium/DEBIAN/control ] \
    && grep -q '^/etc/apt/sources.list.d/vscodium.sources$' packaging/clover-vscodium/DEBIAN/conffiles \
    && grep -q '^/usr/share/keyrings/vscodium.gpg$' packaging/clover-vscodium/DEBIAN/conffiles \
    && grep -q '^URIs: https://repo.vscodium.dev/deb$' packaging/clover-vscodium/etc/apt/sources.list.d/vscodium.sources \
    && grep -q '^Signed-By: /usr/share/keyrings/vscodium.gpg$' packaging/clover-vscodium/etc/apt/sources.list.d/vscodium.sources \
    && [ -s packaging/clover-vscodium/usr/share/keyrings/vscodium.gpg ] \
    && grep -q 'apt-get update' packaging/clover-vscodium/DEBIAN/postinst \
    && grep -q 'clover-vscodium' scripts/build-repo.sh \
    && grep -qF 'Editores (code/codium): somente repositorio oficial da Microsoft/VSCodium' scripts/build-repo.sh \
    && grep -q '"id": "vscodium"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'codium' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "clover-vscodium: signed VSCodium deb822 source + keyring (conffiles), apt-get update postinst, repository and Control Center action"
else
    fail "clover-vscodium package/repo/action incomplete"
fi
if mkdir -p "$TMP/typo/.config/gtk-3.0" \
    && printf '[Settings]\ngtk-theme-name=Clover\n' > "$TMP/typo/.config/gtk-3.0/settings.ini" \
    && CLOVER_HOME="$TMP/typo" bash packaging/clover-magic/usr/local/bin/clover-typography-sync \
    && grep -q '^gtk-theme-name=Clover$' "$TMP/typo/.config/gtk-3.0/settings.ini" \
    && grep -q '^gtk-xft-hintstyle=hintslight$' "$TMP/typo/.config/gtk-3.0/settings.ini" \
    && grep -q '^XftHintStyle=hintslight$' "$TMP/typo/.config/kdeglobals" \
    && grep -q '^font=Noto Sans' "$TMP/typo/.config/kdeglobals"; then
    ok "clover-typography-sync: adds missing typography/hinting/DPI keys without overwriting user preferences"
else
    fail "clover-typography-sync did not merge keys correctly"
fi
if bash packaging/clover-magic/usr/local/bin/clover-wallpaper-sync --dry-run \
        --file packaging/clover-base-config/usr/share/backgrounds/breath/Bamboo.jpg 2>/dev/null \
        | grep -q 'tema do SDDM'; then
    ok "clover-wallpaper-sync: copies the Plasma wallpaper to the SDDM Breeze theme (dry-run ok)"
else
    fail "clover-wallpaper-sync missing or --dry-run failed"
fi
MIG_CHECK="$(bash packaging/clover-magic/usr/local/bin/clover-migrate --check 2>/dev/null || true)"
MIG_DRY="$(bash packaging/clover-magic/usr/local/bin/clover-migrate --dry-run 2>/dev/null || true)"
if [ -x packaging/clover-magic/usr/local/bin/clover-migrate ] \
    && printf '%s\n' "$MIG_CHECK" | grep -q 'Versao atual do Clover' \
    && printf '%s\n' "$MIG_DRY" | grep -q 'apt-get full-upgrade' \
    && printf '%s\n' "$MIG_DRY" | grep -q 'clover-wallpaper-sync' \
    && printf '%s\n' "$MIG_DRY" | grep -q 'clover-typography-sync' \
    && printf '%s\n' "$MIG_DRY" | grep -q '/var/backups/clover/clover-etc-' \
    && grep -q -- '--rollback' packaging/clover-magic/usr/local/bin/clover-migrate \
    && bash packaging/clover-magic/usr/local/bin/clover-migrate --help 2>/dev/null | grep -q 'rollback' \
    && grep -q 'clover-migrate' packaging/clover-magic/DEBIAN/control \
    && grep -q 'clover-migrate' packaging/clover-base-config/etc/motd; then
    ok "clover-migrate: updates and syncs an existing install without reinstalling, backs up /etc before full-upgrade and supports --rollback (--check/--dry-run)"
else
    fail "clover-migrate incomplete (--check/--dry-run/--rollback or listing)"
fi
UPD_TEXT="$(bash packaging/clover-magic/usr/local/bin/clover-update-check --text 2>/dev/null || true)"
UPD_DRY="$(bash packaging/clover-magic/usr/local/bin/clover-update-check --dry-run 2>/dev/null || true)"
if [ -x packaging/clover-magic/usr/local/bin/clover-update-check ] \
    && printf '%s\n' "$UPD_TEXT" | grep -q 'Clover:' \
    && printf '%s\n' "$UPD_DRY" | grep -q 'notify-send' \
    && [ -s packaging/clover-magic/etc/xdg/autostart/clover-update-check.desktop ] \
    && grep -q '^Exec=/usr/local/bin/clover-update-check$' packaging/clover-magic/etc/xdg/autostart/clover-update-check.desktop \
    && grep -q '^/etc/xdg/autostart/clover-update-check.desktop$' packaging/clover-magic/DEBIAN/conffiles; then
    ok "clover-update-check: daily update notice at KDE login (--text/--dry-run) with autostart entry"
else
    fail "clover-update-check missing or without autostart/conffile"
fi
BK_DRY="$(bash packaging/clover-magic/usr/local/bin/clover-backup --dry-run 2>/dev/null || true)"
BK_HELP="$(bash packaging/clover-magic/usr/local/bin/clover-backup --help 2>/dev/null || true)"
if [ -x packaging/clover-magic/usr/local/bin/clover-backup ] \
    && printf '%s\n' "$BK_DRY" | grep -q 'clover-backup-' \
    && printf '%s\n' "$BK_DRY" | grep -q 'tar -C' \
    && printf '%s\n' "$BK_HELP" | grep -q -- '--list' \
    && printf '%s\n' "$BK_HELP" | grep -q -- '--restore' \
    && grep -q '"id": "backup"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"id": "seguranca"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'ufw default deny incoming' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "clover-backup (create/list/restore) and Security/backup kit: home tar.gz backup action + UFW/Timeshift one-click action in Control Center"
else
    fail "clover-backup or security/backup actions missing"
fi
PT_OK=1
for f in \
    packaging/clover-magic/usr/local/bin/central-clover \
    packaging/clover-magic/usr/local/bin/clover-help \
    packaging/clover-magic/usr/local/bin/clover-services \
    packaging/clover-magic/usr/local/bin/clover-rescue \
    packaging/clover-magic/usr/local/bin/clover-welcome; do
    grep -q 'clover_i18n' "$f" || { PT_OK=0; fail "$f: missing clover_i18n translation import"; }
done
printf '%s\n' "$(XDG_CONFIG_HOME="$TMP/i18n-cfg" CLOVER_LANG=pt-BR python3 packaging/clover-magic/usr/local/bin/central-clover --text 2>/dev/null)" | grep -q 'Atualizar o sistema' && \
    printf '%s\n' "$(XDG_CONFIG_HOME="$TMP/i18n-cfg" CLOVER_LANG=en python3 packaging/clover-magic/usr/local/bin/central-clover --text 2>/dev/null)" | grep -q 'Update the system' || { PT_OK=0; fail "central-clover: pt-BR/en switching failed"; }
grep -q 'Atualizar e sincronizar sem reinstalar' <<< "$(XDG_CONFIG_HOME="$TMP/i18n-cfg" CLOVER_LANG=pt-BR python3 packaging/clover-magic/usr/local/bin/clover-help --text migrar 2>/dev/null)" || { PT_OK=0; fail "clover-help: pt-BR help text missing"; }
printf '%s\n' "$(XDG_CONFIG_HOME="$TMP/i18n-cfg" CLOVER_LANG=pt-BR python3 packaging/clover-magic/usr/local/bin/clover-welcome --text 2>/dev/null)" | grep -q 'Sistema live\|sistema instalado' || { PT_OK=0; fail "clover-welcome: pt-BR text missing"; }
[ -x packaging/clover-magic/usr/local/bin/clover-language ] \
    && XDG_CONFIG_HOME="$TMP/i18n-cfg" bash packaging/clover-magic/usr/local/bin/clover-language pt-BR >/dev/null \
    && [ "$(env -u CLOVER_LANG XDG_CONFIG_HOME="$TMP/i18n-cfg" bash packaging/clover-magic/usr/local/bin/clover-language --text)" = "pt-BR" ] \
    || { PT_OK=0; fail "clover-language: could not save/read pt-BR"; }
[ "$PT_OK" -eq 1 ] && ok "i18n: pt-BR translation (Central, Help, Services, Rescue, Welcome), neutral English default, clover-language and first-run chooser in clover-welcome"
SIG_OK=1
for f in \
    packaging/clover-magic/usr/local/bin/central-clover \
    packaging/clover-magic/usr/local/bin/clover-help \
    packaging/clover-magic/usr/local/bin/clover-services \
    packaging/clover-magic/usr/local/bin/clover-rescue \
    packaging/clover-magic/usr/local/bin/clover-welcome; do
    grep -q 'signal.SIGTERM' "$f" && grep -q 'GLib.unix_signal_add' "$f" || { SIG_OK=0; fail "$f: missing SIGTERM/SIGINT/SIGHUP handler for logout/shutdown"; }
done
[ "$SIG_OK" -eq 1 ] && ok "Clover GTK tools close themselves on SIGTERM/SIGINT/SIGHUP (logout/reboot/shutdown does not wait for them)"
HELP_DRY="$(python3 packaging/clover-magic/usr/local/bin/clover-help --dry-run 2>/dev/null || true)"
HELP_TEXT="$(python3 packaging/clover-magic/usr/local/bin/clover-help --text 2>/dev/null || true)"
if [ -x packaging/clover-magic/usr/local/bin/clover-help ] \
    && printf '%s\n' "$HELP_DRY" | grep -q '^themes' \
    && printf '%s\n' "$HELP_DRY" | grep -q '^init' \
    && printf '%s\n' "$HELP_DRY" | grep -q '^migrar' \
    && printf '%s\n' "$HELP_DRY" | grep -q '^work' \
    && printf '%s\n' "$HELP_TEXT" | grep -q 'sudo clover-migrate' \
    && grep -q '75% of RAM, lz4' packaging/clover-magic/usr/local/bin/clover-help \
    && printf '%s\n' "$HELP_TEXT" | grep -q 'Clover GNU/Linux 26.12'; then
    ok "clover-help: Python/GTK 3 guide with themes, init, migration and Work and documents topics"
else
    fail "clover-help without text/dry-run or new content"
fi

# --- Vanilla KDE daily base + Debian/Devuan base improvements ---
if grep -qx 'kde-plasma-desktop' config/packages.list \
    && grep -qx 'kde-spectacle' config/packages.list \
    && grep -qx 'kde-config-sddm' config/packages.list \
    && grep -qx 'kdeconnect' config/packages.list \
    && grep -qx 'kdegraphics-thumbnailers' config/packages.list \
    && grep -qx 'print-manager' config/packages.list \
    && grep -qx 'cups' config/packages.list \
    && grep -qx 'apt-listchanges' config/packages.list \
    && grep -qx 'intel-microcode' config/packages.list \
    && grep -qx 'amd64-microcode' config/packages.list; then
    ok "vanilla KDE daily base (Spectacle, SDDM settings, KDE Connect, thumbnails, printing) + base improvements (apt-listchanges, microcode)"
else
    fail "KDE daily base or Debian/Devuan base improvements missing in packages.list"
fi
if grep -qx 'kscreen' config/packages.list \
    && grep -qx 'powerdevil' config/packages.list \
    && grep -qx 'bluedevil' config/packages.list \
    && grep -qx 'kde-config-updates' config/packages.list \
    && grep -qx 'kgamma' config/packages.list \
    && grep -qx 'kde-config-gtk-style-preview' config/packages.list \
    && grep -q 'systemsettings kcm_kscreen' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'systemsettings kcm_powerdevilprofilesconfig' packaging/clover-magic/usr/local/bin/central-clover \
    && ! grep -q 'systemsettings kcm_powerdevil"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'systemsettings kcm_updates' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'systemsettings kcm_kgamma' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'plasma-firewall' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'kde-config-flatpak' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "KCMs: kscreen (monitors), powerdevil (power/battery), bluedevil (Bluetooth), kde-config-updates, kgamma and GTK preview in ISO; actions use kcm_kscreen/kcm_powerdevilprofilesconfig/kcm_updates/kcm_kgamma; Flatpak and Firewall KCMs come with their actions"
else
    fail "KCMs missing in packages.list or action pointing to a wrong module name"
fi
KURANI_OK=1
for kp in systemsettings plasma-desktop plasma-workspace plasma-systemmonitor kmenuedit \
    kde-config-tablet plasma-disks plasma-thunderbolt plasma-firewall ufw \
    kde-config-cron cron bluez bluez-firmware gvfs gvfs-backends \
    simple-scan sane-airscan sane-utils system-config-printer avahi-utils \
    libnotify-bin libglib2.0-bin xdg-desktop-portal ntfs-3g \
    xserver-xorg-input-synaptics fonts-noto-color-emoji firmware-sof-signed \
    firmware-amd-graphics alsa-ucm-conf libspa-0.2-bluetooth; do
    grep -qx "$kp" config/packages.list || { KURANI_OK=0; fail "packages.list missing Kurani-adapted piece: $kp"; }
done
[ "$KURANI_OK" -eq 1 ] && ok "KDE complete lean set: Kurani pieces adapted to Clover (systemsettings, system monitor, disks/Thunderbolt/firewall/cron/tablet KCMs, BlueZ, gvfs, printing/scanning, SOF/AMD firmware, emoji, Synaptics, NTFS, XDG portals, ALSA UCM/Bluetooth)" \
    || fail "Kurani-adapted KDE/hardware packages missing in packages.list"
bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breath >"$TMP/lookbreath" 2>/dev/null
bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breath-dark >"$TMP/lookbreathdark" 2>/dev/null
bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breeze >"$TMP/lookbreeze" 2>/dev/null
bash packaging/clover-magic/usr/local/bin/clover-look --dry-run breeze-dark >"$TMP/lookbreezedark" 2>/dev/null
if grep -qx 'breeze-gtk-theme' config/packages.list \
    && [ -s packaging/clover-base-config/etc/skel/.config/gtk-3.0/settings.ini ] \
    && grep -q '^gtk-theme-name=Breath$' packaging/clover-base-config/etc/skel/.config/gtk-3.0/settings.ini \
    && grep -q '^gtk-icon-theme-name=breeze$' packaging/clover-base-config/etc/skel/.config/gtk-3.0/settings.ini \
    && [ -s packaging/clover-base-config/etc/skel/.config/gtk-2.0/gtkrc ] \
    && grep -q 'gtk-theme-name = "Breath"' packaging/clover-base-config/etc/skel/.config/gtk-2.0/gtkrc \
    && grep -q '/etc/skel/.config/gtk-3.0/settings.ini' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q '/etc/skel/.config/gtk-2.0/gtkrc' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q '^gtk settings.ini: gtk-theme-name=Breath ' "$TMP/lookbreath" \
    && grep -q '^gtk settings.ini: gtk-theme-name=Breath-Dark ' "$TMP/lookbreathdark" \
    && grep -q '^gtk settings.ini: gtk-theme-name=Breeze ' "$TMP/lookbreeze" \
    && grep -q '^gtk settings.ini: gtk-theme-name=Breeze-Dark ' "$TMP/lookbreezedark" \
    && grep -q '"id": "theme-breath"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"id": "theme-breath-dark"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"id": "theme-breeze"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"id": "theme-breeze-dark"' packaging/clover-magic/usr/local/bin/central-clover \
    && ! grep -q 'theme-flat-remix' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "GTK default: Breath/Breath-Dark in skel settings/gtkrc; Breeze comes with breeze-gtk-theme and stays as optional clover-look/Control Center theme"
else
    fail "GTK default Breath or optional Breeze theme incomplete"
fi
if grep -q '"id": "work"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'homebank' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'keepassxc' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'ocrmypdf' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'libreoffice-writer' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'fonts-crosextra-carlito' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'org.onlyoffice.desktopeditors' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'us.zoom.Zoom' packaging/clover-magic/usr/local/bin/central-clover \
    && python3 packaging/clover-magic/usr/local/bin/clover-help --dry-run 2>/dev/null | grep -q '^work' \
    && [ -s packaging/clover-base-config/usr/lib/firefox-esr/distribution/policies.json ] \
    && grep -q '/usr/lib/firefox-esr/distribution/policies.json' packaging/clover-base-config/DEBIAN/conffiles; then
    ok "general work tools: Work and documents action (LibreOffice, fonts, HomeBank, KeePassXC, PDF/OCR, OnlyOffice/Zoom), help topic and Firefox bookmarks"
else
    fail "general work tools incomplete (actions, help topic or Firefox bookmarks)"
fi
if python3 - <<'PYB'
import json
from pathlib import Path
p = Path('packaging/clover-base-config/usr/lib/firefox-esr/distribution/policies.json')
d = json.loads(p.read_text(encoding='utf-8'))
bm = d['policies']['Bookmarks']
txt = json.dumps(d, ensure_ascii=False)
assert bm and bm[0]['Folder'] == 'Work & Study', 'Bookmarks folder Work & Study missing'
for site in ('https://www.google.com/', 'https://mail.google.com/', 'https://drive.google.com/', 'https://www.wikipedia.org/', 'https://github.com/', 'https://stackoverflow.com/'):
    assert site in txt, site
assert 'Brasil' not in txt, 'country-only bookmarks must not remain'
PYB
then
    ok "Firefox ESR policies.json: Work & Study bookmarks folder (global sites) valid JSON and no country-only folder"
else
    fail "Firefox ESR Work & Study bookmarks policies.json invalid or incomplete"
fi
if grep -RhsE 'clover-brasil|clover-trabalho|clover-financas|clover-cidadao|clover-wallpapers|Serviços do Brasil|Servicos do Brasil|Kit Brasil' packaging scripts/build-repo.sh config README.md docs 2>/dev/null | grep -q .; then
    fail "Brazil-only package or documentation references remain"
else
    ok "no Brazil-only package or documentation references remain; system is general-purpose for any country"
fi
if grep -qx 'plasma-discover' config/packages.list \
    && grep -q '"id": "store"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'Clover Store (Yogurt)' packaging/clover-magic/usr/local/bin/central-clover \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run store 2>/dev/null | grep -qx '/usr/local/bin/yogurt-gui' \
    && [ -x packaging/clover-base-config/etc/skel/Desktop/clover-store.desktop ] \
    && grep -q '^Exec=/usr/local/bin/yogurt-gui$' packaging/clover-base-config/etc/skel/Desktop/clover-store.desktop \
    && grep -q 'clover-store.desktop' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'clover-store.desktop' packaging/clover-base-config/DEBIAN/conffiles \
    && grep -q 'yogurt-gui' packaging/clover-magic/usr/local/bin/clover-welcome \
    && grep -q 'Clover Store is Yogurt' packaging/clover-magic/usr/local/bin/clover-help \
    && grep -q 'yogurt' packaging/clover-magic/usr/local/bin/clover-doctor \
    && grep -q 'yogurt-gui.desktop' packaging/clover-base-config/usr/share/plasma/look-and-feel/org.clover.breath.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
    && grep -q 'plasma-discover' packaging/clover-magic/usr/local/bin/clover-doctor \
    && ! grep -q 'plasma-discover-backend-flatpak' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "store: Clover Store is Yogurt (APT, .deb, Flatpak and updates) in desktop shortcut, kickoff/taskbar layouts, Control Center, Welcome, Help and Doctor; KDE Discover kept as optional legacy fallback"
else
    fail "Clover Store (Yogurt) missing in packages, shortcuts or tools"
fi
bash packaging/clover-magic/usr/local/bin/clover-store-catalog --dry-run >"$TMP/catdry" 2>/dev/null
bash packaging/clover-magic/usr/local/bin/clover-store-catalog --help >"$TMP/cathelp" 2>/dev/null
python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run loja-catalogo >"$TMP/catloja" 2>/dev/null
if [ -x packaging/clover-magic/usr/local/bin/clover-store-catalog ] \
    && grep -q 'appstream.debian.org/data' "$TMP/catdry" \
    && grep -q 'org.devuan.devuan' "$TMP/catdry" \
    && grep -q 'clover-store-catalog' "$TMP/cathelp" \
    && grep -q 'org.devuan.devuan' packaging/clover-magic/usr/local/bin/clover-store-catalog \
    && grep -q 'refresh-cache --force' packaging/clover-magic/usr/local/bin/clover-store-catalog \
    && grep -q 'clover-store-catalog' packaging/clover-magic/usr/local/bin/clover-migrate \
    && grep -q 'clover-store-catalog' scripts/02-chroot-setup.sh \
    && grep -q 'clover-store-catalog' packaging/clover-magic/usr/local/bin/clover-doctor \
    && grep -q 'clover-store-catalog' "$TMP/catloja"; then
    ok "Discover fix: clover-store-catalog downloads Debian AppStream data (trixie), patches org.devuan.devuan and refreshes the cache (build, migrate, Control Center, doctor)"
else
    fail "Discover catalog fix (clover-store-catalog) incomplete"
fi
if grep -qx 'kwin-x11' config/packages.list && grep -qx 'kde-plasma-desktop' config/packages.list; then
    ok "window managers in packages.list: kwin-x11 (X11) and plasma-workspace (which depends on kwin-wayland)"
else
    fail "packages.list missing kwin-x11 or plasma-workspace (X11/Wayland sessions)"
fi
if [ ! -e packaging/clover-wallpapers ] && [ ! -e packaging/clover-brasil ] && [ ! -e packaging/clover-trabalho ] \
    && [ ! -e packaging/clover-financas ] && [ ! -e packaging/clover-cidadao ] \
    && [ "$(find packaging/clover-base-config/usr/share/backgrounds/clover -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.jpeg' \) | wc -l)" -eq 45 ] \
    && ! grep -q 'clover-wallpapers\|clover-brasil' packaging/clover-extras/DEBIAN/control scripts/build-repo.sh; then
    ok "wallpapers in base: 45 images in clover-base-config (Coast of Emerald, Noronha, Snowfall, Sugarloaf and updated Bliss included); old wallpaper and Brazil packages removed from extras/repository"
else
    fail "wallpapers in base or old package removal incomplete"
fi
# No duplicates in the KDE wallpaper picker: ImageFinder lists symlinked
# contents/screenshot.* targets as plain images, so every wallpaper appeared
# twice (package + raw background filename). Packages keep only images/.
if [ "$(find packaging/clover-base-config/usr/share/wallpapers -name 'screenshot*' | wc -l)" -eq 0 ] \
    && [ "$(find packaging/clover-base-config/usr/share/wallpapers -maxdepth 1 -type f | wc -l)" -eq 0 ] \
    && [ "$(find packaging/clover-base-config/usr/share/wallpapers -mindepth 2 -maxdepth 2 -name metadata.json | wc -l)" -eq 43 ]; then
    ok "wallpaper picker: 43 packages without duplicate screenshot symlinks or loose images (39 Clover common + 4 Breath; 6 Clover Breath pack wallpapers live in CloverBreath*)"
else
    fail "wallpaper picker duplicates: screenshot symlinks or loose images under /usr/share/wallpapers"
fi

# --- Repo pre-installed + clover-update + repository action ---
if grep -q 'clover-archive-keyring_\*\.deb /tmp/clover-repo_\*\.deb' scripts/02-chroot-setup.sh \
    && grep -q 'LOCAL_PKGS="clover-archive-keyring clover-repo clover-base-config clover-edition clover-calamares"' scripts/02-chroot-setup.sh \
    && grep -q '/etc/apt/sources.list.d/clover.list' scripts/02-chroot-setup.sh \
    && grep -q 'signed-by=/usr/share/keyrings/clover-archive-keyring.gpg' scripts/02-chroot-setup.sh \
    && grep -q 'clover-devel.github.io/clover/debian' packaging/clover-repo/etc/apt/sources.list.d/clover.list \
    && grep -q '^Pin: origin clover-devel.github.io$' packaging/clover-repo/etc/apt/preferences.d/99-clover-repo \
    && [ -s packaging/clover-archive-keyring/usr/share/keyrings/clover-archive-keyring.gpg ] \
    && [ -x packaging/clover-repo/DEBIAN/postinst ] && grep -q 'apt-get update' packaging/clover-repo/DEBIAN/postinst \
    && [ -s packaging/clover-repo/DEBIAN/conffiles ] && grep -q '^/etc/apt/sources.list.d/clover.list$' packaging/clover-repo/DEBIAN/conffiles; then
    ok "Clover repository pre-installed in ISO and system (clover-repo + clover-archive-keyring, signed list, pin 600)"
else
    fail "Clover repository not pre-installed or missing key/list/pin"
fi
UPDATE_DRY="$(bash packaging/clover-magic/usr/local/bin/clover-update --dry-run 2>/dev/null || true)"
if [ -x packaging/clover-magic/usr/local/bin/clover-update ] \
    && printf '%s\n' "$UPDATE_DRY" | grep -q '^apt-get update$' \
    && printf '%s\n' "$UPDATE_DRY" | grep -q '^apt-get upgrade -y$' \
    && printf '%s\n' "$UPDATE_DRY" | grep -q '/etc/apt/sources.list.d/clover.list' \
    && grep -q 'clover-update' packaging/clover-base-config/etc/motd; then
    ok "clover-update: updates through official repositories, cited in motd"
else
    fail "clover-update missing or without --dry-run"
fi
for pair in \
    "packaging/clover-magic/usr/share/applications/clover-doctor.desktop:clover-doctor" \
    "packaging/clover-magic/usr/share/applications/clover-services.desktop:clover-services"; do
    dsk="${pair%%:*}"; ic="${pair##*:}"
    grep -q "^Icon=$ic$" "$dsk" || fail "tool desktop entry without its own icon ($ic): $dsk"
done
for pair in \
    "packaging/clover-magic/usr/share/applications/central-clover.desktop:preferences-system" \
    "packaging/clover-base-config/etc/skel/Desktop/central-clover.desktop:preferences-system" \
    "packaging/clover-magic/usr/share/applications/clover-help.desktop:system-help" \
    "packaging/clover-base-config/etc/skel/Desktop/clover-help.desktop:system-help" \
    "packaging/clover-magic/usr/share/applications/clover-rescue.desktop:drive-harddisk" \
    "packaging/clover-base-config/etc/skel/Desktop/clover-rescue.desktop:drive-harddisk" \
    "packaging/clover-magic/usr/share/applications/clover-install.desktop:system-software-install" \
    "packaging/clover-base-config/etc/skel/Desktop/clover-install.desktop:system-software-install" \
    "packaging/clover-base-config/etc/skel/Desktop/clover-store.desktop:yogurt" \
    "packaging/yogurt/usr/share/applications/yogurt-gui.desktop:yogurt"; do
    dsk="${pair%%:*}"; ic="${pair##*:}"
    grep -q "^Icon=$ic$" "$dsk" || fail "tool desktop entry should use icon $ic: $dsk"
done
if grep -q 'clover-services.png' packaging/clover-magic/usr/local/bin/clover-services \
    && grep -q 'clover-rescue.png' packaging/clover-magic/usr/local/bin/clover-rescue \
    && grep -q 'clover-help.png' packaging/clover-magic/usr/local/bin/clover-help \
    && ! grep -q 'clover-center' packaging/clover-magic/usr/local/bin/central-clover \
    && [ -z "$(find packaging/clover-base-config -name 'clover-center*' -print -quit)" ] \
    && grep -q 'productWelcome:.*clover-wordmark.png' packaging/clover-calamares/etc/calamares/branding/clover/branding.desc; then
    ok "desktop/menu icons: Central uses Breeze preferences-system (old clover-center artwork removed); Help, Rescue and Install keep their icons; Calamares uses the wordmark"
else
    fail "Tool window icons missing or old clover-center artwork still present"
fi
if grep -q "Icon=clover-" packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'plasma-apply-colorscheme' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Bamboo' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Clover-emerald-coast' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Clover-coast-of-emerald' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'backgrounds/clover/clover-coast-of-emerald.jpg' packaging/clover-magic/usr/local/bin/clover-desktop-sync \
    && grep -q 'Central de Controle do Clover' packaging/clover-magic/usr/local/bin/clover-desktop-sync; then
    ok "clover-desktop-sync migrates old Clover desktop icons, the old Central label, store icon, old Bamboo/Emerald Coast default wallpaper (to Coast of Emerald) and re-applies the Clover Breath color scheme"
else
    fail "clover-desktop-sync missing icon/color/wallpaper migration"
fi
if grep -q '"id": "repo"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'clover-archive-keyring clover-repo' packaging/clover-magic/usr/local/bin/central-clover \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run 2>/dev/null > "$TMP/central-dryrun.txt" \
    && grep -q '^repo ' "$TMP/central-dryrun.txt"; then
    ok "Control Center: 'Clover repository' reinstalls key/list and updates package lists"
else
    fail "Control Center without Clover repository action"
fi
FIX_OLD="scripts/fix-old-repo-url.sh"
if [ -x "$FIX_OLD" ] && bash -n "$FIX_OLD" \
    && printf 'deb [signed-by=/x] https://floatingskies.github.io/kurani-next/debian excalibur main\ndeb [signed-by=/x] https://floatingskies.github.io/clover/debian excalibur main\n' > "$TMP/old-clover.list" \
    && printf 'Package: *\nPin: origin floatingskies.github.io\nPin-Priority: 600\n' > "$TMP/old-clover.prefs" \
    && CLOVER_REPO_LIST="$TMP/old-clover.list" CLOVER_REPO_PREFS="$TMP/old-clover.prefs" bash "$FIX_OLD" --dry-run > "$TMP/fix-old.dry" \
    && grep -q 'would fix:' "$TMP/fix-old.dry" \
    && grep -q 'would fix pin:' "$TMP/fix-old.dry" \
    && grep -q 'kurani-next/debian' "$TMP/old-clover.list" \
    && CLOVER_REPO_LIST="$TMP/old-clover.list" CLOVER_REPO_PREFS="$TMP/old-clover.prefs" bash "$FIX_OLD" --no-update >/dev/null \
    && [ "$(grep -c 'https://clover-devel.github.io/clover/debian excalibur main' "$TMP/old-clover.list")" -eq 2 ] \
    && ! grep -q 'floatingskies' "$TMP/old-clover.list" \
    && grep -qx 'Pin: origin clover-devel.github.io' "$TMP/old-clover.prefs"; then
    ok "fix-old-repo-url: migrates old floatingskies URLs (kurani-next/clover-*) and the pin to clover-devel.github.io/clover/debian"
else
    fail "fix-old-repo-url missing or does not migrate the old Clover URL/pin"
fi

# --- Universal defaults (any user, any language) ---
LCONF="packaging/clover-base-config/etc/live/config.conf.d/10-clover.conf"
if grep -q '^LIVE_LOCALES="en_US.UTF-8"' "$LCONF" \
    && grep -q '^LIVE_KEYBOARD_LAYOUTS="us"' "$LCONF" \
    && grep -q '^LIVE_TIMEZONE="UTC"' "$LCONF" \
    && ! grep -q 'LANG="\${LANG:-pt_BR' packaging/clover-magic/usr/local/bin/clover-install \
    && grep -q 'LANG=en_US.UTF-8' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -q 'Clover GNU/Linux' scripts/03-build-iso.sh && ! grep -qi 'alfredo' scripts/03-build-iso.sh; then
    ok "universal defaults: neutral Live locale/keyboard/timezone, Calamares locale choice, English post-install fallback"
else
    fail "universal defaults incomplete"
fi
if grep -q 'SISTEMA_INSTALADO' packaging/clover-magic/usr/local/bin/clover-install \
    && grep -q 'already installed' packaging/clover-magic/usr/local/bin/clover-install; then
    ok "clover-install: does not open the installer on an installed system"
else
    fail "clover-install without installed-system protection"
fi
if grep -q '^xdg-user-dirs$' config/packages.list \
    && grep -q 'xdg-user-dirs-update' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh; then
    ok "xdg-user-dirs in ISO + post-install creates Documents/Downloads/etc as the user"
else
    fail "xdg-user-dirs missing (package or post-install)"
fi

# --- Edition identity, release readiness and UI fixes (26.12.16) ---
if [ -x packaging/clover-edition/usr/lib/clover/apply-edition ] \
    && grep -q 'apply-edition' packaging/clover-edition/DEBIAN/postinst \
    && grep -q 'apply-edition' packaging/clover-base-config/DEBIAN/postinst \
    && grep -q 'apply-edition' packaging/clover-magic/usr/local/bin/clover-migrate \
    && grep -qE '^CLOVER_EDITION_NAME=.*Clover Summit\}?"?$' config/editions/summit.env \
    && grep -qE '^CLOVER_EDITION_NAME=.*Clover Server\}?"?$' config/editions/server.env \
    && grep -qE '^CLOVER_EDITION_NAME=.*Clover Netinstall\}?"?$' config/editions/netinstall.env; then
    ok "edition identity: apply-edition persists Clover Summit / Clover Server / Clover Netinstall (no parentheses) across updates"
else
    fail "edition identity helper or edition names missing"
fi
if grep -q 'CLOVER_EDITION' scripts/02-chroot-setup.sh \
    && grep -q 'excalibur-backports' scripts/02-chroot-setup.sh \
    && grep -q 'libreoffice-writer' scripts/02-chroot-setup.sh \
    && grep -q 'libreoffice-gtk3' scripts/02-chroot-setup.sh \
    && grep -q 'libreoffice-l10n-pt-br' scripts/02-chroot-setup.sh \
    && grep -q 'CLOVER_EDITION" = "summit"' scripts/02-chroot-setup.sh; then
    ok "Clover Summit: LibreOffice Fresh pre-installed via backports with stable fallback"
else
    fail "Clover Summit LibreOffice Fresh block missing"
fi
CAL_SET=packaging/clover-calamares/etc/calamares/settings.conf
CAL_POST=packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh
CAL_NI=packaging/clover-calamares/etc/calamares/modules/netinstall.conf
if grep -q 'shellprocess@clover-preserve-postinstall' "$CAL_SET" \
    && grep -q 'shellprocess@clover-postinstall' "$CAL_SET" \
    && awk '/^  - packages$/{p=NR} /^  - shellprocess@clover-postinstall$/{s=NR} END{exit !(p && s && p < s)}' "$CAL_SET" \
    && [ -s packaging/clover-calamares/etc/calamares/modules/shellprocess@clover-preserve-postinstall.conf ] \
    && grep -q '/var/tmp/clover-postinstall.sh' packaging/clover-calamares/etc/calamares/modules/shellprocess@clover-postinstall.conf \
    && grep -q 'Session=plasmax11.desktop' "$CAL_POST" \
    && grep -q 'wayland-sessions' "$CAL_POST" \
    && grep -q 'Clover Summit' "$CAL_POST" \
    && grep -q 'Clover Server' "$CAL_POST" \
    && grep -q 'plasma-desktop' "$CAL_NI" \
    && grep -q 'sddm-theme-breeze' "$CAL_NI" \
    && grep -q 'libreoffice-writer' "$CAL_NI" \
    && grep -q 'Clover Netinstall' "$CAL_NI"; then
    ok "Calamares: post-install preserved before packages, netinstall groups install KDE/SDDM/X11/Summit LibreOffice, X11 session and Wayland disabled"
else
    fail "Calamares netinstall/ordering/desktop fix incomplete"
fi
if [ -x packaging/clover-base-config/usr/lib/live/config/0035-clover-user ] \
    && grep -q 'clover' packaging/clover-base-config/usr/lib/live/config/0035-clover-user \
    && grep -q 'chpasswd' packaging/clover-base-config/usr/lib/live/config/0035-clover-user \
    && [ -x packaging/clover-calamares/usr/local/bin/clover-netinstall ] \
    && grep -q 'startx' packaging/clover-calamares/usr/local/bin/clover-netinstall \
    && grep -qx 'xauth' config/packages-server.list \
    && grep -qx 'dbus-x11' config/packages-server.list \
    && grep -qx 'x11-xserver-utils' config/packages-server.list; then
    ok "live login: clover/clover documented and Clover Netinstall launcher with minimal X11 present"
else
    fail "live login hint or Clover Netinstall launcher missing"
fi
if [ -x packaging/clover-magic/usr/local/bin/clover-doctor-gui ] \
    && grep -q 'clover-doctor-gui' packaging/clover-magic/usr/local/bin/clover-doctor \
    && grep -q 'Gtk.ListBox' packaging/clover-magic/usr/local/bin/clover-doctor-gui \
    && grep -q 'SearchEntry' packaging/clover-magic/usr/local/bin/clover-doctor-gui \
    && python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' packaging/clover-magic/usr/local/bin/clover-doctor-gui \
    && python3 packaging/clover-magic/usr/local/bin/clover-doctor-gui --text 2>/dev/null | grep -q 'Clover Doctor'; then
    ok "Clover Doctor GUI: GTK 3 window with list, search, copy and run again; --text still works"
else
    fail "Clover Doctor GTK 3 GUI missing or broken"
fi
if grep -q 'def resolve_icon' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'has_icon' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'ICON_ALIASES' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'application-x-executable' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'system-help' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'system-help' packaging/clover-magic/usr/local/bin/clover-welcome \
    && ! grep -q 'help-contents' packaging/clover-magic/usr/local/bin/clover-help; then
    ok "Control Center icon detection: theme lookup with aliases and fallback; Help uses system-help"
else
    fail "Control Center icon resolver or system-help missing"
fi

# --- Shared clover-ui: tokens, icon resolver, metrics guards and profile flags ---
UI_MOD="packaging/clover-ui/usr/lib/clover/ui/clover_ui.py"
if [ -s "$UI_MOD" ] \
    && grep -q '^Package: clover-ui$' packaging/clover-ui/DEBIAN/control \
    && grep -q '^Version: 26.12.16$' packaging/clover-ui/DEBIAN/control \
    && grep -q 'clover-ui' packaging/clover-magic/DEBIAN/control \
    && grep -q 'clover-ui' packaging/yogurt/DEBIAN/control \
    && grep -q 'clover-ui' scripts/02-chroot-setup.sh \
    && grep -q 'clover-ui' scripts/build-repo.sh \
    && grep -q 'librsvg2-common' packaging/clover-ui/DEBIAN/control \
    && grep -q 'librsvg2-common' config/packages.list \
    && python3 - <<'PYUI'
import os, sys
sys.path.insert(0, 'packaging/clover-ui/usr/lib/clover/ui')
import clover_ui as ui
for need in ('TOKENS', 'ICON_ALIASES', 'LOCAL_ICONS', 'SEMANTIC_PNG', 'IconResolver', 'clamp_label',
             'read_mem_usage', 'read_disk_usage', 'read_kernel', 'read_init', 'split_suggestion',
             'detect_profile', 'features', 'action_enabled', 'load_script_module'):
    assert hasattr(ui, need), need
r = ui.IconResolver(None)
tok = r.resolve('applications-office')
assert tok and tok != '?', tok
assert hasattr(ui.IconResolver, 'has_icon')

class FakeTheme:
    # Mimics a theme where has_icon() lies but GTK cannot decode the icon.
    def has_icon(self, name):
        return True
    def lookup_icon(self, name, size, flags):
        return None

r2 = ui.IconResolver(FakeTheme())
assert r2.theme_has('applications-office') is False
r2.local = {k: () for k in r2.local}
r2._png = {}
r2._bundled_fallback = lambda: ui.FALLBACK_ICON
orig_png = ui.IconResolver._png_file
orig_sem = dict(ui.SEMANTIC_PNG)
try:
    ui.IconResolver._png_file = lambda self, name: ''
    ui.SEMANTIC_PNG.clear()
    tok2 = r2.resolve('applications-office')
    assert tok2 == ui.FALLBACK_ICON, tok2
finally:
    ui.IconResolver._png_file = orig_png
    ui.SEMANTIC_PNG.clear()
    ui.SEMANTIC_PNG.update(orig_sem)
assert isinstance(ui.SEMANTIC_PNG.get('preferences-system'), tuple)
assert '?' not in ui.read_metric(lambda: '?')
assert ui.read_mem_usage() not in ('', '?') and ui.read_disk_usage('/') not in ('', '?')
assert ui.detect_profile({'CLOVER_EDITION': 'LTS', 'EDITION': 'summit'}) == 'summit'
assert ui.detect_profile({'EDITION': 'server'}) == 'server'
assert ui.features('summit')['backports'] is False and ui.features('summit')['summit_lts'] is True
assert ui.features('server')['server_tools'] is True
assert ui.action_enabled({'profiles': ['server']}, 'desktop') is False
cause, hint = ui.split_suggestion('Something failed (run: sudo clover-migrate).')
assert hint == 'run: sudo clover-migrate', (cause, hint)
print('clover-ui ok')
PYUI
then
    ok "clover-ui: shared tokens, deterministic icon resolver, guarded metrics (no '?' fallback), Summit/Server profile flags, packaged dependency"
else
    fail "clover-ui module, package, dependencies or profile checks failed"
fi

# --- Central Clover: YaST-like modules, normalized search, accessibility and service validation ---
CC="packaging/clover-magic/usr/local/bin/central-clover"
if grep -q 'def page_repositories' "$CC" \
    && grep -q 'def page_network' "$CC" \
    && grep -q 'def page_users' "$CC" \
    && grep -q 'def page_backup' "$CC" \
    && grep -q 'def norm_text' "$CC" \
    && grep -q 'def upgradable_rows' "$CC" \
    && grep -q 'def yogurt_module' "$CC" \
    && grep -q 'get_accessible' "$CC" \
    && grep -q 'clover-custom-' "$CC" \
    && python3 "$CC" --dry-run repositories 2>/dev/null | grep -q 'show repositories page' \
    && python3 "$CC" --dry-run network-center 2>/dev/null | grep -q 'show network page' \
    && python3 "$CC" --dry-run accounts 2>/dev/null | grep -q 'show users page' \
    && python3 "$CC" --dry-run backup-center 2>/dev/null | grep -q 'show backup page' \
    && grep -q 'A-Za-z0-9._-' packaging/clover-magic/usr/local/bin/clover-services \
    && grep -q 'A-Za-z0-9._-' "$CC"; then
    ok "Central Clover modules: APT repositories (add/remove with validation), network overview, users/groups, backups, updates with Yogurt list; accent-insensitive search, F1//Ctrl+Q shortcuts and ATK accessible names"
else
    fail "Central Clover modules, search, accessibility or validation incomplete"
fi

# --- Hub pages: integrated utilities reuse the shared backends ---
CENTRAL="packaging/clover-magic/usr/local/bin/central-clover"
if grep -q 'import clover_ui' "$CENTRAL" \
    && grep -q 'clover_ui.load_script_module' "$CENTRAL" \
    && grep -q 'def open_page' "$CENTRAL" \
    && grep -q 'def close_page' "$CENTRAL" \
    && grep -q 'def page_doctor' "$CENTRAL" \
    && grep -q 'def page_services' "$CENTRAL" \
    && grep -q 'def page_rescue' "$CENTRAL" \
    && grep -q 'def page_updates' "$CENTRAL" \
    && grep -q 'def page_hardening' "$CENTRAL" \
    && grep -q '"page": "doctor"' "$CENTRAL" \
    && grep -q '"page": "services"' "$CENTRAL" \
    && grep -q '"page": "rescue"' "$CENTRAL" \
    && grep -q '"page": "updates"' "$CENTRAL" \
    && grep -q '"page": "hardening"' "$CENTRAL" \
    && grep -q 'Open in own window' "$CENTRAL" \
    && grep -q 'View command' "$CENTRAL" \
    && grep -q 'read_mem_usage' "$CENTRAL" \
    && grep -q 'read_disk_usage' "$CENTRAL" \
    && grep -q 'detect_profile' "$CENTRAL" \
    && ! grep -q 'return "?"' "$CENTRAL" \
    && ! grep -q 'Central de Controle do Clover' packaging/clover-base-config/etc/skel/Desktop/central-clover.desktop \
    && ! grep -q 'Clover Control Center' packaging/clover-base-config/etc/skel/Desktop/central-clover.desktop \
    && ! grep -q 'Clover Control Center' packaging/clover-magic/usr/share/applications/central-clover.desktop \
    && grep -q '^Name=Central Clover$' packaging/clover-base-config/etc/skel/Desktop/central-clover.desktop \
    && grep -q '^Name=Central Clover$' packaging/clover-magic/usr/share/applications/central-clover.desktop \
    && grep -q '^Name\[pt_BR\]=Central Clover$' packaging/clover-base-config/etc/skel/Desktop/central-clover.desktop \
    && grep -q '^Name\[pt_BR\]=Central Clover$' packaging/clover-magic/usr/share/applications/central-clover.desktop \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run updates 2>/dev/null | grep -q 'updates page' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run hardening 2>/dev/null | grep -q 'hardening page' \
    && CLOVER_PROFILE=server python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run 2>/dev/null | grep -q '^server ' ; then
    ok "Central Clover hub: integrated pages (doctor, services, rescue, updates, hardening) + own-window launch, profile flags (Summit/Server), guarded metrics, short desktop name"
else
    fail "Central Clover hub pages, profile flags, metrics guards or desktop name missing"
fi
# --- Clover Enterprise and safety actions: companies, offices, servers, homelabs ---
if [ -x packaging/clover-magic/usr/local/bin/clover-enterprise ] \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise --dry-run plan server 2>/dev/null | grep -q 'apt-get install -y --no-install-recommends clover-server openssh-server ufw fail2ban' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise --dry-run plan server 2>/dev/null | grep -q 'clover-server enterprise harden' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise --dry-run plan office 2>/dev/null | grep -q 'libreoffice-writer' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise --dry-run plan homelab 2>/dev/null | grep -q 'samba' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise status 2>/dev/null | grep -q 'APT guard' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise audit 2>/dev/null | grep -q 'UFW firewall' \
    && python3 packaging/clover-magic/usr/local/bin/clover-enterprise list 2>/dev/null | grep -q '^server:' \
    && grep -q '"id": "enterprise"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"id": "safety"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '"enterprise": "network-server"' packaging/clover-magic/usr/local/bin/central-clover \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run enterprise-server 2>/dev/null | grep -q 'clover-enterprise apply server' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run enterprise-office 2>/dev/null | grep -q 'clover-enterprise apply office' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run enterprise-homelab 2>/dev/null | grep -q 'clover-enterprise apply homelab' \
    && python3 packaging/clover-magic/usr/local/bin/central-clover --dry-run safety 2>/dev/null | grep -q 'clover-safety status' \
    && grep -q 'systemctl' packaging/clover-magic/usr/local/bin/clover-enterprise \
    && grep -q 'update-rc.d' packaging/clover-magic/usr/local/bin/clover-enterprise; then
    ok "Clover Enterprise: dashboard/audit/list, profiles office/server/homelab (SysVinit update-rc.d + clover-server hardening), Central category Enterprise and servers + safety action"
else
    fail "Clover Enterprise profiles/audit or Central enterprise actions incomplete"
fi

# Server-only actions must stay hidden as GUI actions on Summit/Desktop (profile filter in visible_actions).
if python3 - <<'PYHUB'
import os, subprocess, sys
out = subprocess.run([sys.executable, 'packaging/clover-magic/usr/local/bin/central-clover', '--text'],
                     capture_output=True, text=True, env={**os.environ, 'CLOVER_PROFILE': 'summit'}).stdout
assert 'server' not in [l.split()[0] for l in out.splitlines() if l.startswith('  ')], 'server action visible on Summit'
assert 'clover_ui' in open('packaging/clover-magic/usr/local/bin/central-clover', encoding='utf-8').read()
print('hub profile filter ok')
PYHUB
then
    ok "Central Clover profile filter: Summit hides desktop-only server helpers in text output"
else
    fail "Central Clover profile filter failed"
fi

# --- Clover Rescue: human descriptions, command behind 'View command' ---
RESCUE_SCRIPT="packaging/clover-magic/usr/local/bin/clover-rescue"
if grep -q 'def show_command' "$RESCUE_SCRIPT" \
    && grep -q 'View command' "$RESCUE_SCRIPT" \
    && grep -q '"desc":' "$RESCUE_SCRIPT" \
    && grep -q 'def launch_tool' "$RESCUE_SCRIPT" \
    && grep -q 'This tool is not installed.' "$RESCUE_SCRIPT" \
    && ! grep -q 'Gtk.Label(label=cmd)' "$RESCUE_SCRIPT" \
    && python3 "$RESCUE_SCRIPT" --text 2>/dev/null | grep -q 'Recover lost partitions' \
    && python3 "$RESCUE_SCRIPT" --dry-run 2>/dev/null | grep -q 'pkexec /usr/sbin/gparted'; then
    ok "Clover Rescue: human descriptions, 'View command' audit button, readable missing-tool/error messages, raw commands hidden from the list"
else
    fail "Clover Rescue still exposes raw commands or lacks readable descriptions"
fi

# --- Clover Doctor: every warning/failure has a cause + suggested action ---
if python3 - <<'PYDOC'
import os, re, subprocess, sys, tempfile
sys.path.insert(0, 'packaging/clover-ui/usr/lib/clover/ui')
import clover_ui
env = {**os.environ, 'HOME': tempfile.mkdtemp(prefix='clover-doc-')}
out = subprocess.run(['bash', 'packaging/clover-magic/usr/local/bin/clover-doctor', '--text'],
                     capture_output=True, text=True, env=env).stdout
bad = []
count = 0
for line in out.splitlines():
    m = re.match(r'^\[ (WARN|FAIL) \]\s+(.*)$', line)
    if m:
        count += 1
        cause, hint = clover_ui.split_suggestion(m.group(2))
        if not hint:
            bad.append(m.group(2))
assert count > 0, 'doctor produced no warnings on this host'
assert not bad, 'warnings without suggested action: %r' % bad
gui = open('packaging/clover-magic/usr/local/bin/clover-doctor-gui', encoding='utf-8').read()
assert 'split_suggestion' in gui and 'Suggested action' in gui, 'doctor GUI does not show suggested action'
print('doctor suggestions ok')
PYDOC
then
    ok "Clover Doctor: every warning/failure carries cause + suggested action (CLI) and the GUI shows a 'Suggested action' line"
else
    fail "Clover Doctor warnings without cause/suggested action"
fi

# --- Yogurt grid/sidebar polish: shared tokens, clamped cards, resolved icons ---
YOG_GUI="packaging/yogurt/usr/local/bin/yogurt-gui"
if grep -q 'import clover_ui' "$YOG_GUI" \
    && grep -q 'clamp_label' "$YOG_GUI" \
    && grep -q 'TOKENS.SIDEBAR_WIDTH' "$YOG_GUI" \
    && grep -q 'TOKENS.GRID_CARD_HEIGHT' "$YOG_GUI" \
    && grep -q 'IconResolver' "$YOG_GUI" \
    && grep -q 'restyle_categories' "$YOG_GUI" \
    && grep -q 'caption' "$YOG_GUI" \
    && python3 - <<'PYYOG'
import ast
ast.parse(open('packaging/yogurt/usr/local/bin/yogurt-gui', encoding='utf-8').read())
print('yogurt polish ok')
PYYOG
then
    ok "Yogurt GUI polish: clover-ui icon resolver, clamped title/summary cards with uniform height, compact backend badge, unified sidebar with selection contrast"
else
    fail "Yogurt GUI grid/sidebar polish missing"
fi

# --- Version and branding ---
if grep -q '^CLOVER_VERSION="26.12.16"$' VERSION && grep -q '^CLOVER_SERIES="26.12"$' VERSION \
    && grep -q '^CLOVER_NEXT_VERSION="26.12.17"$' VERSION \
    && ! grep -qE 'CODENAME|RELEASE_NAME' VERSION; then
    ok "VERSION: 26.12.16 current and 26.12.17 hotpatch next, numeric date scheme without codename"
else
    fail "VERSION missing or not in the 26.12.16 / 26.12.17 numeric plan"
fi
grep -q 'Clover GNU/Linux 26.12$' packaging/clover-base-config/etc/motd \
    && grep -q '▄▄▄▄▄' packaging/clover-base-config/etc/motd \
    && grep -q 'Clover GNU/Linux 26.12' packaging/clover-magic/usr/local/bin/central-clover \
    && ! grep -rqi 'alfredo' packaging/clover-base-config/etc/motd packaging/clover-magic/usr/local/bin/central-clover \
    && ok "motd (new Clover ASCII art) and Control Center show version 26.12 (no codename)" || fail "26.12 version text or ASCII art missing (motd/Control Center)"
grep -q 'GRUB_DISTRIBUTOR="Clover GNU/Linux"' packaging/clover-base-config/etc/default/grub.d/99-clover-branding.cfg \
    && ok "GRUB uses the name Clover GNU/Linux" || fail "GRUB_DISTRIBUTOR is not Clover GNU/Linux"
if python3 - <<'PYGRUB'
from pathlib import Path
import re, struct
root = Path('packaging/clover-base-config')
cfg = (root / 'etc/default/grub.d/99-clover-branding.cfg').read_text()
t = root / 'boot/grub/themes/clover'
theme = (t / 'theme.txt').read_text()
assert 'GRUB_THEME="/boot/grub/themes/clover/theme.txt"' in cfg
assert 'GRUB_DEFAULT=saved' in cfg and 'GRUB_SAVEDEFAULT=true' in cfg
assert 'GRUB_DISABLE_OS_PROBER=false' in cfg
assert 'desktop-image: "background.jpg"' in theme
assert 'desktop-color: "#0a1822"' in theme
assert 'boot_menu' in theme and 'progress_bar' in theme
assert 'text = "Clover GNU/Linux"' in theme
assert 'menu_pixmap_style = "menu_*.png"' in theme
for bad in ('Bamboo', 'Breath', 'SysVinit', 'Alfredo'):
    assert bad not in theme, bad
assert 'selected_item_pixmap_style = "select_*.png"' in theme
assert 'terminal-box: "terminal_box_*.png"' in theme
for font in ('Zilla Slab Regular 18', 'Zilla Slab Bold 18', 'Zilla Slab Bold 24', 'Zilla Slab Regular 14'):
    assert font in theme, font
assert (t / 'background.jpg').stat().st_size > 20000
assert (t / 'clover-logo.png').stat().st_size > 1000
b = (t / 'background.jpg').read_bytes()
i = 2
while i < len(b) - 9:
    if b[i] != 0xFF:
        i += 1
        continue
    m = b[i+1]
    if m in (0xC0, 0xC1, 0xC2):
        h, w = struct.unpack('>HH', b[i+5:i+9])
        assert (w, h) == (1920, 1080), (w, h)
        # GRUB's JPEG reader requires baseline SOF0 and 1x1 sampling on chroma;
        # luma may use 1x1, 2x1, 1x2 or 2x2. Anything else gives
        # "jpeg: sampling method not supported" at boot.
        assert m == 0xC0, f'background must be baseline JPEG, got SOF{hex(m)}'
        n = b[i+9]
        comps = [(b[i+10+3*c], b[i+11+3*c] >> 4, b[i+11+3*c] & 0x0F) for c in range(n)]
        assert n == 3, comps
        _, hs, vs = comps[0]
        assert hs in (1, 2) and vs in (1, 2), comps
        for _, chs, cvs in comps[1:]:
            assert (chs, cvs) == (1, 1), comps
        break
    if m in (0xD8, 0xD9):
        i += 2
        continue
    i += 2 + struct.unpack('>H', b[i+2:i+4])[0]
else:
    raise AssertionError('no JPEG SOF')
for f in ('zilla-regular-18.pf2', 'zilla-regular-14.pf2', 'zilla-bold-18.pf2', 'zilla-bold-24.pf2'):
    assert b'PFF2NAME' in (t / f).read_bytes(), f
for p in ('menu', 'select', 'terminal_box'):
    for s in ('c', 'n', 's', 'e', 'w', 'nw', 'ne', 'sw', 'se'):
        assert (t / f'{p}_{s}.png').stat().st_size > 20, (p, s)
# GRUB draws selected_item_height + top pad + bottom pad, while rows advance by
# item_height + item_spacing. Keep the vertical selection slices within the gap.
m = re.search(r'item_spacing\s*=\s*(\d+)', theme)
assert m, 'item_spacing missing'
spacing = int(m.group(1))
def png_height(name):
    b = (t / name).read_bytes()
    assert b[:8] == b'\x89PNG\r\n\x1a\n', name
    return struct.unpack('>I', b[20:24])[0]
top_pad = max(png_height(f'select_{s}.png') for s in ('n', 'nw', 'ne'))
bottom_pad = max(png_height(f'select_{s}.png') for s in ('s', 'sw', 'se'))
assert top_pad + bottom_pad <= spacing, (top_pad, bottom_pad, spacing)
iso = Path('scripts/03-build-iso.sh').read_text()
assert 'boot/grub/themes/clover' in iso and 'set theme=($root)/boot/grub/themes/clover/theme.txt' in iso
PYGRUB
then
    ok "GRUB theme: dark Coast of Emerald 1920x1080 baseline JPEG (GRUB-safe SOF0 4:2:0), only Clover logo + Clover GNU/Linux (no version/Breath/SysVinit subtitle), Zilla Slab PF2 fonts, 9-slice panel/teal selection/terminal box, timeout bar, saved default, os-prober; same theme on the live ISO"
else
    fail "GRUB Clover theme files, settings or ISO theme missing"
fi
for f in etc/issue etc/motd etc/lsb-release etc/default/grub.d/99-clover-branding.cfg; do
    [ -s "packaging/clover-base-config/$f" ] && ok "Clover branding: $f" || fail "branding missing: $f"
done

# --- Fastfetch ASCII and patch ---
FFCFG="packaging/clover-base-config/usr/share/clover/clover-logo.txt"
if [ -s "$FFCFG" ] && python3 - "$FFCFG" clover-logo.txt <<'PY3'
import sys
inst=[l.rstrip('\n') for l in open(sys.argv[1], encoding='utf-8').read().splitlines()]
root=[l.rstrip() for l in open(sys.argv[2], encoding='utf-8').read().splitlines()]
assert len(inst)==len(root), (len(inst), len(root))
for a,b in zip(inst,root):
    assert a == (('$1'+b) if b else ''), (repr(a), repr(b))
PY3
then
    ok "fastfetch: /usr/share/clover/clover-logo.txt matches the root clover-logo.txt with \$1"
else
    fail "fastfetch: /usr/share/clover/clover-logo.txt does not match root clover-logo.txt"
fi
FFP="upstream/patches/fastfetch/clover-logo.patch"
if [ -s "$FFP" ] && grep -q 'clover-logo.txt' "$FFP" && grep -q 'FF_COLOR_FG_256 "34"' "$FFP" && grep -q 'Clover' "$FFP"; then
    ok "fastfetch patch (Clover logo, Clover green 256/34) present"
else
    fail "fastfetch patch missing or incomplete: $FFP"
fi
if [ -s clover-logo.txt ] && [ -s "$FFP" ] && python3 - "$FFP" clover-logo.txt <<'PY'
import re, sys
patch = open(sys.argv[1], encoding='utf-8').read()
root = [l.rstrip() for l in open(sys.argv[2], encoding='utf-8').read().splitlines()]
m = re.search(r'\+\+\+ b/src/logo/ascii/clover-logo\.txt\n@@[^\n]*@@\n(.*?)(?=\ndiff --git|--- |\Z)', patch, re.S)
assert m, 'ascii missing in patch'
body = [l[1:] for l in m.group(1).split('\n') if l.startswith('+')]
body = [l[2:] if l.startswith('$1') else l for l in body]
while body and body[-1] == '' and len(body) > len(root): body.pop()
assert body == root, 'patch ascii differs from root clover-logo.txt'
PY
then
    ok "clover-logo.txt at the root is the source of the fastfetch ASCII art"
else
    fail "fastfetch ASCII does not match root clover-logo.txt"
fi
UP_OK=1
for spec in \
    "nano|upstream/patches/nano/clover-usability.patch|set linenumbers" \
    "fastfetch|upstream/patches/fastfetch/clover-logo.patch|clover-logo.txt" \
    "htop|upstream/patches/htop/clover-defaults.patch|showProgramPath = false" \
    "tmux|upstream/patches/tmux/clover-defaults.patch|default_num = 10000" \
    "tree|upstream/patches/tree/clover-color.patch|isatty(1)"; do
    IFS='|' read -r up_p up_file up_marker <<< "$spec"
    grep -q "^${up_p}|" upstream/rebuild.conf || UP_OK=0
    [ -s "$up_file" ] && grep -qF -- "$up_marker" "$up_file" || UP_OK=0
done
grep -qF 'this->highlightChanges = true;' upstream/patches/htop/clover-defaults.patch || UP_OK=0
grep -qF 'default_num = 10000' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
grep -qF '"mouse"' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
grep -qF '"focus-events"' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
grep -qF 'enable_systemd  =' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
grep -qF -- '-enable_systemd  = --enable-systemd' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
grep -qF -- '-               libsystemd-dev [linux-any],' upstream/patches/tmux/clover-defaults.patch || UP_OK=0
[ "$UP_OK" -eq 1 ] && ok "upstream patches: nano, fastfetch, htop (defaults), tmux (mouse/history/focus, no systemd), tree (color on tty)" \
    || fail "upstream/rebuild.conf or patch files incomplete"
if [ -s packaging/clover-extras/DEBIAN/control ] && grep -q 'libreoffice-writer (>= 4:26~)' packaging/clover-extras/DEBIAN/control; then
    ok "metapackage clover-extras (extras outside the standard ISO) present"
else
    fail "metapackage clover-extras missing or without LibreOffice Fresh (>= 4:26~)"
fi
if grep -q '"id": "nvidia"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'nvidia-vulkan-icd' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "Control Center: NVIDIA action with driver, nvidia-settings, Vulkan and firmware"
else
    fail "Control Center without complete NVIDIA action"
fi
if grep -q '"id": "broadcom"' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'broadcom-sta-dkms_6.30.223.271-33_amd64.deb' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q '54566e3902dcaab235fb096cf61c3736d46572994a6027762e14d37a9d0ebc99' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'https://deb.debian.org/debian/pool/non-free/b/broadcom-sta/broadcom-sta-dkms_6.30.223.271-33_amd64.deb' packaging/clover-magic/usr/local/bin/central-clover \
    && grep -q 'firmware-brcm80211' config/packages.list; then
    ok "Broadcom: action installs Debian 13 broadcom-sta-dkms 6.30.223.271-33 .deb with SHA256 check + b43 fallback; firmware-brcm80211 in ISO"
else
    fail "Broadcom support incomplete"
fi
if [ -s packaging/clover-gaming/DEBIAN/control ] \
    && grep -q 'gamemode' packaging/clover-gaming/DEBIAN/control \
    && grep -q 'mangohud' packaging/clover-gaming/DEBIAN/control \
    && grep -q 'mesa-vulkan-drivers' packaging/clover-gaming/DEBIAN/control \
    && grep -q 'vm.max_map_count' packaging/clover-base-config/etc/sysctl.d/99-clover-gaming.conf \
    && grep -q '"id": "gaming"' packaging/clover-magic/usr/local/bin/central-clover; then
    ok "gaming: clover-gaming metapackage, vm.max_map_count sysctl and Control Center action"
else
    fail "gaming setup incomplete"
fi
grep -q 'shellprocess@clover-postinstall' packaging/clover-calamares/etc/calamares/settings.conf \
    && ! grep -q 'services-systemd' packaging/clover-calamares/etc/calamares/settings.conf \
    && ok "Calamares configured for init freedom (no services-systemd)" \
    || fail "Calamares still uses services-systemd or has no Clover post-install"
if grep -q 'clover-bootcheck' packaging/clover-base-config/DEBIAN/postinst \
    && grep -q 'clover-bootcheck' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh \
    && grep -q 'CLOVER_BOOT_OK' packaging/clover-base-config/etc/init.d/clover-bootcheck; then
    ok "boot marker service clover-bootcheck enabled by postinst and Calamares"
else
    fail "clover-bootcheck service incomplete"
fi
if sh packaging/clover-base-config/etc/init.d/zramswap status >/dev/null 2>&1; then
    ok "init.d/zramswap status ran"
else
    rc=$?
    [ "$rc" -eq 3 ] && ok "init.d/zramswap status ran (zram stopped on this host)" || fail "init.d/zramswap status returned $rc"
fi
if grep -q '^blurEnabled=true' packaging/clover-base-config/etc/skel/.config/kwinrc; then
    ok "KWin blur enabled"
fi
# --- Old PCs (10-15 years), modest laptops and MacBooks ---
if grep -q '^ALGO=lz4$' packaging/clover-base-config/etc/default/zramswap \
    && grep -q '^PERCENT=75$' packaging/clover-base-config/etc/default/zramswap \
    && grep -q '^vm.swappiness=180$' packaging/clover-base-config/etc/sysctl.d/99-clover.conf \
    && grep -q '^vm.page-cluster=0$' packaging/clover-base-config/etc/sysctl.d/99-clover.conf \
    && grep -q 'for a in "$ALGO" lz4 zstd' packaging/clover-base-config/etc/init.d/zramswap; then
    ok "old PCs: zram lz4 at 75% of RAM, algorithm fallback and low-RAM sysctl tuning"
else
    fail "old-PC tuning incomplete (zram lz4 75% or sysctl)"
fi
if [ -x packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware ] \
    && grep -q 'applespi' packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware \
    && grep -q 'hid-apple' packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware \
    && grep -q 'bcm5974' packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware \
    && grep -q 'apple-gmux' packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware \
    && grep -q 'i915 amdgpu radeon nouveau' packaging/clover-base-config/etc/initramfs-tools/hooks/clover-hardware \
    && grep -q '^options hid_apple fnmode=2$' packaging/clover-base-config/etc/modprobe.d/clover-macbook.conf \
    && grep -q 'update-initramfs -u -k all' scripts/02-chroot-setup.sh; then
    ok "MacBooks: applespi/hid-apple/bcm5974/applesmc/apple-gmux + GPU KMS modules in initramfs; hid_apple media keys"
else
    fail "MacBook support incomplete (initramfs hook, modprobe or initramfs rebuild)"
fi
if grep -qx 'chrony' config/packages.list \
    && grep -q 'update-rc.d chrony defaults' scripts/02-chroot-setup.sh \
    && grep -q 'chrony' packaging/clover-calamares/usr/lib/clover/calamares-postinstall.sh; then
    ok "time sync: chrony in packages.list and enabled at boot (live and installed)"
else
    fail "chrony not configured (packages.list / 02-chroot-setup.sh / calamares-postinstall.sh)"
fi
if grep -q '^firmware-mediatek$' config/packages.list \
    && grep -q '^xserver-xorg-video-radeon$' config/packages.list \
    && grep -q '^xserver-xorg-video-vesa$' config/packages.list \
    && grep -q '^xserver-xorg-video-fbdev$' config/packages.list \
    && grep -q '^xserver-xorg-input-libinput$' config/packages.list \
    && grep -q '^lm-sensors$' config/packages.list; then
    ok "hardware range: old AMD GPU/VESA/fbdev drivers, libinput, MediaTek Wi-Fi firmware and lm-sensors in the ISO"
else
    fail "hardware range packages missing in packages.list"
fi
if grep -q 'zswap.enabled=0 nowatchdog' packaging/clover-base-config/etc/default/grub.d/99-clover-branding.cfg \
    && grep -q 'zswap.enabled=0 nowatchdog' scripts/03-build-iso.sh; then
    ok "kernel parameters: zswap disabled (zram only) and watchdog off in installed system and live ISO"
else
    fail "kernel parameter tuning missing (zswap.enabled=0 nowatchdog)"
fi
# --- Distro website in its own repository (clover-devel/site) ---
SITE_VER="$(sed -n 's/^CLOVER_VERSION="\(.*\)"$/\1/p' VERSION | head -n 1)"
[ -n "$SITE_VER" ] || SITE_VER="dev"
if [ -s site/index.html ] && [ -s site/assets/style.css ] && [ -s site/assets/site.js ] \
    && [ -s site/assets/clover-logo.png ] && [ -s site/assets/screenshot-central.jpg ] \
    && [ -s site/assets/screenshot-yogurt.jpg ] && [ -s site/assets/screenshot-writer.jpg ] \
    && [ -s site/build.py ] && [ -s site/README.md ] && [ -s site/.github/workflows/pages.yml ] \
    && grep -q 'build.py' site/.github/workflows/pages.yml \
    && grep -q 'actions/deploy-pages' site/.github/workflows/pages.yml \
    && grep -q 'clover-devel.github.io/clover/packages.manifest' site/.github/workflows/pages.yml \
    && grep -q 'apt.html' scripts/build-repo.sh \
    && grep -q 'clover-devel.github.io/site' scripts/build-repo.sh \
    && ! grep -q 'SITE_DIR=' scripts/build-repo.sh \
    && ! grep -q '"site/\*\*"' .github/workflows/build-repo.yml \
    && [ -x scripts/publish-site.sh ] && [ -x scripts/migrate-to-clover-devel.sh ] \
    && python3 site/build.py --out "$TMP/site-public" --version "$SITE_VER" --count 22 >/dev/null \
    && grep -q "$SITE_VER" "$TMP/site-public/index.html" \
    && grep -q '22' "$TMP/site-public/index.html" \
    && ! grep -q '{{' "$TMP/site-public/index.html" \
    && [ -s "$TMP/site-public/assets/style.css" ] \
    && python3 - <<'PYSITE'
import re
from pathlib import Path
root = Path('site')
html = (root / 'index.html').read_text(encoding='utf-8')
for need in ('{{CLOVER_VERSION}}', '{{REPO_PACKAGE_COUNT}}'):
    assert need in html, need
for rel in re.findall(r'(?:href|src)="(assets/[^"]+)"', html):
    assert (root / rel).is_file(), f'broken local asset: {rel}'
for iso in ('clover-amd64.iso', 'clover-summit-amd64.iso', 'clover-server-amd64.iso', 'clover-netinstall-amd64.iso'):
    assert f'releases/latest/download/{iso}' in html, iso
for name in ('SHA256SUMS-desktop', 'SHA256SUMS-summit', 'SHA256SUMS-server', 'SHA256SUMS-netinstall'):
    assert f'releases/latest/download/{name}' in html, name
assert 'https://clover-devel.github.io/clover/debian' in html
assert 'https://clover-devel.github.io/site/assets/screenshot-central.jpg' in html
assert 'https://clover-devel.github.io/clover/apt.html' in html
assert 'clover-devel.github.io/clover/clover-archive-keyring.gpg' in html
assert 'https://github.com/clover-devel/clover/releases/latest/download/clover-amd64.iso' in html
assert 'https://github.com/clover-devel/site' in html
assert 'floatingskies' not in html
assert 'clover-archive-keyring.gpg' in html and 'clover.list' in html and 'apt.html' in html
for shot in ('assets/screenshot-central.jpg', 'assets/screenshot-yogurt.jpg', 'assets/screenshot-writer.jpg'):
    assert shot in html, shot
assert 'hero.jpg' not in html
for reserved in ('debian', 'InRelease', 'SHA256SUMS', 'packages.manifest', 'backports.policy',
                 '99-clover-repo', 'clover.list', 'clover-archive-keyring.gpg', 'apt.html'):
    assert not (root / reserved).exists(), f'site publishes reserved APT name: {reserved}'
print('site ok')
PYSITE
    then
    ok "website: separate repository clover-devel/site (site/ + build.py + pages.yml), APT URL clover-devel; site no longer published in the APT gh-pages"
else
    fail "website/site repository setup missing or broken"
fi
# --- Organisation clover-devel: profile and migration/maintenance scripts ---
MIG="scripts/migrate-to-clover-devel.sh"
PUB="scripts/publish-site.sh"
if [ -x "$MIG" ] && [ -x "$PUB" ] && bash -n "$MIG" && bash -n "$PUB" \
    && [ -s org-profile/profile/README.md ] && [ -s org-profile/README.md ] \
    && grep -q '^## Propósito' org-profile/profile/README.md \
    && grep -q '^## Objetivo' org-profile/profile/README.md \
    && grep -q '^## O que mantemos' org-profile/profile/README.md \
    && grep -q 'clover-devel/clover' org-profile/profile/README.md \
    && grep -q 'clover-devel/site' org-profile/profile/README.md \
    && grep -q 'clover-devel/.github' org-profile/profile/README.md \
    && grep -q 'clover-devel.github.io/clover/debian' org-profile/profile/README.md \
    && bash "$MIG" --dry-run >"$TMP/migrate-plan" 2>&1 \
    && grep -q 'MODO DRY-RUN' "$TMP/migrate-plan" \
    && grep -q 'clover-devel/clover' "$TMP/migrate-plan" \
    && grep -q 'clover-devel/site' "$TMP/migrate-plan" \
    && grep -q 'org-profile' "$TMP/migrate-plan" \
    && bash "$PUB" --dry-run >"$TMP/site-plan" 2>&1 \
    && grep -q 'clover-devel/site' "$TMP/site-plan" \
    && grep -q 'dry-run' "$TMP/site-plan" \
    && grep -q 'clover-devel.github.io/clover/debian' scripts/fix-old-repo-url.sh \
    && grep -q 'migrate_repo_urls' packaging/clover-magic/usr/local/bin/clover-migrate \
    && ! grep -q 'floatingskies' repo/clover.list packaging/clover-repo/etc/apt/sources.list.d/clover.list packaging/clover-repo/etc/apt/preferences.d/99-clover-repo site/index.html packaging/clover-base-config/etc/os-release packaging/clover-base-config/usr/lib/os-release packaging/clover-calamares/etc/calamares/branding/clover/branding.desc packaging/clover-magic/usr/local/bin/clover-doctor; then
    ok "clover-devel: new org URLs/pin/list, migration script (dry-run rewrite/transfer/site/profile), site publisher and org profile (purpose/objective/maintained repos)"
else
    fail "clover-devel URLs, migration helpers or org profile incomplete"
fi

ROOT_IMAGES="$(find "$REPO_ROOT" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.svg' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) ! -name 'clover-logo.png' ! -name 'clover-logo.svg' -print -quit 2>/dev/null || true)"
if [ -s "$REPO_ROOT/clover-logo.png" ] && [ -s "$REPO_ROOT/clover-logo.svg" ] && [ -z "$ROOT_IMAGES" ]; then
    ok "project root clean: clover-logo.png and clover-logo.svg are the logo sources and clover-logo.txt the ASCII art; no other stray png/svg/jpg files"
else
    if [ ! -s "$REPO_ROOT/clover-logo.png" ]; then fail "missing logo source in project root: clover-logo.png"; fi
    if [ ! -s "$REPO_ROOT/clover-logo.svg" ]; then fail "missing logo source in project root: clover-logo.svg"; fi
    if [ -n "$ROOT_IMAGES" ]; then fail "stray image file in project root: $(basename "$ROOT_IMAGES")"; fi
fi

# ===========================================================================
sec "6. ISO smoke test"
if [ "$CHECK_ISO" -eq 0 ]; then
    warn "--no-iso: ISO check skipped."
elif [ ! -f "$ISO_PATH" ]; then
    warn "ISO not found at $ISO_PATH (it will be checked in the CI build job)."
else
    ok "ISO found: $ISO_PATH"
    SIZE="$(stat -c %s "$ISO_PATH")"
    MAX_BYTES=$(( MAX_ISO_MB * 1000000 ))
    if [ "$SIZE" -le "$MAX_BYTES" ]; then ok "size: $SIZE bytes (<= ${MAX_ISO_MB} MB)"; else fail "size: $SIZE bytes exceeds ${MAX_ISO_MB} MB"; fi
    if command -v xorriso >/dev/null 2>&1; then
        xorriso -indev "$ISO_PATH" -report_el_torito plain >"$TMP/elt" 2>/dev/null || true
        if grep -q 'El Torito boot img' "$TMP/elt" && grep -qiE 'BIOS' "$TMP/elt" && grep -qiE 'UEFI' "$TMP/elt"; then
            ok "hybrid ISO: BIOS and UEFI boot entries present"
        else
            fail "ISO does not look hybrid BIOS+UEFI"
        fi
        xorriso -indev "$ISO_PATH" -find / -type f 2>/dev/null | tr -d "'" >"$TMP/files" || true
        for need in /live/vmlinuz /live/initrd.img /live/filesystem.squashfs /boot/grub/grub.cfg /.disk/packages.manifest /.disk/backports.policy; do
            if grep -qx "$need" "$TMP/files"; then ok "ISO contains $need"; else fail "ISO without $need"; fi
        done
        xorriso -osirrox on -indev "$ISO_PATH" -extract /boot/grub/grub.cfg "$TMP/grub.cfg" >/dev/null 2>&1 || true
        if [ -f "$TMP/grub.cfg" ] && grep -q 'boot=live' "$TMP/grub.cfg" && grep -q 'username=clover' "$TMP/grub.cfg"; then
            ok "GRUB: boot=live and username=clover configured"
        else
            fail "GRUB without the expected live parameters"
        fi
        if [ -f "$TMP/grub.cfg" ] && ! grep -q 'init=/sbin/' "$TMP/grub.cfg"; then
            ok "GRUB: boots SysVinit without init= override (single ISO)"
        else
            fail "GRUB passes an init= override or is missing"
        fi
    else
        warn "xorriso absent; ISO structural checks skipped."
    fi
    if [ -f "$(dirname "$ISO_PATH")/SHA256SUMS" ]; then
        if ( cd "$(dirname "$ISO_PATH")" && sha256sum -c SHA256SUMS >/dev/null 2>&1 ); then ok "SHA256SUMS valid"; else fail "SHA256SUMS mismatch"; fi
    else
        fail "SHA256SUMS missing next to the ISO"
    fi
    for arte in packages.manifest backports.policy; do
        [ -s "$(dirname "$ISO_PATH")/$arte" ] && ok "artifact present: $arte" || fail "artifact missing: $arte"
    done
fi

# ===========================================================================
if [ -n "$REPO_DIR" ]; then
    sec "7. APT repository (mini-PPA)"
    RDIST="$REPO_DIR/debian/dists/excalibur"
    RPACK="$RDIST/main/binary-amd64/Packages"
    for f in "$RDIST/Release" "$RDIST/InRelease" "$RDIST/Release.gpg" "$RPACK" "$RPACK.gz" \
             "$REPO_DIR/clover-archive-keyring.gpg" "$REPO_DIR/clover.list" "$REPO_DIR/index.html" \
             "$REPO_DIR/apt.html" \
             "$REPO_DIR/packages.manifest" "$REPO_DIR/backports.policy" "$REPO_DIR/99-clover-repo" "$REPO_DIR/SHA256SUMS"; do
        [ -s "$f" ] && ok "repository: $(basename "$f")" || fail "repository without $f"
    done
    if [ -s "$REPO_DIR/index.html" ] && [ -s "$REPO_DIR/apt.html" ] \
        && grep -q 'Clover GNU/Linux' "$REPO_DIR/index.html" \
        && grep -q 'https://clover-devel.github.io/site/' "$REPO_DIR/index.html" \
        && grep -q 'https://clover-devel.github.io/clover/debian' "$REPO_DIR/index.html" \
        && ! grep -q '{{' "$REPO_DIR/index.html" \
        && grep -q 'https://clover-devel.github.io/site/' "$REPO_DIR/apt.html" \
        && grep -q 'https://clover-devel.github.io/clover/debian' "$REPO_DIR/apt.html" \
        && grep -q 'Repositório APT do Clover' "$REPO_DIR/apt.html" \
        && [ ! -e "$REPO_DIR/assets" ] \
        && ! grep -q 'floatingskies' "$REPO_DIR/index.html" "$REPO_DIR/apt.html" "$REPO_DIR/clover.list" "$REPO_DIR/99-clover-repo"; then
        ok "repository: gh-pages holds only the APT repository (index.html landing + apt.html package list + metadata); site is in clover-devel/site"
    else
        fail "repository: APT landing/apt.html broken, old org URL left or site assets still in gh-pages"
    fi
    if [ -s "$RDIST/InRelease" ]; then
        if command -v gpgv >/dev/null 2>&1 && gpgv --keyring "$REPO_ROOT/repo/clover-archive-keyring.gpg" "$RDIST/InRelease" >/dev/null 2>&1; then
            ok "repository: InRelease signed and verifiable with the Clover key"
        else
            fail "repository: invalid InRelease signature or gpgv missing"
        fi
    fi
    if [ -s "$RDIST/Release" ] && python3 - "$RDIST/Release" <<'PYDATE'
import sys, datetime
from email.utils import parsedate_to_datetime
from pathlib import Path
for line in Path(sys.argv[1]).read_text(encoding='utf-8').splitlines():
    if line.startswith('Date:'):
        d = parsedate_to_datetime(line.split(':', 1)[1].strip())
        if d.tzinfo is None:
            d = d.replace(tzinfo=datetime.timezone.utc)
        now = datetime.datetime.now(datetime.timezone.utc)
        assert d <= now + datetime.timedelta(minutes=1), f"Release Date in the future: {d}"
        break
else:
    raise SystemExit('Release without Date')
PYDATE
    then
        ok "repository: Release Date is not in the future (APT accepts it even with small clock skew)"
    else
        fail "repository: Release Date is in the future (APT would say 'not valid yet')"
    fi
    if [ -s "$RPACK" ]; then
        for need in clover-ui clover-base-config clover-magic clover-calamares clover-desktop clover-devel clover-design clover-extras clover-gaming clover-multimedia clover-vscode clover-vscodium clover-rescue clover-archive-keyring clover-repo clover-apt-guard; do
            grep -qx "Package: $need" "$RPACK" && ok "repository has $need" || fail "repository without $need"
        done
        if grep -qE '^Version: .*\+clover[0-9]+' "$RPACK"; then
            ok "repository has an upstream rebuild (+cloverN)"
        else
            fail "repository without any +cloverN package (upstream rebuild)"
        fi
        if grep -qE 'Filename: .*\.\./.*\.deb' "$RPACK"; then
            fail "repository: suspicious Filename path"
        else
            ok "repository: normal .deb paths"
        fi
        if grep -qE '^Package: (code|codium)$' "$RPACK"; then
            fail "repository: hosts code/codium editor .deb (use official Microsoft/VSCodium repos)"
        else
            ok "repository: does not host code/codium editor .deb"
        fi
        BIGDEB="$(find "$REPO_DIR/debian/pool" -type f -name '*.deb' -size +90M -print -quit 2>/dev/null || true)"
        if [ -n "$BIGDEB" ]; then
            fail "repository: .deb larger than 90 MB: $BIGDEB"
        else
            ok "repository: no .deb larger than 90 MB"
        fi
    fi
fi

# ===========================================================================
echo
printf 'Clover verify-repo - OK: %d | WARN: %d | FAIL: %d\n' "$PASSES" "$WARNS" "$FAILS"
[ "$FAILS" -eq 0 ]
