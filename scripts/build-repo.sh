#!/usr/bin/env bash
# Kurani (kurani-next) - build-repo.sh
# ---------------------------------------------------------------------------
# Constrói o repositório APT do Kurani (mini-PPA) em uma árvore de diretório
# pronta para o GitHub Pages:
#
#   <out>/debian/dists/excalibur/{Release,InRelease,Release.gpg}
#   <out>/debian/dists/excalibur/main/binary-amd64/{Packages,Packages.gz,Packages.bz2}
#   <out>/debian/pool/main/*.deb
#   <out>/kurani-archive-keyring.gpg, <out>/kurani.list, <out>/index.html
#
# Inclui:
#   - todos os pacotes locais de packaging/ (kurani-*)
#   - .deb extras de --pool-extra (rebuilds upstream com +kuraniN)
#
# Assinatura: use --gpg-key <KEYID> (chave secreta já importada no chaveiro)
# ou a variável KURANI_GPG_KEY_ID. Sem chave, gera Release não assinado e
# avisa (não publique sem assinatura em produção).
#
# Uso:
#   scripts/build-repo.sh [--out DIR] [--pool-extra DIR] [--gpg-key KEYID]
# ---------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

OUT_DIR="$REPO_ROOT/repo-out"
EXTRA_POOL=""
GPG_KEY="${KURANI_GPG_KEY_ID:-}"
SUITE="excalibur"
COMP="main"
ARCH="amd64"
BASE_URL="https://floatingskies.github.io/kurani-next"

log()  { printf '\033[1;34m[kurani-repo]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[kurani-repo]\033[0m %s\n' "$*"; }
die()  { echo "ERRO: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --out)        OUT_DIR="${2:?}"; shift 2 ;;
        --pool-extra) EXTRA_POOL="${2:?}"; shift 2 ;;
        --gpg-key)    GPG_KEY="${2:?}"; shift 2 ;;
        -h|--help)    sed -n '2,24p' "$0"; exit 0 ;;
        *) die "argumento desconhecido: $1" ;;
    esac
done

for t in apt-ftparchive dpkg-deb gzip sha256sum; do
    command -v "$t" >/dev/null 2>&1 || die "'$t' não encontrado."
done
command -v bzip2 >/dev/null 2>&1 || warn "bzip2 ausente; Packages.bz2 não será gerado."

OUT_DIR="$(mkdir -p "$OUT_DIR" && cd "$OUT_DIR" && pwd)"
DIST="$OUT_DIR/debian/dists/$SUITE"
POOL="$OUT_DIR/debian/pool/main"
TMP="$(mktemp -d /tmp/kurani-build-repo-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

# Conteúdo gerado é reconstruído do zero (idempotente).
rm -rf "$OUT_DIR/debian"
mkdir -p "$POOL" "$DIST/$COMP/binary-$ARCH"

# --- 1. Pacotes locais (packaging/) ---
log "Construindo pacotes locais do Kurani..."
bash "$SCRIPT_DIR/make-local-pkgs.sh" "$TMP/pkgs"
cp "$TMP"/pkgs/*.deb "$POOL/"

# --- 2. Rebuilds upstream (--pool-extra) ---
if [ -n "$EXTRA_POOL" ]; then
    if [ -d "$EXTRA_POOL" ] && find "$EXTRA_POOL" -maxdepth 2 -name '*.deb' | grep -q .; then
        find "$EXTRA_POOL" -maxdepth 2 -name '*.deb' -exec cp -t "$POOL/" {} +
        log "Rebuilds upstream incluídos: $(find "$EXTRA_POOL" -maxdepth 2 -name '*.deb' | wc -l) .deb"
    else
        warn "--pool-extra sem .deb ($EXTRA_POOL); seguindo só com pacotes locais."
    fi
fi

# --- 3. Índice Packages ---
log "Gerando Packages ($COMP/binary-$ARCH)..."
( cd "$OUT_DIR/debian" && apt-ftparchive packages pool ) > "$DIST/$COMP/binary-$ARCH/Packages"
gzip -9 -nc "$DIST/$COMP/binary-$ARCH/Packages" > "$DIST/$COMP/binary-$ARCH/Packages.gz"
if command -v bzip2 >/dev/null 2>&1; then
    bzip2 -9 -c "$DIST/$COMP/binary-$ARCH/Packages" > "$DIST/$COMP/binary-$ARCH/Packages.bz2"
fi

# --- 4. Release ---
log "Gerando Release..."
apt-ftparchive \
    -o "APT::FTPArchive::Release::Origin=Kurani" \
    -o "APT::FTPArchive::Release::Label=Kurani" \
    -o "APT::FTPArchive::Release::Suite=$SUITE" \
    -o "APT::FTPArchive::Release::Codename=$SUITE" \
    -o "APT::FTPArchive::Release::Architectures=$ARCH" \
    -o "APT::FTPArchive::Release::Components=$COMP" \
    -o "APT::FTPArchive::Release::Description=Repositorio APT oficial do Kurani (Devuan Excalibur + SysVinit)" \
    release "$DIST" > "$DIST/Release"

# --- 5. Assinatura (InRelease + Release.gpg) ---
SIGNED=0
if [ -n "$GPG_KEY" ]; then
    log "Assinando Release com a chave $GPG_KEY..."
    gpg --batch --yes --pinentry-mode loopback --local-user "$GPG_KEY" \
        --digest-algo SHA256 --clearsign -o "$DIST/InRelease" "$DIST/Release"
    gpg --batch --yes --pinentry-mode loopback --local-user "$GPG_KEY" \
        --digest-algo SHA256 -abs -o "$DIST/Release.gpg" "$DIST/Release"
    # Autoverificação com a chave pública versionada no repositório.
    gpgv --keyring "$REPO_ROOT/repo/kurani-archive-keyring.gpg" \
        "$DIST/InRelease" >/dev/null 2>&1 \
        || gpg --no-default-keyring --keyring "$REPO_ROOT/repo/kurani-archive-keyring.gpg" \
               --verify "$DIST/InRelease" >/dev/null 2>&1 \
        || die "A assinatura gerada não confere com repo/kurani-archive-keyring.gpg! Use a chave correta."
    SIGNED=1
else
    warn "Sem --gpg-key: Release NÃO assinado (ok para teste local; não publique assim)."
fi

# --- 6. Arquivos auxiliares para o GitHub Pages ---
cp "$REPO_ROOT/repo/kurani-archive-keyring.gpg" "$OUT_DIR/kurani-archive-keyring.gpg"
cp "$REPO_ROOT/repo/kurani.list" "$OUT_DIR/kurani.list"
if [ "$SIGNED" -eq 1 ]; then
    cp "$DIST/InRelease" "$OUT_DIR/InRelease"
fi

cat > "$OUT_DIR/index.html" <<EOF
<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>Kurani APT Repository</title>
<style>body{font-family:sans-serif;max-width:52rem;margin:2rem auto;padding:0 1rem;line-height:1.5;color:#1b2a38}code,pre{background:#eef3f8;padding:.15rem .35rem;border-radius:4px}pre{padding:.8rem;overflow:auto}a{color:#1f5f8b}</style></head>
<body>
<h1>Repositório APT do Kurani (kurani-next)</h1>
<p>Distribuição brasileira baseada no Devuan Excalibur (Debian 13 Trixie sem systemd, SysVinit).</p>
<p><strong>Assinado:</strong> $([ "$SIGNED" -eq 1 ] && echo "sim (InRelease / Release.gpg)" || echo "não") &middot; <strong>Suíte:</strong> $SUITE &middot; <strong>Componente:</strong> $COMP &middot; <strong>Arquitetura:</strong> $ARCH</p>
<h2>Como usar</h2>
<pre>sudo install -m 0644 kurani-archive-keyring.gpg /usr/share/keyrings/
echo "deb [signed-by=/usr/share/keyrings/kurani-archive-keyring.gpg] $BASE_URL/debian $SUITE $COMP" \\
  | sudo tee /etc/apt/sources.list.d/kurani.list
sudo apt update</pre>
<p>Ou instale os pacotes <code>kurani-archive-keyring</code> e <code>kurani-repo</code>.</p>
<h2>Arquivos</h2>
<ul>
<li><a href="kurani.list">kurani.list</a></li>
<li><a href="kurani-archive-keyring.gpg">kurani-archive-keyring.gpg</a></li>
<li><a href="debian/dists/$SUITE/InRelease">debian/dists/$SUITE/InRelease</a></li>
<li><a href="debian/dists/$SUITE/Release">debian/dists/$SUITE/Release</a></li>
<li><a href="debian/dists/$SUITE/$COMP/binary-$ARCH/Packages">Packages</a></li>
</ul>
</body></html>
EOF

# --- 7. Resumo / checagem mínima ---
COUNT="$(grep -c '^Package: ' "$DIST/$COMP/binary-$ARCH/Packages" || true)"
log "Pacotes no repositório: $COUNT"
grep '^Package: ' "$DIST/$COMP/binary-$ARCH/Packages" | sed 's/^Package: /  - /'
[ "$COUNT" -gt 0 ] || die "nenhum pacote indexado."
for need in kurani-base-config kurani-magic kurani-archive-keyring kurani-repo kurani-apt-guard; do
    grep -qx "Package: $need" "$DIST/$COMP/binary-$ARCH/Packages" \
        || die "pacote obrigatório ausente no repositório: $need"
done
log "Repositório gerado em: $OUT_DIR ($([ "$SIGNED" -eq 1 ] && echo assinado || echo 'NÃO assinado'))"
