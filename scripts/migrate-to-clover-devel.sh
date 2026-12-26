#!/usr/bin/env bash
# Clover - migrate-to-clover-devel.sh
# ---------------------------------------------------------------------------
# Script de manutencao para migrar o Clover de floatingskies/clover para a
# organizacao clover-devel:
#   - reescreve referencias antigas (https://github.com/floatingskies/clover e
#     https://floatingskies.github.io/clover) nos arquivos rastreados;
#   - transfere o repositorio principal para clover-devel/clover (gh api), ou
#     apenas atualiza o remote origin se o repo novo ja existir;
#   - envia main + tags para o repo novo;
#   - publica o site no repositorio separado clover-devel/site (site/ +
#     workflow do GitHub Pages) e configura o Pages;
#   - publica o perfil da organizacao em clover-devel/.github (org-profile/);
#   - opcionalmente migra o repositorio APT de uma instalacao existente
#     (--apt chama scripts/fix-old-repo-url.sh).
#
# Por seguranca, sem --apply o script so mostra o plano (dry-run).
#
# Uso:
#   bash scripts/migrate-to-clover-devel.sh [--apply] [--org clover-devel]
#       [--old-org floatingskies] [--repo clover] [--site-repo owner/name]
#       [--skip-transfer] [--skip-push] [--skip-site] [--skip-profile]
#       [--apt] [--no-rewrite]
# ---------------------------------------------------------------------------
set -euo pipefail

APPLY=0
OLD_ORG="floatingskies"
ORG="clover-devel"
REPO="clover"
SITE_REPO=""
SKIP_TRANSFER=0
SKIP_PUSH=0
SKIP_SITE=0
SKIP_PROFILE=0
MIGRATE_APT=0
REWRITE=1

die() { echo "ERRO: $*" >&2; exit 1; }
say() { printf '==> %s\n' "$*"; }
usage() { sed -n '2,27p' "$0"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --apply) APPLY=1; shift ;;
        --dry-run) APPLY=0; shift ;;
        --old-org) [ $# -ge 2 ] || die "--old-org precisa de valor"; OLD_ORG="$2"; shift 2 ;;
        --org) [ $# -ge 2 ] || die "--org precisa de valor"; ORG="$2"; shift 2 ;;
        --repo) [ $# -ge 2 ] || die "--repo precisa de valor"; REPO="$2"; shift 2 ;;
        --site-repo) [ $# -ge 2 ] || die "--site-repo precisa de owner/name"; SITE_REPO="$2"; shift 2 ;;
        --skip-transfer) SKIP_TRANSFER=1; shift ;;
        --skip-push) SKIP_PUSH=1; shift ;;
        --skip-site) SKIP_SITE=1; shift ;;
        --skip-profile) SKIP_PROFILE=1; shift ;;
        --no-rewrite) REWRITE=0; shift ;;
        --apt) MIGRATE_APT=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "opcao desconhecida: $1 (use --help)" ;;
    esac
done

OLD="$OLD_ORG/$REPO"
NEW="$ORG/$REPO"
[ -n "$SITE_REPO" ] || SITE_REPO="$ORG/site"
OLD_HOST="${OLD_ORG}.github.io"
NEW_HOST="${ORG}.github.io"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "execute dentro do repositorio git do Clover"
command -v python3 >/dev/null 2>&1 || die "python3 nao encontrado"
command -v git >/dev/null 2>&1 || die "git nao encontrado"

say "Migracao do repositorio: $OLD -> $NEW (site separado: $SITE_REPO)"
if [ "$APPLY" -eq 1 ]; then
    if [ -n "$(git status --porcelain --untracked-files=no 2>/dev/null || true)" ]; then
        die "ha alteracoes nao commitadas; faca commit ou stash antes de usar --apply"
    fi
else
    echo "MODO DRY-RUN: nenhuma alteracao sera feita. Use --apply para executar."
fi

# --- 1. Reescrever referencias antigas -------------------------------------
rewrite_refs() {
    local mode="$1"
    python3 - "$OLD_ORG" "$ORG" "$REPO" "$mode" <<'PYEOF'
import os, subprocess, sys
from pathlib import Path
old_org, org, repo, mode = sys.argv[1:5]
skip = {'scripts/migrate-to-clover-devel.sh', 'scripts/fix-old-repo-url.sh',
        'packaging/clover-magic/usr/local/bin/clover-migrate', 'scripts/verify-repo.sh',
        'docs/ci-cd.md', 'docs/repositorio-apt.md', 'docs/versoes.md'}
repls = [
    (f'https://github.com/{old_org}/{repo}', f'https://github.com/{org}/{repo}'),
    (f'https://raw.githubusercontent.com/{old_org}/{repo}',
     f'https://raw.githubusercontent.com/{org}/{repo}'),
    (f'https://{old_org}.github.io/{repo}', f'https://{org}.github.io/{repo}'),
    (f'{old_org}.github.io', f'{org}.github.io'),
    (f'github.com/{old_org}/{repo}', f'github.com/{org}/{repo}'),
]
out = subprocess.run(['git', 'grep', '-Il', old_org], capture_output=True, text=True)
for line in out.stdout.splitlines():
    f = line.strip()
    if not f or f in skip:
        continue
    p = Path(f)
    try:
        t = p.read_text(encoding='utf-8')
    except (UnicodeDecodeError, OSError):
        continue
    n = t
    for a, b in repls:
        n = n.replace(a, b)
    if n == t:
        continue
    if mode == 'apply':
        p.write_text(n, encoding='utf-8')
    print(f)
PYEOF
}
if [ "$REWRITE" -eq 1 ]; then
    say "Verificando referencias antigas a $OLD_ORG"
    if [ "$APPLY" -eq 1 ]; then
        CHANGED_LIST="$(rewrite_refs apply)"
        if [ -n "$CHANGED_LIST" ]; then
            while IFS= read -r f; do [ -n "$f" ] && git add -- "$f"; done <<< "$CHANGED_LIST"
            git -c user.name="Clover GNU/Linux" -c user.email="clover@localhost" \
                commit -q -m "maintenance: migra referencias de $OLD_ORG para $ORG"
            say "Referencias atualizadas e commitadas."
        else
            say "Nenhuma referencia antiga restante."
        fi
    else
        PLAN_LIST="$(rewrite_refs dry)"
        if [ -n "$PLAN_LIST" ]; then
            while IFS= read -r f; do [ -n "$f" ] && echo "  reescrever: $f"; done <<< "$PLAN_LIST"
        else
            echo "  nenhuma referencia antiga nos arquivos rastreados"
        fi
    fi
fi

# --- 2. Transferir o repositorio no GitHub (gh) -----------------------------
if [ "$SKIP_TRANSFER" -eq 0 ]; then
    if command -v gh >/dev/null 2>&1; then
        if [ "$APPLY" -eq 1 ]; then
            if gh api "repos/$NEW" >/dev/null 2>&1; then
                say "Repositorio $NEW ja existe; transferencia ignorada."
            elif gh api "repos/$OLD" >/dev/null 2>&1; then
                say "Transferindo $OLD para $ORG..."
                gh api -X POST "repos/$OLD/transfer" -f "new_owner=$ORG" >/dev/null \
                    || die "falha ao transferir $OLD (verifique se voce e admin dos dois lados)"
                say "Transferencia solicitada; aguardando o GitHub concluir..."
                _tries="${CLOVER_TRANSFER_WAIT:-36}"
                _i=0
                while [ "$_i" -lt "$_tries" ]; do
                    if gh api "repos/$NEW" >/dev/null 2>&1; then
                        say "Repositorio $NEW disponivel."
                        break
                    fi
                    sleep 5
                    _i=$((_i + 1))
                done
                if ! gh api "repos/$NEW" >/dev/null 2>&1; then
                    die "transferencia ainda nao visivel em https://github.com/$NEW; aguarde/aceite no GitHub e rode de novo: bash scripts/migrate-to-clover-devel.sh --apply --skip-transfer"
                fi
            else
                say "AVISO: $OLD nao encontrado; confirme se $NEW ja existe."
            fi
        else
            echo "  [dry-run] gh api -X POST repos/$OLD/transfer -f new_owner=$ORG (se necessario)"
        fi
    else
        say "AVISO: gh nao instalado; transfira $OLD para $ORG no GitHub (Settings > Transfer) ou crie $NEW vazio."
    fi
fi

# --- 3. Remote origin -------------------------------------------------------
say "Atualizando remote origin para https://github.com/$NEW.git"
if [ "$APPLY" -eq 1 ]; then
    git remote set-url origin "https://github.com/$NEW.git"
else
    echo "  [dry-run] git remote set-url origin https://github.com/$NEW.git"
fi

# --- 4. Push de main e tags -------------------------------------------------
if [ "$SKIP_PUSH" -eq 0 ]; then
    say "Enviando main e tags para $NEW"
    if [ "$APPLY" -eq 1 ]; then
        git push -u origin main
        git push origin --tags
    else
        echo "  [dry-run] git push -u origin main && git push origin --tags"
    fi
else
    say "Push ignorado (--skip-push)."
fi

# --- 5. Site em repositorio separado ----------------------------------------
if [ "$SKIP_SITE" -eq 0 ]; then
    say "Publicando site em $SITE_REPO (https://$NEW_HOST/site/)"
    if [ ! -f scripts/publish-site.sh ]; then
        say "AVISO: scripts/publish-site.sh ausente; site nao publicado."
    elif [ "$APPLY" -eq 1 ]; then
        if command -v gh >/dev/null 2>&1; then
            ghost=""
            gh repo view "$SITE_REPO" >/dev/null 2>&1 || \
                gh repo create "$SITE_REPO" --public --description "Site oficial do Clover GNU/Linux" >/dev/null
            gh api -X POST "repos/$SITE_REPO/pages" -f build_type=workflow >/dev/null 2>&1 || true
        fi
        bash scripts/publish-site.sh --repo "$SITE_REPO"
        say "Site publicado; configure Pages do repo $SITE_REPO como GitHub Actions (pages.yml)."
    else
        echo "  [dry-run] gh repo view/create $SITE_REPO + scripts/publish-site.sh --repo $SITE_REPO"
    fi
else
    say "Site ignorado (--skip-site)."
fi

# --- 6. Perfil da organizacao (repo .github) --------------------------------
PROFILE_REPO="$ORG/.github"
if [ "$SKIP_PROFILE" -eq 0 ]; then
    if [ -s org-profile/profile/README.md ]; then
        say "Publicando perfil em $PROFILE_REPO (org-profile/ -> profile/)"
        if [ "$APPLY" -eq 1 ]; then
            if command -v gh >/dev/null 2>&1; then
                gh repo view "$PROFILE_REPO" >/dev/null 2>&1 || \
                    gh repo create "$PROFILE_REPO" --public \
                        --description "Perfil da organizacao Clover GNU/Linux" >/dev/null
            fi
            TMP_PROFILE="$(mktemp -d /tmp/clover-profile-publish-XXXXXX)"
            while IFS= read -r -d '' f; do
                rel="${f#org-profile/}"
                mkdir -p "$TMP_PROFILE/$(dirname "$rel")"
                cp -p "$f" "$TMP_PROFILE/$rel"
            done < <(git ls-files -z -- org-profile)
            git -C "$TMP_PROFILE" init -q -b main
            git -C "$TMP_PROFILE" add -A
            git -C "$TMP_PROFILE" -c user.name="Clover GNU/Linux" -c user.email="clover@localhost" \
                commit -q -m "Perfil da organizacao Clover GNU/Linux"
            git -C "$TMP_PROFILE" push --force "https://github.com/$PROFILE_REPO.git" main
            rm -rf "$TMP_PROFILE"
        else
            echo "  [dry-run] gh repo create $PROFILE_REPO (se faltar) + push org-profile/ para main"
        fi
    else
        say "AVISO: org-profile/profile/README.md ausente; perfil nao publicado."
    fi
else
    say "Perfil ignorado (--skip-profile)."
fi

# --- 7. Instalacoes existentes (APT) ----------------------------------------
if [ "$MIGRATE_APT" -eq 1 ]; then
    say "Migrando fontes APT desta maquina ($OLD_HOST -> $NEW_HOST)"
    if [ "$APPLY" -eq 1 ]; then
        bash scripts/fix-old-repo-url.sh
    else
        echo "  [dry-run] bash scripts/fix-old-repo-url.sh"
    fi
else
    echo "Para instalacoes existentes, migre o APT com: sudo bash scripts/fix-old-repo-url.sh"
fi

echo
say "Resumo:"
echo "  Repositorio principal: https://github.com/$NEW"
echo "  Repositorio APT:       https://$NEW_HOST/$REPO/debian"
echo "  Site (repo separado):  https://github.com/$SITE_REPO -> https://$NEW_HOST/site/"
echo "  Perfil da org:         https://github.com/$PROFILE_REPO"
echo "  Segredos: confirme CLOVER_GPG_PRIVATE_KEY no repo $NEW (Actions > Secrets)."
if [ "$APPLY" -eq 0 ]; then
    echo
    echo "Dry-run concluido. Rode de novo com --apply para migrar."
fi
