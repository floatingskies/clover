#!/usr/bin/env bash
# Clover - publish-site.sh
# ---------------------------------------------------------------------------
# Exporta o diretorio site/ do repositorio principal para o repositorio
# separado do site (padrao: clover-devel/site), que publica o site pelo
# workflow .github/workflows/pages.yml em https://clover-devel.github.io/site/.
#
# Uso:
#   bash scripts/publish-site.sh [--apply] [--dry-run] [--repo owner/name] [--remote URL]
#
# Variaveis:
#   CLOVER_SITE_REPO    owner/name do repositorio do site (clover-devel/site)
#   CLOVER_SITE_REMOTE  URL git completa (padrao: https://github.com/<repo>.git)
#
# O site/ precisa estar commitado; arquivos nao rastreados (como capturas
# temporarias) nao sao publicados.
# ---------------------------------------------------------------------------
set -euo pipefail

DRY=0
SITE_REPO="${CLOVER_SITE_REPO:-clover-devel/site}"
SITE_REMOTE="${CLOVER_SITE_REMOTE:-}"

die() { echo "ERRO: $*" >&2; exit 1; }
usage() { sed -n '2,18p' "$0"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=1; shift ;;
        --apply) DRY=0; shift ;;
        --repo) [ $# -ge 2 ] || die "--repo precisa de owner/name"; SITE_REPO="$2"; shift 2 ;;
        --remote) [ $# -ge 2 ] || die "--remote precisa de URL"; SITE_REMOTE="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "opcao desconhecida: $1 (use --dry-run, --repo, --remote ou --help)" ;;
    esac
done

[ -n "$SITE_REMOTE" ] || SITE_REMOTE="https://github.com/$SITE_REPO.git"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

[ -f site/index.html ] || die "site/index.html ausente"
[ -f site/build.py ] || die "site/build.py ausente"
[ -f site/.github/workflows/pages.yml ] || die "site/.github/workflows/pages.yml ausente"
[ -d site/assets ] || die "site/assets ausente"

if [ -n "$(git status --porcelain --untracked-files=no -- site 2>/dev/null || true)" ]; then
    if [ "$DRY" -eq 1 ]; then
        echo "AVISO: site/ tem alteracoes nao commitadas; o envio usa o ultimo commit."
    else
        die "site/ tem alteracoes nao commitadas. Faça commit antes de publicar."
    fi
fi

if [ "$DRY" -eq 1 ]; then
    echo "Plano de publicacao do site (dry-run):"
    echo "  origem:  $ROOT/site (arquivos rastreados no git)"
    echo "  destino: $SITE_REPO ($SITE_REMOTE, branch main)"
    echo "  passos:  copiar site/ para um repo temporario, commit e git push --force"
    echo "  pages:   https://clover-devel.github.io/site/ (workflow site/.github/workflows/pages.yml)"
    exit 0
fi

TMP="$(mktemp -d /tmp/clover-site-publish-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
COUNT=0
while IFS= read -r -d '' f; do
    rel="${f#site/}"
    mkdir -p "$TMP/$(dirname "$rel")"
    cp -p "$f" "$TMP/$rel"
    COUNT=$((COUNT + 1))
done < <(git ls-files -z -- site)
[ "$COUNT" -gt 0 ] || die "nenhum arquivo rastreado em site/"
[ -f "$TMP/index.html" ] || die "site/index.html nao esta rastreado no git"
[ -f "$TMP/.github/workflows/pages.yml" ] || die "site/.github/workflows/pages.yml nao esta rastreado no git"

git -C "$TMP" init -q -b main
git -C "$TMP" add -A
git -C "$TMP" -c user.name="Clover GNU/Linux" -c user.email="clover@localhost" \
    commit -q -m "Site do Clover GNU/Linux ($(date -u +%Y-%m-%d))"
git -C "$TMP" push --force "$SITE_REMOTE" main
echo "Site publicado em $SITE_REPO ($COUNT arquivos)."
if command -v gh >/dev/null 2>&1; then
    if gh workflow run pages.yml -R "$SITE_REPO" >/dev/null 2>&1; then
        echo "Workflow pages.yml disparado em $SITE_REPO."
    else
        echo "AVISO: nao foi possivel disparar pages.yml em $SITE_REPO (rode: gh workflow run pages.yml -R $SITE_REPO)."
    fi
fi
echo "Pages: https://clover-devel.github.io/site/ (workflow pages.yml precisa de Pages com fonte GitHub Actions)"
