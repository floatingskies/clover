#!/usr/bin/env bash
# Clover - fix-old-repo-url.sh
# Corrects APT sources that still use an old Clover repository address
# (.../kurani-next/debian or .../clover-*/debian) to the official address
# https://floatingskies.github.io/clover/debian, migrates the suite
# excalibur -> freia (Devuan Testing, semi-rolling) and updates package indexes.
#
# Usage:
#   sudo bash fix-old-repo-url.sh [--dry-run] [--no-update]
#   CLOVER_REPO_LIST=/path/list bash fix-old-repo-url.sh --no-update
# ---------------------------------------------------------------------------
set -uo pipefail

DRY=0
UPDATE=1
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run)   DRY=1; shift ;;
        --no-update) UPDATE=0; shift ;;
        -h|--help)   sed -n '2,12p' "$0"; exit 0 ;;
        *) echo "ERROR: unknown option: $1" >&2; exit 2 ;;
    esac
done

if [ "$DRY" -eq 0 ] && [ "$(id -u)" -ne 0 ] && [ -z "${CLOVER_REPO_LIST:-}" ]; then
    echo "ERROR: run as root (sudo bash $0)." >&2
    exit 1
fi

if [ -n "${CLOVER_REPO_LIST:-}" ]; then
    FILES=("$CLOVER_REPO_LIST")
else
    FILES=(/etc/apt/sources.list.d/clover.list /etc/apt/sources.list.d/kurani.list)
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
        [ -f "$f" ] || continue
        case " ${FILES[*]} " in *" $f "*) continue ;; esac
        FILES+=("$f")
    done
fi

PAT='floatingskies\.github\.io/(kurani-[^/[:space:]]+|clover-[^/[:space:]]+)/debian'
REPL='floatingskies.github.io/clover/debian'
changed=0

for f in "${FILES[@]}"; do
    [ -f "$f" ] || continue
    if grep -Eq "$PAT" "$f" 2>/dev/null; then
        if [ "$DRY" -eq 1 ]; then
            echo "would fix: $f"
        else
            sed -i -E "s#$PAT#$REPL#g; s/(^|[[:space:]])excalibur(-updates|-security)?([[:space:]]|$)/\1freia\3/g" "$f"
            echo "fixed: $f"
        fi
        changed=1
    fi
done

if [ "$DRY" -eq 1 ]; then
    [ "$changed" -eq 0 ] && echo "No old URL found."
    exit 0
fi
if [ "$changed" -eq 0 ]; then
    echo "No old URL found."
fi
if [ "$UPDATE" -eq 1 ]; then
    exec apt-get update
fi
exit 0
