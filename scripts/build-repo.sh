#!/usr/bin/env bash
# Clover (clover) - build-repo.sh
# ---------------------------------------------------------------------------
# Constrói o repositório APT do Clover (mini-PPA) em uma árvore de diretório
# pronta para o GitHub Pages:
#
#   <out>/debian/dists/excalibur/{Release,InRelease,Release.gpg}
#   <out>/debian/dists/excalibur/main/binary-amd64/{Packages,Packages.gz,Packages.bz2}
#   <out>/debian/pool/main/*.deb
#   <out>/clover-archive-keyring.gpg, <out>/clover.list, <out>/index.html
#
# Inclui:
#   - todos os pacotes locais de packaging/ (clover-* e yogurt)
#   - .deb extras de --pool-extra (rebuilds upstream com +cloverN)
#
# Assinatura: use --gpg-key <KEYID> (chave secreta já importada no chaveiro)
# ou a variável CLOVER_GPG_KEY_ID. Sem chave, gera Release não assinado e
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
GPG_KEY="${CLOVER_GPG_KEY_ID:-}"
# Chaveiro isolado opcional (CI usa um GNUPGHOME temporario e descartavel).
if [ -n "${CLOVER_GNUPGHOME:-}" ]; then
    export GNUPGHOME="$CLOVER_GNUPGHOME"
fi
SUITE="excalibur"
COMP="main"
ARCH="amd64"
BASE_URL="https://clover-devel.github.io/clover"

log()  { printf '\033[1;34m[clover-repo]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[clover-repo]\033[0m %s\n' "$*"; }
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

for t in apt-ftparchive dpkg-deb gzip sha256sum python3; do
    command -v "$t" >/dev/null 2>&1 || die "'$t' não encontrado."
done
command -v bzip2 >/dev/null 2>&1 || warn "bzip2 ausente; Packages.bz2 não será gerado."

OUT_DIR="$(mkdir -p "$OUT_DIR" && cd "$OUT_DIR" && pwd)"
DIST="$OUT_DIR/debian/dists/$SUITE"
POOL="$OUT_DIR/debian/pool/main"
TMP="$(mktemp -d /tmp/clover-build-repo-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

# Conteúdo gerado é reconstruído do zero (idempotente).
rm -rf "$OUT_DIR/debian"
mkdir -p "$POOL" "$DIST/$COMP/binary-$ARCH"

# --- 1. Pacotes locais (packaging/) ---
log "Construindo pacotes locais do Clover..."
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

# --- 2b. Editores (code/codium): somente repositorio oficial da Microsoft/VSCodium ---
# O repositorio do Clover nao hospeda os .deb grandes do VS Code/VSCodium:
# clover-vscode e clover-vscodium so adicionam chave + fonte APT assinada da
# Microsoft/VSCodium, e o APT baixa o editor direto da origem. Assim o gh-pages
# fica abaixo do limite de 100 MB por arquivo do GitHub.
for bad in "$POOL"/code_*.deb "$POOL"/codium_*.deb "$POOL"/code-*.deb "$POOL"/codium-*.deb; do
    [ -e "$bad" ] || continue
    die "editor .deb nao pode entrar no repositorio do Clover: $(basename "$bad"); use clover-vscode/clover-vscodium + repositorio oficial Microsoft/VSCodium"
done
while IFS= read -r big; do
    [ -n "$big" ] || continue
    die "arquivo .deb maior que 90 MB nao pode ir para o gh-pages: $(basename "$big")"
done < <(find "$POOL" -maxdepth 1 -type f -name '*.deb' -size +90M -print)

# --- 3. Índice Packages ---
log "Gerando Packages ($COMP/binary-$ARCH)..."
( cd "$OUT_DIR/debian" && apt-ftparchive packages pool ) > "$DIST/$COMP/binary-$ARCH/Packages"
gzip -9 -nc "$DIST/$COMP/binary-$ARCH/Packages" > "$DIST/$COMP/binary-$ARCH/Packages.gz"
if command -v bzip2 >/dev/null 2>&1; then
    bzip2 -9 -c "$DIST/$COMP/binary-$ARCH/Packages" > "$DIST/$COMP/binary-$ARCH/Packages.bz2"
fi

# --- 3b. by-hash (Acquire-By-Hash): evita download quebrado durante atualizações ---
BYHASH="$DIST/$COMP/binary-$ARCH/by-hash/SHA256"
mkdir -p "$BYHASH"
for f in Packages Packages.gz Packages.bz2; do
    src="$DIST/$COMP/binary-$ARCH/$f"
    [ -s "$src" ] || continue
    h="$(sha256sum "$src" | awk '{print $1}')"
    cp "$src" "$BYHASH/$h"
done

# --- 4. Release ---
log "Gerando Release..."
apt-ftparchive \
    -o "APT::FTPArchive::Release::Origin=Clover" \
    -o "APT::FTPArchive::Release::Label=Clover" \
    -o "APT::FTPArchive::Release::Suite=$SUITE" \
    -o "APT::FTPArchive::Release::Codename=$SUITE" \
    -o "APT::FTPArchive::Release::Architectures=$ARCH" \
    -o "APT::FTPArchive::Release::Components=$COMP" \
    -o "APT::FTPArchive::Release::Description=Repositorio APT oficial do Clover (Devuan Excalibur + SysVinit)" \
    release "$DIST" > "$DIST/Release"
# Recua o Date em 2 horas: se o relógio do cliente estiver alguns minutos
# atrasado, o APT não recusa o repositório com "not valid yet (invalid for
# another N min)". O Release continua assinado e sem Valid-Until.
REPO_DATE="$(date -u -d '2 hours ago' -R)"
sed -i -E "s/^Date: .*/Date: ${REPO_DATE}/" "$DIST/Release"
# Índices imutáveis por hash (o apt busca pelo SHA256, sem race em updates).
sed -i '/^Description:/a Acquire-By-Hash: yes' "$DIST/Release"

# --- 5. Assinatura (InRelease + Release.gpg) ---
SIGNED=0
if [ -n "$GPG_KEY" ]; then
    log "Assinando Release com a chave $GPG_KEY..."
    gpg --batch --yes --pinentry-mode loopback --local-user "$GPG_KEY" \
        --digest-algo SHA256 --clearsign -o "$DIST/InRelease" "$DIST/Release"
    gpg --batch --yes --pinentry-mode loopback --local-user "$GPG_KEY" \
        --digest-algo SHA256 -abs -o "$DIST/Release.gpg" "$DIST/Release"
    # Autoverificação com a chave pública versionada no repositório.
    gpgv --keyring "$REPO_ROOT/repo/clover-archive-keyring.gpg" \
        "$DIST/InRelease" >/dev/null 2>&1 \
        || gpg --no-default-keyring --keyring "$REPO_ROOT/repo/clover-archive-keyring.gpg" \
               --verify "$DIST/InRelease" >/dev/null 2>&1 \
        || die "A assinatura gerada não confere com repo/clover-archive-keyring.gpg! Use a chave correta."
    SIGNED=1
else
    warn "Sem --gpg-key: Release NÃO assinado (ok para teste local; não publique assim)."
fi

# --- 6. Arquivos auxiliares para o GitHub Pages ---
cp "$REPO_ROOT/repo/clover-archive-keyring.gpg" "$OUT_DIR/clover-archive-keyring.gpg"
cp "$REPO_ROOT/repo/clover.list" "$OUT_DIR/clover.list"
cp "$REPO_ROOT/packaging/clover-repo/etc/apt/preferences.d/99-clover-repo" "$OUT_DIR/99-clover-repo"
if [ "$SIGNED" -eq 1 ]; then
    cp "$DIST/InRelease" "$OUT_DIR/InRelease"
fi

# --- 6a. O site NAO e mais publicado junto com o APT -------------------------
# O site oficial vive no repositorio separado clover-devel/site
# (https://clover-devel.github.io/site/), com workflow proprio em
# site/.github/workflows/pages.yml. Aqui o gh-pages guarda so o repositorio
# APT: debian/, clover.list, chave, InRelease, packages.manifest, apt.html e
# uma pagina index.html curta que aponta para o site e para a lista de pacotes.

# --- 6b. Metadados consistentes do repositorio ---
# packages.manifest: lista estavel (Pacote, Versao, Arquitetura) para auditoria.
log "Gerando packages.manifest, backports.policy e SHA256SUMS..."
awk 'BEGIN { RS=""; FS="\n" }
{
    p = v = a = ""
    for (i = 1; i <= NF; i++) {
        if ($i ~ /^Package: /) { p = $i; sub(/^Package: /, "", p) }
        else if ($i ~ /^Version: /) { v = $i; sub(/^Version: /, "", v) }
        else if ($i ~ /^Architecture: /) { a = $i; sub(/^Architecture: /, "", a) }
    }
    if (p != "" && v != "" && a != "") printf "%s\t%s\t%s\n", p, v, a
}' "$DIST/$COMP/binary-$ARCH/Packages" | LC_ALL=C sort -u > "$OUT_DIR/packages.manifest"
{
    echo "# Clover (clover) - Politica de repositorios, pinning e backports"
    echo "# Gerado em: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "# Suite: $SUITE | Componente: $COMP | Arquitetura: $ARCH"
    echo
    echo "## Repositorio oficial do Clover (prioridade 600)"
    cat "$REPO_ROOT/packaging/clover-repo/etc/apt/preferences.d/99-clover-repo"
    echo
    echo "## Backports do Excalibur (prioridade 100, opt-in)"
    cat "$REPO_ROOT/config/apt-preferences"
    echo
    echo "## Regras"
    echo "- Repositorio Clover sempre assinado (InRelease/Release.gpg) e verificado com signed-by."
    echo "- Backports so por pedido explicito: apt -t excalibur-backports install <pacote>"
    echo "- Proibido: testing/sid, fontes sem verificacao de assinatura e executar scripts baixados direto na shell."
    echo "- Indices imutaveis por hash: Acquire-By-Hash: yes."
} > "$OUT_DIR/backports.policy"
( cd "$OUT_DIR" && find . -type f ! -name SHA256SUMS -print0 \
    | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS )
log "Artefatos: packages.manifest ($(wc -l < "$OUT_DIR/packages.manifest") pacotes), backports.policy, SHA256SUMS"

COUNT="$(grep -c '^Package: ' "$DIST/$COMP/binary-$ARCH/Packages" || true)"
PKG_ROWS="$(awk '/^Package: /{p=$2} /^Version: /{print "<tr><td><code>" p "</code></td><td>" $2 "</td></tr>"}' "$DIST/$COMP/binary-$ARCH/Packages")"
cat > "$OUT_DIR/apt.html" <<EOF
<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Clover APT Repository</title>
<style>body{font-family:sans-serif;max-width:56rem;margin:2rem auto;padding:0 1rem;line-height:1.55;color:#1b2a38}h1,h2{color:#14324a}code,pre{background:#eef3f8;padding:.15rem .35rem;border-radius:4px}pre{padding:.8rem;overflow:auto}a{color:#1f5f8b}table{border-collapse:collapse;width:100%;margin:.5rem 0}td,th{border-bottom:1px solid #d9e2ea;padding:.35rem .5rem;text-align:left}.badge{display:inline-block;background:#1f6f9e;color:#fff;border-radius:4px;padding:.1rem .5rem;font-size:.8rem}</style></head>
<body>
<p><a href="https://clover-devel.github.io/site/">&larr; Site do Clover GNU/Linux</a></p>
<h1>Repositório APT do Clover (clover)</h1>
<p><strong>Clover</strong> — distribuição Linux para uso geral, leve e amigável, baseada no Devuan Excalibur (Debian 13 Trixie sem systemd, SysVinit, KDE Plasma 6), para qualquer país e idioma. Trabalha junto com o upstream: pacotes próprios + rebuilds de pacotes upstream com patches (<code>+cloverN</code>).</p>
<p><span class="badge">$([ "$SIGNED" -eq 1 ] && echo "Assinado (InRelease/Release.gpg)" || echo "NÃO assinado")</span> Suíte <code>$SUITE</code> &middot; Componente <code>$COMP</code> &middot; Arquitetura <code>$ARCH</code> &middot; <code>Acquire-By-Hash: yes</code></p>
<h2>Como usar</h2>
<pre>sudo install -m 0644 clover-archive-keyring.gpg /usr/share/keyrings/
echo "deb [signed-by=/usr/share/keyrings/clover-archive-keyring.gpg] $BASE_URL/debian $SUITE $COMP" \\
  | sudo tee /etc/apt/sources.list.d/clover.list
sudo apt update</pre>
<p>Ou instale <code>clover-archive-keyring</code>, <code>clover-repo</code> e <code>clover-apt-guard</code> (proteção contra systemd/snap e remoção da base; pin de origem 600).</p>
<p><strong>Editores:</strong> o repositório do Clover não hospeda os .deb do VS Code/VSCodium. Instale <code>clover-vscode</code> ou <code>clover-vscodium</code>: eles adicionam a chave e a fonte APT assinada, e o APT baixa <code>code</code>/<code>codium</code> direto do repositório oficial da Microsoft/VSCodium.</p>
<h2>Metapacotes Clover</h2>
<ul>
<li><code>clover-desktop</code> — identidade, Central Clover, Calamares, Yogurt (CLI + GUI), repositório e guarda.</li>
<li><code>yogurt</code> — gerenciador de pacotes APT simples: <code>yogurt</code> (CLI) e <code>yogurt-gui</code> (GTK 3).</li>
<li><code>clover-devel</code> — desenvolvimento: GCC/G++ e Clang/LLD, make, cmake, ninja, gdb, Rust (rustc e cargo), Python 3, Node.js/npm, git, jq, shellcheck.</li>
<li><code>clover-multimedia</code> — multimidia: VLC, MPV, Audacity, FFmpeg, HandBrake, yt-dlp e plugins do GStreamer.</li>
<li><code>clover-vscode</code> — repositorio oficial assinado da Microsoft para instalar o VS Code (<code>code</code>) pelo APT.</li>
<li><code>clover-vscodium</code> — repositorio oficial assinado do VSCodium para instalar o editor livre (<code>codium</code>) pelo APT.</li>
<li><code>clover-design</code> — design e criação: GIMP, Inkscape, Krita, Blender, Kdenlive, OBS Studio.</li>
<li><code>clover-extras</code> — extras sob demanda (fora do ISO padrão): LibreOffice Fresh 26.x, design e desenvolvimento.</li>
<li><code>clover-gaming</code> — otimização para jogos: GameMode, MangoHud, GOverlay, vkBasalt, Vulkan/Mesa, Wine e sysctl de jogos (estilo MX Linux).</li>
<!-- Os 13 wallpapers do Clover vêm no pacote base (clover-base-config). -->
<li><strong>Work and documents</strong> — ação na Central Clover: LibreOffice, fontes compatíveis com Word, HomeBank, KeePassXC, PDF, OCR e scanner, para qualquer país e idioma.</li>
<li><code>clover-rescue</code> — recuperação: GParted, TestDisk, smartmontools, ddrescue, partclone, fsarchiver, memtest86+, Timeshift.</li>
</ul>
<h2>Pacotes neste repositório ($COUNT pacotes)</h2>
<table><thead><tr><th>Pacote</th><th>Versão</th></tr></thead><tbody>
$PKG_ROWS
</tbody></table>
<h2>Arquivos</h2>
<ul>
<li><a href="clover.list">clover.list</a> &middot; <a href="clover-archive-keyring.gpg">clover-archive-keyring.gpg</a> &middot; <a href="99-clover-repo">99-clover-repo</a> (pinning 600)</li>
<li><a href="packages.manifest">packages.manifest</a> &middot; <a href="backports.policy">backports.policy</a> &middot; <a href="SHA256SUMS">SHA256SUMS</a></li>
<li><a href="debian/dists/$SUITE/InRelease">debian/dists/$SUITE/InRelease</a> &middot; <a href="debian/dists/$SUITE/Release">Release</a> &middot; <a href="debian/dists/$SUITE/Release.gpg">Release.gpg</a></li>
<li><a href="debian/dists/$SUITE/$COMP/binary-$ARCH/Packages">Packages</a> &middot; <a href="debian/dists/$SUITE/$COMP/binary-$ARCH/Packages.gz">Packages.gz</a> &middot; <a href="debian/dists/$SUITE/$COMP/binary-$ARCH/Packages.bz2">Packages.bz2</a></li>
</ul>
<p>Repositório: <a href="https://github.com/clover-devel/clover">github.com/clover-devel/clover</a> &middot; Site (repositório separado): <a href="https://clover-devel.github.io/site/">clover-devel.github.io/site</a></p>
</body></html>
EOF

# --- 6c. Pagina inicial curta do repositorio APT (o site fica em clover-devel/site) ---
CLOVER_VERSION="$(sed -n 's/^CLOVER_VERSION="\(.*\)"$/\1/p' "$REPO_ROOT/VERSION" | head -n 1)"
[ -n "$CLOVER_VERSION" ] || die "VERSION sem CLOVER_VERSION"
log "Gerando index.html do repositorio APT (versao $CLOVER_VERSION, $COUNT pacotes)..."
cat > "$OUT_DIR/index.html" <<EOF
<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Clover GNU/Linux - Repositorio APT</title>
<style>body{font-family:sans-serif;max-width:52rem;margin:2rem auto;padding:0 1rem;line-height:1.55;color:#1b2a38}h1,h2{color:#14324a}code,pre{background:#eef3f8;padding:.15rem .35rem;border-radius:4px}a{color:#1f5f8b}</style></head>
<body>
<h1>Clover GNU/Linux</h1>
<p>Reposit&oacute;rio APT oficial do Clover <strong>clover-devel/clover</strong> &mdash; vers&atilde;o atual <code>$CLOVER_VERSION</code>, <strong>$COUNT pacotes</strong>.</p>
<ul>
<li><a href="https://clover-devel.github.io/site/">Site oficial do Clover GNU/Linux</a> (reposit&oacute;rio separado: <code>clover-devel/site</code>)</li>
<li><a href="apt.html">Lista de pacotes e instru&ccedil;&otilde;es do reposit&oacute;rio APT</a></li>
<li><a href="$BASE_URL/debian">Endere&ccedil;o APT: $BASE_URL/debian</a> (su&iacute;te <code>$SUITE</code>, componente <code>$COMP</code>)</li>
<li><a href="https://github.com/clover-devel/clover">C&oacute;digo-fonte e releases</a></li>
</ul>
<p>Arquivos do reposit&oacute;rio: <a href="clover.list">clover.list</a> &middot; <a href="clover-archive-keyring.gpg">clover-archive-keyring.gpg</a> &middot; <a href="packages.manifest">packages.manifest</a> &middot; <a href="SHA256SUMS">SHA256SUMS</a></p>
</body></html>
EOF

# --- 7. Resumo / checagem mínima ---
log "Pacotes no repositório: $COUNT"
grep '^Package: ' "$DIST/$COMP/binary-$ARCH/Packages" | sed 's/^Package: /  - /'
[ "$COUNT" -gt 0 ] || die "nenhum pacote indexado."
for need in clover-ui clover-base-config clover-magic clover-calamares yogurt clover-desktop clover-devel clover-design clover-extras clover-gaming clover-multimedia clover-vscode clover-vscodium clover-rescue clover-archive-keyring clover-repo clover-apt-guard; do
    grep -qx "Package: $need" "$DIST/$COMP/binary-$ARCH/Packages" \
        || die "pacote obrigatório ausente no repositório: $need"
done
for need in packages.manifest backports.policy SHA256SUMS 99-clover-repo; do
    [ -s "$OUT_DIR/$need" ] || die "artefato ausente no repositório: $need"
done
for need in index.html apt.html; do
    [ -s "$OUT_DIR/$need" ] || die "página ausente no repositório publicado: $need"
done
grep -q 'Clover GNU/Linux' "$OUT_DIR/index.html" || die "index.html do repositório não menciona Clover GNU/Linux"
grep -q 'https://clover-devel.github.io/site/' "$OUT_DIR/index.html" || die "index.html sem link para o site (clover-devel/site)"
grep -q 'https://clover-devel.github.io/clover/debian' "$OUT_DIR/apt.html" || die "apt.html sem o endereço APT oficial"
if grep -q '{{' "$OUT_DIR/index.html" "$OUT_DIR/apt.html"; then die "página do repositório ficou com placeholder não substituído"; fi
if [ -e "$OUT_DIR/assets" ]; then die "o site (assets/) não deve mais ser publicado no repositório APT"; fi
( cd "$OUT_DIR" && sha256sum -c SHA256SUMS >/dev/null ) || die "SHA256SUMS do repositório não confere."
grep -q '^Acquire-By-Hash: yes$' "$DIST/Release" || die "Release sem Acquire-By-Hash: yes"
if [ "$SIGNED" -eq 1 ]; then
    [ -s "$DIST/InRelease" ] && [ -s "$DIST/Release.gpg" ] || die "assinatura do Release incompleta."
fi
log "Repositório gerado em: $OUT_DIR ($([ "$SIGNED" -eq 1 ] && echo assinado || echo 'NÃO assinado'))"
