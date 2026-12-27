# syntax=docker/dockerfile:1

# Stage 1: Build pure, stateless offline assets (no chezmoi apply, no SSH keys, no /home/user snapshot)
FROM ubuntu:24.04 AS builder

ARG GIT_SHA=dev
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    wget \
    git \
    unzip \
    ca-certificates \
    build-essential \
    nodejs \
    npm \
    python3 \
    tar \
    gzip \
    && rm -rf /var/lib/apt/lists/*

# Copy metadata first to keep download & warm-up layer caches stable across unrelated repo edits
COPY .chezmoidata.yaml /src/meta/.chezmoidata.yaml

# Bootstrap chezmoi binary using version declared in .chezmoidata.yaml
RUN set -eu; \
    CHEZMOI_VERSION="$(awk '/^offline:/{f=1;next} /^[^[:space:]]/{f=0} f && /chezmoi_version:/{gsub(/"/, "", $2); print $2}' /src/meta/.chezmoidata.yaml)"; \
    test -n "$CHEZMOI_VERSION"; \
    mkdir -p /bundle/bin /bundle/packages /bundle/assets; \
    curl -fsSL "https://github.com/twpayne/chezmoi/releases/download/v${CHEZMOI_VERSION}/chezmoi_${CHEZMOI_VERSION}_linux_amd64.tar.gz" -o /tmp/chezmoi.tar.gz; \
    tar -xzf /tmp/chezmoi.tar.gz -C /bundle/bin chezmoi; \
    chmod 0755 /bundle/bin/chezmoi; \
    rm -f /tmp/chezmoi.tar.gz

# Read versions and APT package list from .chezmoidata.yaml and fetch GitHub Release assets
RUN set -eu; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/meta --override-data-file /src/meta/.chezmoidata.yaml "$1"; }; \
    NVIM_VERSION="$(tmpl '{{ .packages.neovim_version }}')"; \
    FZF_VERSION="$(tmpl '{{ .packages.fzf_version }}')"; \
    GH_VERSION="$(tmpl '{{ .offline.gh_version }}')"; \
    DELTA_VERSION="$(tmpl '{{ .packages.delta_version }}')"; \
    GITLEAKS_VERSION="$(tmpl '{{ .packages.gitleaks_version }}')"; \
    tmpl '{{ range .offline.apt_packages }}{{ . }}{{ "\n" }}{{ end }}' | sed '/^$/d' > /bundle/apt-packages.txt; \
    curl -fsSL "https://github.com/neovim/neovim/releases/download/v${NVIM_VERSION}/nvim-linux-x86_64.tar.gz" -o /bundle/bin/nvim-linux-x86_64.tar.gz; \
    tar --no-same-owner -C /usr/local -xzf /bundle/bin/nvim-linux-x86_64.tar.gz --strip-components=1; \
    curl -fsSL "https://github.com/junegunn/fzf/releases/download/v${FZF_VERSION}/fzf-${FZF_VERSION}-linux_amd64.tar.gz" -o /tmp/fzf.tar.gz; \
    tar --no-same-owner -C /bundle/bin -xzf /tmp/fzf.tar.gz fzf; \
    chmod 0755 /bundle/bin/fzf; \
    rm -f /tmp/fzf.tar.gz; \
    curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" -o /tmp/gitleaks.tar.gz; \
    tar --no-same-owner -C /bundle/bin -xzf /tmp/gitleaks.tar.gz gitleaks; \
    chmod 0755 /bundle/bin/gitleaks; \
    rm -f /tmp/gitleaks.tar.gz; \
    curl -fsSL "https://github.com/dandavison/delta/releases/download/${DELTA_VERSION}/git-delta_${DELTA_VERSION}_amd64.deb" -o "/bundle/packages/git-delta_${DELTA_VERSION}_amd64.deb"; \
    curl -fsSL "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_amd64.deb" -o "/bundle/packages/gh_${GH_VERSION}_linux_amd64.deb"

# Fetch Prezto (no symlinks; target host creates symlinks via chezmoi apply)
RUN set -eu; \
    mkdir -p /tmp/stage-prezto; \
    git clone --recursive --depth=1 https://github.com/sorin-ionescu/prezto.git /tmp/stage-prezto/.zprezto; \
    tar -czf /bundle/assets/zprezto.tar.gz -C /tmp/stage-prezto .zprezto; \
    rm -rf /tmp/stage-prezto

# Fetch Spaceship Prompt v4 (pinned in .chezmoidata.yaml)
RUN set -eu; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    SPACESHIP_VERSION="$("$CHEZMOI" execute-template --init --source /src/meta --override-data-file /src/meta/.chezmoidata.yaml '{{ .spaceship.version }}')"; \
    mkdir -p /tmp/stage-spaceship/.local/share; \
    git clone --depth=1 --branch "${SPACESHIP_VERSION}" https://github.com/spaceship-prompt/spaceship-prompt.git /tmp/stage-spaceship/.local/share/spaceship-prompt; \
    tar -czf /bundle/assets/spaceship.tar.gz -C /tmp/stage-spaceship .local/share/spaceship-prompt; \
    rm -rf /tmp/stage-spaceship

# Fetch Oh My Tmux + TPM + all @plugin entries declared in dot_tmux.conf.local.tmpl
COPY dot_tmux.conf.local.tmpl /src/meta/dot_tmux.conf.local.tmpl
RUN set -eu; \
    mkdir -p /tmp/stage-tmux; \
    git clone --depth=1 https://github.com/gpakosz/.tmux.git /tmp/stage-tmux/.tmux; \
    mkdir -p /tmp/stage-tmux/.tmux/plugins; \
    git clone --depth=1 https://github.com/tmux-plugins/tpm.git /tmp/stage-tmux/.tmux/plugins/tpm; \
    sed -n "s/^set -g @plugin '\([^']*\)'.*/\1/p" /src/meta/dot_tmux.conf.local.tmpl | while read -r plugin; do \
      [ -n "$plugin" ] || continue; \
      name="$(basename "$plugin")"; \
      echo ">>> Cloning tmux plugin: $plugin -> .tmux/plugins/$name"; \
      git clone --depth=1 "https://github.com/${plugin}.git" "/tmp/stage-tmux/.tmux/plugins/${name}"; \
    done; \
    tar -czf /bundle/assets/tmux.tar.gz -C /tmp/stage-tmux .tmux; \
    rm -rf /tmp/stage-tmux

# Fetch and warm up Neovim (NvChad + Lazy + Treesitter + Mason LSPs) in isolated HOME
COPY dot_config/nvim/lua /src/meta/nvim-lua
RUN <<'EOF'
set -eu
export HOME=/tmp/nvim-home
mkdir -p "$HOME/.config" "$HOME/.local/share"

CHEZMOI="/bundle/bin/chezmoi"
TS_CLI_VERSION="$("$CHEZMOI" execute-template --init --source /src/meta --override-data-file /src/meta/.chezmoidata.yaml '{{ .offline.treesitter_cli_version }}')"

if ! command -v tree-sitter >/dev/null 2>&1; then
  echo ">>> Installing build-time tree-sitter CLI (v${TS_CLI_VERSION})..."
  curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/v${TS_CLI_VERSION}/tree-sitter-linux-x64.gz" | gunzip > /usr/local/bin/tree-sitter
  chmod 0755 /usr/local/bin/tree-sitter
fi

git clone --depth=1 https://github.com/NvChad/starter.git "$HOME/.config/nvim"
cp -a /src/meta/nvim-lua/. "$HOME/.config/nvim/lua/"

echo ">>> Syncing Lazy plugins..."
nvim --headless "+Lazy! sync" +qa

cat > /tmp/install_mason.lua <<'LUA'
local wanted = { "lua-language-server", "stylua", "html-lsp", "css-lsp", "prettier" }
local ok, registry = pcall(require, "mason-registry")
if not ok then
  io.stderr:write("mason-registry failed to load\n")
  vim.cmd("cquit 1")
end
local refresh_done = false
registry.refresh(function(success)
  if not success then
    io.stderr:write("mason registry refresh failed\n")
    vim.cmd("cquit 1")
  end
  refresh_done = true
end)
if not vim.wait(120000, function() return refresh_done end, 100) then
  io.stderr:write("timed out waiting for mason registry refresh\n")
  vim.cmd("cquit 1")
end
local failed = {}
local pending = 0
for _, name in ipairs(wanted) do
  local pkg = registry.get_package(name)
  if not pkg:is_installed() then
    pending = pending + 1
    local handle = pkg:install()
    handle:once("closed", function()
      if not pkg:is_installed() then
        table.insert(failed, name)
      end
      pending = pending - 1
    end)
  end
end
local finished = vim.wait(300000, function() return pending == 0 end, 250)
if not finished then
  io.stderr:write("timed out installing mason packages\n")
  vim.cmd("cquit 1")
end
if #failed > 0 then
  io.stderr:write("failed mason packages: " .. table.concat(failed, ", ") .. "\n")
  vim.cmd("cquit 1")
end
for _, name in ipairs(wanted) do
  if not registry.get_package(name):is_installed() then
    io.stderr:write("mason package missing after install: " .. name .. "\n")
    vim.cmd("cquit 1")
  end
end
vim.cmd("qa!")
LUA

echo ">>> Installing Mason packages..."
nvim --headless -u "$HOME/.config/nvim/init.lua" -c "luafile /tmp/install_mason.lua"

cat > /tmp/install_ts.lua <<'LUA'
local parsers = { "vim", "lua", "vimdoc", "html", "css" }
local ok, ts = pcall(require, "nvim-treesitter")
if ok and type(ts.install) == "function" then
  ts.install(parsers):wait(300000)
else
  vim.cmd("TSUpdateSync")
end
vim.cmd("qa!")
LUA

echo ">>> Installing Treesitter parsers..."
nvim --headless -u "$HOME/.config/nvim/init.lua" -c "luafile /tmp/install_ts.lua"
rm -f /tmp/install_mason.lua /tmp/install_ts.lua

for p in vim lua vimdoc html css; do
  if ! find "$HOME/.local/share/nvim" -path "*/parser/${p}.so" | grep -q .; then
    echo "ERROR: Missing compiled Treesitter parser: ${p}.so" >&2
    exit 1
  fi
done

echo ">>> Making Mason lua-language-server wrapper relocatable..."
LLS_WRAPPER="$HOME/.local/share/nvim/mason/packages/lua-language-server/lua-language-server"
if [ -f "$LLS_WRAPPER" ] && grep -q "/tmp/nvim-home" "$LLS_WRAPPER"; then
  cat > "$LLS_WRAPPER" <<'WRAPPER'
#!/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
exec "${SCRIPT_DIR}/libexec/bin/lua-language-server" "$@"
WRAPPER
  chmod 0755 "$LLS_WRAPPER"
fi

echo ">>> Converting any build-time /tmp/nvim-home symlinks (e.g. Treesitter queries) to relative paths..."
python3 - "$HOME" <<'PY'
import os, sys
home = os.path.realpath(sys.argv[1])
prefix = home + "/"
for sub in (".config/nvim", ".local/share/nvim"):
    root_dir = os.path.join(home, sub)
    for dirpath, dirnames, filenames in os.walk(root_dir):
        for name in dirnames + filenames:
            path = os.path.join(dirpath, name)
            if not os.path.islink(path):
                continue
            target = os.readlink(path)
            if target.startswith(prefix):
                rel = os.path.relpath(target, os.path.dirname(path))
                os.unlink(path)
                os.symlink(rel, path)
                print(f"    relinked {path} -> {rel}")
PY

echo ">>> Checking Mason & Neovim relocatability (no hardcoded /tmp/nvim-home)..."
if find "$HOME/.config/nvim" "$HOME/.local/share/nvim" -type l -lname "*/tmp/nvim-home*" | grep -q .; then
  echo "ERROR: Non-relocatable symlink pointing to /tmp/nvim-home found:" >&2
  find "$HOME/.config/nvim" "$HOME/.local/share/nvim" -type l -lname "*/tmp/nvim-home*" >&2
  exit 1
fi
if grep -rIl "/tmp/nvim-home" "$HOME/.config/nvim" "$HOME/.local/share/nvim/mason" 2>/dev/null | grep -q .; then
  echo "ERROR: Hardcoded /tmp/nvim-home found in:" >&2
  grep -rIl "/tmp/nvim-home" "$HOME/.config/nvim" "$HOME/.local/share/nvim/mason" >&2
  exit 1
fi

echo ">>> Archiving Neovim assets..."
tar -czf /bundle/assets/nvim.tar.gz -C "$HOME" .config/nvim .local/share/nvim
rm -rf "$HOME"
EOF

# Download Nerd Fonts declared in .chezmoidata.yaml
RUN set -eu; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/meta --override-data-file /src/meta/.chezmoidata.yaml "$1"; }; \
    FONTS_VERSION="$(tmpl '{{ .fonts.version }}')"; \
    mkdir -p /tmp/stage-fonts/.local/share/fonts; \
    tmpl '{{ range .fonts.selected }}{{ . }}{{ "\n" }}{{ end }}' | sed '/^$/d' | while read -r font; do \
      echo ">>> Downloading font: $font ($FONTS_VERSION)"; \
      curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/download/${FONTS_VERSION}/${font}.zip" -o "/tmp/${font}.zip"; \
      mkdir -p "/tmp/stage-fonts/.local/share/fonts/${font}"; \
      unzip -qo "/tmp/${font}.zip" -d "/tmp/stage-fonts/.local/share/fonts/${font}"; \
      rm -f "/tmp/${font}.zip"; \
    done; \
    find /tmp/stage-fonts/.local/share/fonts -name '*Windows Compatible*' -delete; \
    tar -czf /bundle/assets/fonts.tar.gz -C /tmp/stage-fonts .local/share/fonts; \
    rm -rf /tmp/stage-fonts

# Stage clean dotfiles source (deferred to maximize cache hits for heavy layers above)
COPY . /src/dotfiles
RUN set -eu; \
    mkdir -p /bundle/assets/dotfiles; \
    tar -C /src/dotfiles \
      --exclude='./docker' \
      --exclude='./tests' \
      --exclude='./docs' \
      --exclude='./.git' \
      --exclude='./.github' \
      --exclude='./dist' \
      --exclude='./.codegraph' \
      --exclude='./.archify' \
      --exclude='./offline-packages' \
      -cf - . | tar -C /bundle/assets/dotfiles -xf -

# Copy installer, write manifest, generate null-safe SHA256SUMS
COPY docker/ubuntu/install_offline.sh /bundle/install.sh
RUN set -eu; \
    chmod 0755 /bundle/install.sh; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/meta --override-data-file /src/meta/.chezmoidata.yaml "$1"; }; \
    { \
      echo "GIT_SHA=${GIT_SHA}"; \
      echo "BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)"; \
      echo "UBUNTU_VERSION=$(tmpl '{{ .offline.ubuntu_version }}')"; \
      echo "NEOVIM_VERSION=$(tmpl '{{ .packages.neovim_version }}')"; \
      echo "FZF_VERSION=$(tmpl '{{ .packages.fzf_version }}')"; \
      echo "GH_VERSION=$(tmpl '{{ .offline.gh_version }}')"; \
      echo "DELTA_VERSION=$(tmpl '{{ .packages.delta_version }}')"; \
      echo "GITLEAKS_VERSION=$(tmpl '{{ .packages.gitleaks_version }}')"; \
      echo "CHEZMOI_VERSION=$(tmpl '{{ .offline.chezmoi_version }}')"; \
      echo "TREESITTER_CLI_VERSION=$(tmpl '{{ .offline.treesitter_cli_version }}')"; \
      echo "FONTS_VERSION=$(tmpl '{{ .fonts.version }}')"; \
      echo "SPACESHIP_VERSION=$(tmpl '{{ .spaceship.version }}')"; \
    } > /bundle/manifest.env; \
    (cd /bundle && find . -type f ! -name 'SHA256SUMS' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > /bundle/SHA256SUMS)

# Stage 2: Minimal immutable OCI asset exporter
FROM alpine:3.21

LABEL org.opencontainers.image.source="https://github.com/zx1986/dotfiles"

COPY --from=builder /bundle /bundle
COPY docker/ubuntu/entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
