KREW=./krew-"`uname | tr '[:upper:]' '[:lower:]'`_amd64"
BATS := $(shell command -v bats 2> /dev/null)

.PHONY: check-bats
check-bats: ## Check if bats is installed
ifndef BATS
	$(error "bats-core not found. Please install it (e.g., 'sudo apt install bats' or 'npm install -g bats')")
endif

.PHONY: health
health: check-bats ## Run environment health checks
	COLUMNS=80 LINES=24 bats tests/health_check.bats

.PHONY: init
init: install-hooks ## Auto-detect environment and initialize dotfiles via chezmoi
	@echo "Detected OS: $$(uname -s)"
	@if [ "$$(uname -s)" = "Darwin" ]; then \
		echo "Setting up macOS environment..."; \
		if ! command -v brew >/dev/null 2>&1; then \
			echo "Installing Homebrew..."; \
			/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"; \
		fi; \
		echo "Looking for chezmoi..."; \
		if ! command -v chezmoi >/dev/null 2>&1; then \
			echo "Installing chezmoi..."; \
			brew install chezmoi; \
		fi; \
		chezmoi init --apply --source "$(PWD)"; \
	elif [ "$$(uname -s)" = "Linux" ]; then \
		echo "Setting up Linux environment..."; \
		if ! command -v chezmoi >/dev/null 2>&1 && [ ! -x "$(HOME)/bin/chezmoi" ] && [ ! -x "./bin/chezmoi" ]; then \
			echo "Installing chezmoi..."; \
			curl -fsLS https://get.chezmoi.io | sh -s -- -b "$(HOME)/bin"; \
			[ -f "$(HOME)/bin/chezmoi" ] && chmod +x "$(HOME)/bin/chezmoi"; \
		fi; \
		if [ -x "$(HOME)/bin/chezmoi" ]; then \
			"$(HOME)/bin/chezmoi" init --apply --source "$(PWD)"; \
		elif [ -x "./bin/chezmoi" ]; then \
			"./bin/chezmoi" init --apply --source "$(PWD)"; \
		elif command -v chezmoi >/dev/null 2>&1; then \
			chezmoi init --apply --source "$(PWD)"; \
		else \
			echo "Error: chezmoi not found or not executable after install"; exit 1; \
		fi; \
	else \
		echo "Unsupported OS: $$(uname -s)"; exit 1; \
	fi

.PHONY: update
update: install-hooks ## Sync current directory changes to dotfiles via chezmoi
	chezmoi apply --source "$(PWD)"

.PHONY: update-ai
update-ai: ## Update global AI tools (npm globals, npx skills, and Antigravity plugins)
	@set -e; \
	if command -v chezmoi >/dev/null 2>&1; then \
		CHEZMOI_BIN=$$(command -v chezmoi); \
	elif [ -x "$(HOME)/bin/chezmoi" ]; then \
		CHEZMOI_BIN="$(HOME)/bin/chezmoi"; \
	else \
		echo "Error: chezmoi not found (required to read .chezmoidata.yaml)"; exit 1; \
	fi; \
	if command -v npm >/dev/null 2>&1; then \
		NPM_PKGS=$$($$CHEZMOI_BIN execute-template --init --source "$(CURDIR)" --override-data-file "$(CURDIR)/.chezmoidata.yaml" '{{ range .ai_tools.npm_globals }}{{ . }}@latest {{ end }}'); \
		if [ -n "$$NPM_PKGS" ]; then \
			echo ">>> Updating npm global packages: $$NPM_PKGS"; \
			npm install -g $$NPM_PKGS; \
		fi; \
		if command -v codegraph >/dev/null 2>&1; then \
			echo ">>> Refreshing CodeGraph MCP configs..."; \
			codegraph install --refresh || echo "Warning: Failed to refresh CodeGraph MCP"; \
		fi; \
	else \
		echo "Warning: npm not found, skipping npm global packages."; \
	fi; \
	if command -v npx >/dev/null 2>&1; then \
		echo ">>> Updating global npx skills..."; \
		npx -y skills update -g -y; \
	else \
		echo "Warning: npx not found, skipping npx skills."; \
	fi; \
	AGY_BIN=""; \
	if command -v agy >/dev/null 2>&1; then \
		AGY_BIN=$$(command -v agy); \
	elif [ -x "$(HOME)/.local/bin/agy" ]; then \
		AGY_BIN="$(HOME)/.local/bin/agy"; \
	fi; \
	if [ -n "$$AGY_BIN" ]; then \
		echo ">>> Updating Antigravity plugins..."; \
		for url in $$($$CHEZMOI_BIN execute-template --init --source "$(CURDIR)" --override-data-file "$(CURDIR)/.chezmoidata.yaml" '{{ range .antigravity.plugins }}{{ . }} {{ end }}'); do \
			name=$$(basename "$$url" .git); \
			echo "  Updating $$name ($$url)..."; \
			"$$AGY_BIN" plugin install "$$url" || { "$$AGY_BIN" plugin uninstall "$$name" && "$$AGY_BIN" plugin install "$$url"; } || echo "Warning: Failed to update plugin $$url"; \
		done; \
	else \
		echo "Warning: agy not found, skipping Antigravity plugins."; \
	fi; \
	echo ">>> AI tools update completed."

.PHONY: update-nvim
update-nvim: ## Update Neovim plugins (Lazy.nvim) and Mason registries
	@set -e; \
	if ! command -v nvim >/dev/null 2>&1; then \
		echo "Error: nvim not found"; exit 1; \
	fi; \
	if [ ! -f "$(HOME)/.config/nvim/init.lua" ]; then \
		echo "Error: $(HOME)/.config/nvim/init.lua not found. Run 'make init' first."; exit 1; \
	fi; \
	echo ">>> Updating Lazy.nvim plugins..."; \
	nvim --headless "+Lazy! sync" +qa; \
	echo ">>> Updating Mason registries..."; \
	nvim --headless "+MasonUpdate" +qa; \
	echo ">>> Neovim update completed."

.PHONY: clean
clean: ## Remove files managed by chezmoi and clean up third-party directories
	@echo "Looking for chezmoi binary..."
	@if command -v chezmoi >/dev/null 2>&1; then \
		CHEZMOI_BIN=$$(command -v chezmoi); \
	elif [ -f "$(HOME)/bin/chezmoi" ]; then \
		CHEZMOI_BIN="$(HOME)/bin/chezmoi"; \
	else \
		echo "chezmoi not installed, nothing to clean."; exit 0; \
	fi; \
	echo "Removing chezmoi managed files in $(HOME)..."; \
	if $$CHEZMOI_BIN source-path >/dev/null 2>&1; then \
		$$CHEZMOI_BIN managed -i files | while read -r file; do \
			target="$(HOME)/$$file"; \
			if [ -f "$$target" ] || [ -L "$$target" ]; then \
				echo "Removing $$target"; \
				rm -f "$$target"; \
			fi; \
		done; \
		$$CHEZMOI_BIN managed -i scripts | while read -r script; do \
			target="$(HOME)/$$script"; \
			if [ -f "$$target" ] || [ -L "$$target" ]; then \
				echo "Removing $$target"; \
				rm -f "$$target"; \
			fi; \
		done; \
	else \
		echo "Chezmoi state not found or initialized."; \
	fi
	@echo "Cleaning up third-party tool directories..."
	rm -rf "$(HOME)/.zprezto" "$(HOME)/.tmux" "$(HOME)/.local/share/spaceship-prompt"
	@echo "Cleanup completed."

.PHONY: krew
krew: ## 配置 Kubernetes kubectl 外掛管理器
	set -x; cd "$$(mktemp -d)" && \
	curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/krew.{tar.gz,yaml}" && \
	tar zxvf krew.tar.gz && \
	"$$(KREW)" install --manifest=krew.yaml --archive=krew.tar.gz && \
	"$$(KREW)" update
	kubectl krew install access-matrix
	kubectl krew install cssh
	kubectl krew install pod-logs
	kubectl krew install pod-shell
	kubectl krew install rbac-lookup
	kubectl krew install rbac-view
	kubectl krew install trace
	kubectl krew install view-secret
	kubectl krew install view-utilization
	kubectl krew install warp

.PHONY: helm
helm: ## 配置 kubernetes helm
	@if ! command -v helm >/dev/null 2>&1; then \
		if [ "$$(uname -s)" = "Darwin" ]; then \
			brew install helm; \
		else \
			curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash; \
		fi; \
	fi
	helm plugin install https://github.com/technosophos/helm-template
	helm plugin install https://github.com/maorfr/helm-backup
	helm plugin install https://github.com/maorfr/helm-restore
	helm plugin install https://github.com/maorfr/helm-inject
	helm plugin install https://github.com/maorfr/helm-logs
	helm plugin install https://github.com/mstrzele/helm-edit
	helm plugin install https://github.com/adamreese/helm-env
	helm plugin install https://github.com/adamreese/helm-last
	helm plugin install https://github.com/ContainerSolutions/helm-monitor
	helm plugin install https://github.com/databus23/helm-diff
	helm plugin install https://github.com/futuresimple/helm-secrets

.PHONY: iterm
iterm: ## 配置 iTerm
	curl -L https://iterm2.com/shell_integration/zsh -o ~/.iterm2_shell_integration.zsh
	curl -L https://iterm2.com/utilities/imgcat -o /usr/local/bin/imgcat
	curl -L https://iterm2.com/utilities/imgls -o /usr/local/bin/imgls
	chmod a+x /usr/local/bin/*

PINYIN_TRADITIONAL ?= 1

.PHONY: pinyin
pinyin: ## 安裝並設定 Ubuntu IBus 智能拼音輸入法（預設繁體，PINYIN_TRADITIONAL=0 可切換簡體）
	@set -e; \
	if [ "$$(uname -s)" != "Linux" ] || ! command -v apt-get >/dev/null 2>&1; then \
		echo "Error: 'make pinyin' is supported on Ubuntu/Debian Linux only." >&2; \
		exit 1; \
	fi; \
	echo ">>> Installing IBus Intelligent Pinyin packages..."; \
	sudo apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=20 update; \
	sudo apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=20 install -y \
		ibus ibus-libpinyin ibus-gtk ibus-gtk3 ibus-gtk4 im-config; \
	if command -v im-config >/dev/null 2>&1; then \
		echo ">>> Setting input method framework to IBus..."; \
		im-config -n ibus; \
	fi; \
	if [ -z "$$DBUS_SESSION_BUS_ADDRESS" ] && [ -S "/run/user/$$(id -u)/bus" ]; then \
		export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$$(id -u)/bus"; \
	fi; \
	if command -v gsettings >/dev/null 2>&1; then \
		SCHEMAS="$$(gsettings list-schemas 2>/dev/null || true)"; \
		if printf '%s\n' "$$SCHEMAS" | grep -qx 'org.gnome.desktop.input-sources'; then \
			if command -v python3 >/dev/null 2>&1; then \
				CURRENT_SOURCES="$$(gsettings get org.gnome.desktop.input-sources sources 2>/dev/null || echo '@a(ss) []')"; \
				NEW_SOURCES="$$(python3 -c 'import ast, sys; raw = sys.argv[1].strip(); raw = raw[6:].strip() if raw.startswith("@a(ss)") else raw; s = list(ast.literal_eval(raw)) if raw else []; s = s if s else [("xkb", "us")]; s.append(("ibus", "libpinyin")) if ("ibus", "libpinyin") not in s else None; print(repr(s))' "$$CURRENT_SOURCES")"; \
				echo ">>> Registering IBus libpinyin in desktop input sources..."; \
				gsettings set org.gnome.desktop.input-sources sources "$$NEW_SOURCES" || echo "Warning: Failed to update desktop input sources (run inside a desktop session to apply)."; \
			else \
				echo "Warning: python3 not found, skipping automatic desktop input source registration."; \
			fi; \
		else \
			echo "Note: org.gnome.desktop.input-sources schema not found, skipping desktop source registration."; \
		fi; \
		if printf '%s\n' "$$SCHEMAS" | grep -qx 'org.freedesktop.ibus.general'; then \
			if command -v python3 >/dev/null 2>&1; then \
				CURRENT_ENGINES="$$(gsettings get org.freedesktop.ibus.general preload-engines 2>/dev/null || echo '@as []')"; \
				NEW_ENGINES="$$(python3 -c 'import ast, sys; raw = sys.argv[1].strip(); raw = raw[3:].strip() if raw.startswith("@as") else raw; e = list(ast.literal_eval(raw)) if raw else []; e = e if e else ["xkb:us::eng"]; e.append("libpinyin") if "libpinyin" not in e else None; print(repr(e))' "$$CURRENT_ENGINES")"; \
				echo ">>> Registering IBus libpinyin in IBus preload engines..."; \
				gsettings set org.freedesktop.ibus.general preload-engines "$$NEW_ENGINES" || echo "Warning: Failed to update IBus preload engines."; \
			else \
				echo "Warning: python3 not found, skipping automatic IBus preload engine registration."; \
			fi; \
		fi; \
		if printf '%s\n' "$$SCHEMAS" | grep -qx 'com.github.libpinyin.ibus-libpinyin.libpinyin'; then \
			gsettings set com.github.libpinyin.ibus-libpinyin.libpinyin init-chinese true || true; \
			if [ "$(PINYIN_TRADITIONAL)" = "0" ]; then \
				echo ">>> Setting libpinyin default output to Simplified Chinese..."; \
				gsettings set com.github.libpinyin.ibus-libpinyin.libpinyin init-simplified-chinese true || echo "Warning: Failed to set Simplified Chinese default."; \
			else \
				echo ">>> Setting libpinyin default output to Traditional Chinese..."; \
				gsettings set com.github.libpinyin.ibus-libpinyin.libpinyin init-simplified-chinese false || echo "Warning: Failed to set Traditional Chinese default."; \
			fi; \
		fi; \
	fi; \
	if command -v xfconf-query >/dev/null 2>&1 && [ -n "$$DISPLAY" ]; then \
		echo ">>> Configuring XFCE GTK input method module to IBus..."; \
		xfconf-query -c xsettings -p /Gtk/IMModule -n -t string -s ibus || echo "Warning: Failed to set XFCE GTK IM module."; \
	fi; \
	if command -v ibus >/dev/null 2>&1 && { [ -n "$$DISPLAY" ] || [ -n "$$WAYLAND_DISPLAY" ]; }; then \
		echo ">>> Starting/restarting IBus daemon..."; \
		ibus restart 2>/dev/null || { command -v ibus-daemon >/dev/null 2>&1 && ibus-daemon -drx >/dev/null 2>&1; } || true; \
	fi; \
	echo ">>> IBus Intelligent Pinyin setup completed. Press Shift inside Pinyin for Chinese/English and Ctrl+Shift+F for Traditional/Simplified; restart open apps (or log out and back in) if Pinyin does not appear yet."

.PHONY: install-hooks
install-hooks: ## Enable repository git hooks (.githooks/pre-commit)
	@if git rev-parse --git-dir >/dev/null 2>&1; then \
		git config core.hooksPath .githooks; \
		echo "Git hooks enabled (core.hooksPath=.githooks)"; \
	else \
		echo "Not a git repository, skipping git hook setup."; \
	fi

.PHONY: test
test: test-macos test-linux ## Run all simulation tests

.PHONY: test-linux
test-linux: ## Test Linux template rendering
	@bash ./tests/run_test.sh linux

.PHONY: test-macos
test-macos: ## Test macOS template rendering
	@bash ./tests/run_test.sh darwin

# Optional overrides, e.g. DOCKER_BUILD_ARGS=--network=host DOCKER_RUN_NET=host
DOCKER_BUILD_ARGS ?=
DOCKER_RUN_NET ?=

.PHONY: build-offline
build-offline: ## Build Ubuntu 24.04 offline OCI asset image
	docker build $(DOCKER_BUILD_ARGS) --build-arg GIT_SHA="$$(git rev-parse --short HEAD 2>/dev/null || echo dev)" -t dotfiles-offline:ubuntu-24.04 -f docker/ubuntu/Dockerfile .

.PHONY: test-offline-e2e
test-offline-e2e: build-offline ## Build and run two-phase air-gapped E2E test for offline OCI image
	@DOCKER_RUN_NET="$(DOCKER_RUN_NET)" bash ./tests/e2e_offline.sh dotfiles-offline:ubuntu-24.04

# Absolutely awesome: http://marmelab.com/blog/2016/02/29/auto-documented-makefile.html
.PHONY: help
help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

.DEFAULT_GOAL := help
