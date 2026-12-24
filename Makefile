# Clover (clover) - Makefile
# Atalhos para validar, construir, testar, limpar e verificar a ISO.

SHELL       := /bin/bash
WORK_DIR    ?= /tmp/clover-build
DIST_DIR    ?= dist
MAX_ISO_MB  ?= 2050
CLOVER_INIT ?= sysvinit
ISO_NAME    ?= clover-$(CLOVER_INIT)-amd64.iso
ISO_FILE    := $(DIST_DIR)/$(ISO_NAME)

.PHONY: all build build-sysvinit build-openrc build-all clean check-size verify shellcheck smoke-iso repo upstream-rebuild help

all: build

## build: valida o repositório, constrói a ISO (CLOVER_INIT=sysvinit|openrc) e confere o tamanho
build: verify
	sudo env CLOVER_WORK=$(WORK_DIR) CLOVER_DIST=$(abspath $(DIST_DIR)) \
		CLOVER_MAX_ISO_MB=$(MAX_ISO_MB) CLOVER_INIT=$(CLOVER_INIT) bash scripts/build.sh
	@$(MAKE) check-size CLOVER_INIT=$(CLOVER_INIT)

## build-sysvinit: constrói a ISO SysVinit (dist/clover-sysvinit-amd64.iso)
build-sysvinit:
	@$(MAKE) build CLOVER_INIT=sysvinit

## build-openrc: constrói a ISO OpenRC (dist/clover-openrc-amd64.iso)
build-openrc:
	@$(MAKE) build CLOVER_INIT=openrc

## build-all: constrói as duas ISOs separadas (SysVinit e OpenRC)
build-all:
	@$(MAKE) build CLOVER_INIT=sysvinit
	@$(MAKE) build CLOVER_INIT=openrc
	@$(MAKE) verify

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
		for d in $(WORK_DIR)/chroot/dev/pts $(WORK_DIR)/chroot/dev $(WORK_DIR)/chroot/proc $(WORK_DIR)/chroot/sys $(WORK_DIR)/chroot/run; do \
			mountpoint -q "$$d" && umount "$$d" || true; \
		done; \
		rm -rf $(WORK_DIR); \
	else \
		sudo bash -c 'for d in $(WORK_DIR)/chroot/dev/pts $(WORK_DIR)/chroot/dev $(WORK_DIR)/chroot/proc $(WORK_DIR)/chroot/sys $(WORK_DIR)/chroot/run; do mountpoint -q "$$d" && umount "$$d" || true; done; rm -rf $(WORK_DIR)'; \
	fi
	rm -rf $(DIST_DIR)/*.iso $(DIST_DIR)/SHA256SUMS $(DIST_DIR)/*.manifest $(DIST_DIR)/*.policy
	rm -rf repo-out public upstream-pool
	@echo "[clover] Limpeza concluída."

## help: mostra os alvos disponíveis
help:
	@echo "Clover (clover) - alvos disponíveis:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  make /'
