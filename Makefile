# Kurani (kurani-next) - Makefile
# Atalhos para construir, limpar e verificar a ISO.

SHELL       := /bin/bash
WORK_DIR    ?= /tmp/kurani-build
DIST_DIR    ?= dist
MAX_ISO_BYTES ?= 2000000000
ISO_FILE    := $(firstword $(wildcard $(DIST_DIR)/*.iso))

.PHONY: all build clean check-size shellcheck help

all: build

## build: constrói a ISO completa (precisa de root)
build:
	sudo env KURANI_WORK=$(WORK_DIR) KURANI_DIST=$(abspath $(DIST_DIR)) bash scripts/build.sh
	@$(MAKE) check-size

## clean: desmonta o chroot e remove arquivos temporários
clean:
	@if [ "$$(id -u)" -eq 0 ]; then \
		for d in $(WORK_DIR)/chroot/dev/pts $(WORK_DIR)/chroot/dev $(WORK_DIR)/chroot/proc $(WORK_DIR)/chroot/sys $(WORK_DIR)/chroot/run; do \
			mountpoint -q "$$d" && umount "$$d" || true; \
		done; \
		rm -rf $(WORK_DIR); \
	else \
		sudo bash -c 'for d in $(WORK_DIR)/chroot/dev/pts $(WORK_DIR)/chroot/dev $(WORK_DIR)/chroot/proc $(WORK_DIR)/chroot/sys $(WORK_DIR)/chroot/run; do mountpoint -q "$$d" && umount "$$d" || true; done; rm -rf $(WORK_DIR)'; \
	fi
	rm -rf $(DIST_DIR)/*.iso $(DIST_DIR)/*.sha256
	@echo "[kurani] Limpeza concluída."

## check-size: verifica se a ISO está dentro do limite de 2,0 GB
check-size:
	@if [ -z "$(ISO_FILE)" ]; then \
		echo "[kurani] Nenhuma ISO encontrada em $(DIST_DIR)/"; exit 1; \
	fi; \
	SIZE=$$(stat -c %s "$(ISO_FILE)"); \
	printf "[kurani] ISO: %s\n[kurani] Tamanho: %s bytes (%.2f GB)\n" "$(ISO_FILE)" "$$SIZE" "$$(echo "scale=4; $$SIZE/1000000000" | bc -l 2>/dev/null || awk "BEGIN{printf \"%.2f\", $$SIZE/1000000000}")"; \
	if [ "$$SIZE" -gt "$(MAX_ISO_BYTES)" ]; then \
		echo "[kurani] FALHA: a ISO passou do limite de 2,0 GB!"; exit 1; \
	else \
		echo "[kurani] OK: dentro do limite de 2,0 GB."; \
	fi

## shellcheck: valida a sintaxe dos scripts (bash -n) e roda shellcheck se existir
shellcheck:
	@for f in scripts/*.sh overlay/usr/local/bin/*; do \
		echo "== $$f"; bash -n "$$f" || exit 1; \
		if command -v shellcheck >/dev/null 2>&1; then shellcheck -S warning "$$f" || true; fi; \
	done
	@for f in overlay/etc/init.d/*; do \
		echo "== $$f (sh)"; sh -n "$$f" || exit 1; \
		if command -v shellcheck >/dev/null 2>&1; then shellcheck -s sh -S warning "$$f" || true; fi; \
	done
	@echo "[kurani] Sintaxe OK."

## help: mostra os alvos disponíveis
help:
	@echo "Kurani (kurani-next) - alvos disponíveis:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  make /'
