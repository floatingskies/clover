# Clover (clover) - Makefile
# Atalhos para validar, construir, testar, limpar e verificar as ISOs.
#
# Edições (build-iso separados, todos baseados no Devuan estável):
#   make build         Clover GNU/Linux (Desktop)   -> clover-amd64.iso
#   make build-summit  Clover Summit (LTS)          -> clover-summit-amd64.iso
#   make build-server  Clover Server (Server)       -> clover-server-amd64.iso
#   make build-all     constrói as três ISOs em sequência

SHELL       := /bin/bash
WORK_DIR    ?= /tmp/clover-build
DIST_DIR    ?= dist
MAX_ISO_MB  ?= 2050
ISO_NAME    ?= clover-amd64.iso
ISO_FILE    := $(DIST_DIR)/$(ISO_NAME)

.PHONY: all build build-summit build-server build-netinstall build-all _build-edition \
        clean check-size verify shellcheck smoke-iso repo upstream-rebuild help

all: build

## build: valida o repositório, constrói a ISO Desktop (root) e confere o tamanho
build: verify
	@$(MAKE) --no-print-directory _build-edition CLOVER_EDITION=desktop \
		ISO_NAME=clover-amd64.iso MAX_ISO_MB=2050

## build-summit: valida o repositório, constrói a ISO Clover Summit (LTS) e confere o tamanho
build-summit: verify
	@$(MAKE) --no-print-directory _build-edition CLOVER_EDITION=summit \
		ISO_NAME=clover-summit-amd64.iso MAX_ISO_MB=2050

## build-server: valida o repositório, constrói a ISO Clover Server (Server) e confere o tamanho
build-server: verify
	@$(MAKE) --no-print-directory _build-edition CLOVER_EDITION=server \
		ISO_NAME=clover-server-amd64.iso MAX_ISO_MB=1200

## build-netinstall: valida o repositório, constrói a ISO Clover Netinstall e confere o tamanho
build-netinstall: verify
	@$(MAKE) --no-print-directory _build-edition CLOVER_EDITION=netinstall \
		ISO_NAME=clover-netinstall-amd64.iso MAX_ISO_MB=1200

## build-all: constrói as três ISOs (Desktop, Summit LTS e Server)
build-all: build-summit build-server build-netinstall build
	@echo "[clover] Todas as ISOs foram construídas em $(DIST_DIR)."

_build-edition:
	sudo env CLOVER_EDITION=$(CLOVER_EDITION) CLOVER_ISO_NAME=$(ISO_NAME) \
		CLOVER_WORK=$(WORK_DIR) CLOVER_DIST=$(abspath $(DIST_DIR)) \
		CLOVER_MAX_ISO_MB=$(MAX_ISO_MB) bash scripts/build.sh
	@$(MAKE) --no-print-directory check-size ISO_NAME=$(ISO_NAME) MAX_ISO_MB=$(MAX_ISO_MB)

## verify: roda lint, checagem de pacotes .deb, políticas e smoke da ISO (se existir)
verify:
	bash scripts/verify-repo.sh

## shellcheck: alias de verify (lint estático)
shellcheck: verify

## check-size: verifica limite de $(MAX_ISO_MB) MB e o SHA256SUMS
check-size:
	@if [ ! -f "$(ISO_FILE)" ]; then \
		echo "[clover] Nenhuma ISO encontrada em $(ISO_FILE)"; exit 1; \
	fi; \
	SIZE=$$(stat -c %s "$(ISO_FILE)"); \
	MAXBYTES=$$(( $(MAX_ISO_MB) * 1000000 )); \
	GB=$$(awk "BEGIN{printf \"%.2f\", $$SIZE/1000000000}"); \
	printf "[clover] ISO: %s\n[clover] Tamanho: %s bytes (%s GB)\n" "$(ISO_FILE)" "$$SIZE" "$$GB"; \
	if [ "$$SIZE" -gt "$$MAXBYTES" ]; then \
		echo "[clover] FALHA: a ISO passou do limite de $(MAX_ISO_MB) MB!"; exit 1; \
	fi; \
	echo "[clover] OK: dentro do limite de $(MAX_ISO_MB) MB."; \
	if [ -f "$(DIST_DIR)/SHA256SUMS" ]; then \
		( cd "$(DIST_DIR)" && sha256sum -c SHA256SUMS ); \
	else \
		echo "[clover] AVISO: $(DIST_DIR)/SHA256SUMS não encontrado."; \
	fi

## smoke-iso: boota a ISO em QEMU e espera o marcador de boot (CLOVER_BOOT_OK)
smoke-iso:
	bash scripts/smoke-iso.sh "$(ISO_FILE)"

## repo: gera o repositório APT (mini-PPA) local em repo-out/ (opcional: GPG_KEY=...)
repo: verify
	bash scripts/build-repo.sh --out repo-out $(if $(GPG_KEY),--gpg-key $(GPG_KEY),)

## upstream-rebuild: recompila um pacote upstream com patches (ex.: make upstream-rebuild PKG=nano)
upstream-rebuild:
	@if [ -z "$(PKG)" ]; then echo "uso: make upstream-rebuild PKG=<pacote>"; exit 1; fi
	sudo bash scripts/rebuild-upstream.sh "$(PKG)" "$(CURDIR)/upstream-pool"

## clean: desmonta o chroot e remove temporários, ISO e artefatos
clean:
	@if [ "$$(id -u)" -eq 0 ]; then \
		for w in /tmp/clover-build /tmp/clover-build-summit /tmp/clover-build-server; do \
			for d in $$w/chroot/dev/pts $$w/chroot/dev $$w/chroot/proc $$w/chroot/sys $$w/chroot/run; do \
				mountpoint -q "$$d" && umount "$$d" || true; \
			done; \
			rm -rf $$w; \
		done; \
	else \
		sudo bash -c 'for w in /tmp/clover-build /tmp/clover-build-summit /tmp/clover-build-server; do for d in $$w/chroot/dev/pts $$w/chroot/dev $$w/chroot/proc $$w/chroot/sys $$w/chroot/run; do mountpoint -q "$$d" && umount "$$d" || true; done; rm -rf $$w; done'; \
	fi
	rm -rf $(DIST_DIR)/*.iso $(DIST_DIR)/SHA256SUMS $(DIST_DIR)/*.manifest $(DIST_DIR)/*.policy
	rm -rf repo-out public upstream-pool
	@echo "[clover] Limpeza concluída."

## help: mostra os alvos disponíveis
help:
	@echo "Clover (clover) - alvos disponíveis:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  make /'
