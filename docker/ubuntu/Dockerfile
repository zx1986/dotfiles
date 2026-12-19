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

COPY . /src/dotfiles

# Bootstrap chezmoi binary using version declared in .chezmoidata.yaml
RUN set -eu; \
    CHEZMOI_VERSION="$(awk '/^offline:/{f=1;next} /^[^[:space:]]/{f=0} f && /chezmoi_version:/{gsub(/"/, "", $2); print $2}' /src/dotfiles/.chezmoidata.yaml)"; \
    test -n "$CHEZMOI_VERSION"; \
    mkdir -p /bundle/bin /bundle/packages /bundle/assets; \
    curl -fsSL "https://github.com/twpayne/chezmoi/releases/download/v${CHEZMOI_VERSION}/chezmoi_${CHEZMOI_VERSION}_linux_amd64.tar.gz" -o /tmp/chezmoi.tar.gz; \
    tar -xzf /tmp/chezmoi.tar.gz -C /bundle/bin chezmoi; \
    chmod 0755 /bundle/bin/chezmoi; \
    rm -f /tmp/chezmoi.tar.gz

# Read versions and APT package list from .chezmoidata.yaml and fetch GitHub Release assets
RUN set -eu; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/dotfiles --override-data-file /src/dotfiles/.chezmoidata.yaml "$1"; }; \
    NVIM_VERSION="$(tmpl '{{ .offline.neovim_version }}')"; \
    GH_VERSION="$(tmpl '{{ .offline.gh_version }}')"; \
    DELTA_VERSION="$(tmpl '{{ .packages.delta_version }}')"; \
    tmpl '{{ range .offline.apt_packages }}{{ . }}{{ "\n" }}{{ end }}' | sed '/^$/d' > /bundle/apt-packages.txt; \
    curl -fsSL "https://github.com/neovim/neovim/releases/download/v${NVIM_VERSION}/nvim-linux-x86_64.tar.gz" -o /bundle/bin/nvim-linux-x86_64.tar.gz; \
    tar -C /usr/local -xzf /bundle/bin/nvim-linux-x86_64.tar.gz --strip-components=1; \
    curl -fsSL "https://github.com/dandavison/delta/releases/download/${DELTA_VERSION}/git-delta_${DELTA_VERSION}_amd64.deb" -o "/bundle/packages/git-delta_${DELTA_VERSION}_amd64.deb"; \
    curl -fsSL "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_amd64.deb" -o "/bundle/packages/gh_${GH_VERSION}_linux_amd64.deb"

# Stage clean dotfiles source (excluding build/test/docs/local state)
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

# Fetch Prezto + prezto-contrib (no symlinks; target host creates symlinks via chezmoi apply)
RUN set -eu; \
    mkdir -p /tmp/stage-prezto; \
    git clone --recursive --depth=1 https://github.com/sorin-ionescu/prezto.git /tmp/stage-prezto/.zprezto; \
    git clone --recursive --depth=1 https://github.com/belak/prezto-contrib.git /tmp/stage-prezto/.zprezto/contrib; \
    tar -czf /bundle/assets/zprezto.tar.gz -C /tmp/stage-prezto .zprezto; \
    rm -rf /tmp/stage-prezto

# Fetch Oh My Tmux + TPM + all @plugin entries declared in dot_tmux.conf.local.tmpl
RUN set -eu; \
    mkdir -p /tmp/stage-tmux; \
    git clone --depth=1 https://github.com/gpakosz/.tmux.git /tmp/stage-tmux/.tmux; \
    mkdir -p /tmp/stage-tmux/.tmux/plugins; \
    git clone --depth=1 https://github.com/tmux-plugins/tpm.git /tmp/stage-tmux/.tmux/plugins/tpm; \
    sed -n "s/^set -g @plugin '\([^']*\)'.*/\1/p" /src/dotfiles/dot_tmux.conf.local.tmpl | while read -r plugin; do \
      [ -n "$plugin" ] || continue; \
      name="$(basename "$plugin")"; \
      echo ">>> Cloning tmux plugin: $plugin -> .tmux/plugins/$name"; \
      git clone --depth=1 "https://github.com/${plugin}.git" "/tmp/stage-tmux/.tmux/plugins/${name}"; \
    done; \
    tar -czf /bundle/assets/tmux.tar.gz -C /tmp/stage-tmux .tmux; \
    rm -rf /tmp/stage-tmux

# Fetch and warm up Neovim (NvChad + Lazy + Treesitter + Mason LSPs) in isolated HOME
RUN <<'EOF'
set -eu
export HOME=/tmp/nvim-home
mkdir -p "$HOME/.config" "$HOME/.local/share"

if ! command -v tree-sitter >/dev/null 2>&1; then
  echo ">>> Installing build-time tree-sitter CLI..."
  curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/v0.27.3/tree-sitter-linux-x64.gz" | gunzip > /usr/local/bin/tree-sitter
  chmod 0755 /usr/local/bin/tree-sitter
fi

git clone --depth=1 https://github.com/NvChad/starter.git "$HOME/.config/nvim"
cp -a /src/dotfiles/dot_config/nvim/lua/. "$HOME/.config/nvim/lua/"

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

echo ">>> Checking Mason & Neovim relocatability (no hardcoded /tmp/nvim-home)..."
for f in "$HOME/.local/share/nvim/mason/bin/"*; do
  if [ -L "$f" ]; then
    target="$(readlink "$f")"
    case "$target" in
      *"/tmp/nvim-home"*) echo "ERROR: Non-relocatable symlink $f -> $target" >&2; exit 1 ;;
    esac
  fi
done
if grep -rIl "/tmp/nvim-home" "$HOME/.config/nvim" "$HOME/.local/share/nvim/mason" 2>/dev/null | grep -q .; then
  echo "ERROR: Hardcoded /tmp/nvim-home found in:" >&2
  grep -rIl "/tmp/nvim-home" "$HOME/.config/nvim" "$HOME/.local/share/nvim/mason" >&2
  exit 1
fi

echo ">>> Archiving Neovim assets..."
tar -czf /bundle/assets/nvim.tar.gz -C "$HOME" .config/nvim .local/share/nvim
rm -rf "$HOME"
EOF

# Bundle fzf zsh shell integration (Ubuntu minimal/container images exclude /usr/share/doc/fzf/examples)
RUN set -eu; \
    mkdir -p /tmp/stage-fzf/.config/fzf; \
    curl -fsSL https://raw.githubusercontent.com/junegunn/fzf/master/shell/completion.zsh -o /tmp/stage-fzf/.config/fzf/completion.zsh; \
    curl -fsSL https://raw.githubusercontent.com/junegunn/fzf/master/shell/key-bindings.zsh -o /tmp/stage-fzf/.config/fzf/key-bindings.zsh; \
    tar -czf /bundle/assets/fzf.tar.gz -C /tmp/stage-fzf .config/fzf; \
    rm -rf /tmp/stage-fzf

# Download Nerd Fonts declared in .chezmoidata.yaml
RUN set -eu; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/dotfiles --override-data-file /src/dotfiles/.chezmoidata.yaml "$1"; }; \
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

# Copy installer, write manifest, generate SHA256SUMS
COPY docker/ubuntu/install_offline.sh /bundle/install.sh
RUN set -eu; \
    chmod 0755 /bundle/install.sh; \
    CHEZMOI="/bundle/bin/chezmoi"; \
    tmpl() { "$CHEZMOI" execute-template --init --source /src/dotfiles --override-data-file /src/dotfiles/.chezmoidata.yaml "$1"; }; \
    { \
      echo "GIT_SHA=${GIT_SHA}"; \
      echo "BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)"; \
      echo "UBUNTU_VERSION=$(tmpl '{{ .offline.ubuntu_version }}')"; \
      echo "NEOVIM_VERSION=$(tmpl '{{ .offline.neovim_version }}')"; \
      echo "GH_VERSION=$(tmpl '{{ .offline.gh_version }}')"; \
      echo "DELTA_VERSION=$(tmpl '{{ .packages.delta_version }}')"; \
      echo "CHEZMOI_VERSION=$(tmpl '{{ .offline.chezmoi_version }}')"; \
      echo "FONTS_VERSION=$(tmpl '{{ .fonts.version }}')"; \
    } > /bundle/manifest.env; \
    (cd /bundle && find . -type f ! -name 'SHA256SUMS' | LC_ALL=C sort | xargs sha256sum > /bundle/SHA256SUMS)

# Stage 2: Minimal immutable OCI asset exporter
FROM alpine:3.21

COPY --from=builder /bundle /bundle
COPY docker/ubuntu/entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
