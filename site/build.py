#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Clover GNU/Linux - website builder (separate site repository).

Renders site/index.html placeholders into an output directory and copies the
static assets. Used by .github/workflows/pages.yml (clover-devel/site) and for
local previews.

Usage:
  python3 build.py --out public --version 26.12.16 --count 22
"""
import argparse
import shutil
import sys
from pathlib import Path

PLACEHOLDERS = ("{{CLOVER_VERSION}}", "{{REPO_PACKAGE_COUNT}}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Render the Clover website")
    ap.add_argument("--out", required=True, help="output directory (published as-is)")
    ap.add_argument("--version", required=True, help="Clover version, e.g. 26.12.16")
    ap.add_argument("--count", required=True, help="number of packages in the APT repository")
    args = ap.parse_args()

    here = Path(__file__).resolve().parent
    out = Path(args.out)
    template = here / "index.html"
    assets = here / "assets"
    if not template.is_file():
        print("ERRO: site/index.html ausente", file=sys.stderr)
        return 1
    if not assets.is_dir():
        print("ERRO: site/assets ausente", file=sys.stderr)
        return 1

    html = template.read_text(encoding="utf-8")
    missing = [token for token in PLACEHOLDERS if token not in html]
    if missing:
        print("ERRO: index.html sem placeholder: " + ", ".join(missing), file=sys.stderr)
        return 1
    count = str(args.count).strip()
    if not count.isdigit():
        print("ERRO: --count precisa ser um numero", file=sys.stderr)
        return 1
    version = args.version.strip()
    if not version or any(ch in version for ch in "<>\"'&"):
        print("ERRO: --version invalido", file=sys.stderr)
        return 1
    html = html.replace("{{CLOVER_VERSION}}", version)
    html = html.replace("{{REPO_PACKAGE_COUNT}}", count)
    if "{{" in html:
        print("ERRO: index.html ficou com placeholder nao substituido", file=sys.stderr)
        return 1

    out.mkdir(parents=True, exist_ok=True)
    (out / "index.html").write_text(html, encoding="utf-8")
    target_assets = out / "assets"
    if target_assets.exists():
        shutil.rmtree(target_assets)
    shutil.copytree(assets, target_assets)
    print(f"Site gerado em {out} (versao {version}, {count} pacotes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
