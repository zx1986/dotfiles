# xProfile — Dotfiles

Managed with [chezmoi](https://www.chezmoi.io/). Supports macOS and Ubuntu (22.04/24.04 LTS), with NvChad v2.5, AI tooling & agent skills, and an Ubuntu 24.04 OCI offline bundle designed for private-Nexus environments.

---

## 🚀 Quick Start

Initialize your environment with a single command. The installer auto-detects your OS, installs dependencies (Homebrew/chezmoi), and applies your dotfiles and setup scripts.

```sh
git clone https://github.com/zx1986/dotfiles.git ~/dotfiles
cd ~/dotfiles
make init
```

### Common Commands

| Command | Description |
|---|---|
| `make init` | **Initialize**: Auto-detect OS, install Homebrew/chezmoi, and apply dotfiles and setup scripts. |
| `make update` | **Update (Main Workflow)**: Sync local directory changes via `chezmoi apply`. |
| `make update-ai` | **Update AI Tools**: Upgrade global npm AI packages, refresh CodeGraph MCP configs (`codegraph install --refresh`), update global `npx skills`, and update Antigravity plugins. |
| `make update-nvim` | **Update Neovim**: Sync and update Lazy.nvim plugins (`Lazy! sync`) and Mason registries (`MasonUpdate`) headlessly. |
| `make test` | **Test**: Run all lightweight OS template rendering simulation tests (macOS + Linux). |
| `make test-linux` | **Test (Linux)**: Run Linux rendering simulation tests. |
| `make test-macos` | **Test (macOS)**: Run macOS rendering simulation tests. |
| `make health` | **Health Check**: Run live environment health checks with `bats` (`tests/health_check.bats`). |
| `make build-offline` | **Offline Image**: Build the Ubuntu 24.04 offline OCI asset image (`dotfiles-offline:ubuntu-24.04`). |
| `make test-offline-e2e` | **Offline E2E**: Build the offline image and run the two-phase simulated Nexus + `--network none` E2E verification. |
| `make krew` | **Kubernetes (krew)**: Install `kubectl krew` and curated plugins. |
| `make helm` | **Kubernetes (helm)**: Install `helm` and curated helm plugins. |
| `make iterm` | **iTerm2**: Install shell integration and utilities (`imgcat`, `imgls`). |
| `make pinyin` | **Ubuntu Pinyin (IBus)**: Install and configure IBus Intelligent Pinyin (`ibus-libpinyin`) with Traditional Chinese default (`PINYIN_TRADITIONAL=0` for Simplified). |
| `make clean` | **Cleanup**: Remove chezmoi-managed files and third-party tool directories (`.zprezto`, `.tmux`, `.local/share/spaceship-prompt`). |
| `make help` | **Help**: List all available Makefile targets. |

---

## 🛠️ Major Components

- **Data-Driven Configuration (`.chezmoidata.yaml`)**: Central manifest for OS packages (`darwin`/`linux`), Nerd Fonts (`JetBrainsMono v3.2.1`), Git user info, Antigravity plugins, and AI tools (`npm_globals`, `npx_skills`).
- **AI Tooling & Agent Skills**:
    - **Antigravity CLI (`agy`)**: Installed with plugins (`obra/superpowers`, `DietrichGebert/ponytail`) via `run_onchange_before_06_install_antigravity.sh.tmpl`.
    - **CodeGraph (`@colbymchenry/codegraph`)**: Installed globally via npm and auto-configured for detected agents (`codegraph install --yes`, refreshed via `make update-ai`); manages agent instruction files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`) directly.
    - **Declarative `npx skills`**: Synced from `.chezmoidata.yaml` (`mattpocock/skills`, `vercel-labs/skills`, `tt-a1i/archify`) via `run_onchange_before_07_install_ai_tools.sh.tmpl` and mounted via `~/.gemini/config/skills.json`. (See [docs/ai-skills-workflow-guide.md](docs/ai-skills-workflow-guide.md) for daily workflow guidance.)
- **Neovim**: Powered by [NvChad v2.5](https://nvchad.com/) (updated via `make update-nvim`; see [docs/nvchad-cheatsheet.md](docs/nvchad-cheatsheet.md) for keymaps including `flash.nvim` navigation and buffer/tab switching).
    - **Flash.nvim**: Modern, lightning-fast jump motion.
    - **EasyAlign**: Powerful text alignment tool.
    - **Treesitter & Mason LSP**: Configured for `lua-language-server`, `stylua`, `html-lsp`, `css-lsp`, and `prettier` (with parsers for `vim`, `lua`, `vimdoc`, `html`, `css`).
- **Zsh**: Based on the [Prezto](https://github.com/sorin-ionescu/prezto) framework with standalone [Spaceship Prompt v4](https://spaceship-prompt.sh/) (native async rendering, configured in `dot_config/spaceship.zsh`), `fzf` integration, and modular plugins in `dot_config/zsh/parts/`.
- **Tmux**: User-friendly configuration via [Oh My Tmux](https://github.com/gpakosz/.tmux) with TPM plugins (`nord-tmux`, `tmux-sensible`, `tmux-copycat`, `tmux-sidebar`, `tmux-pain-control`, `tmux-prefix-highlight`, `tmux-resurrect`, `tmux-continuum`), `C-a` prefix, `history-limit 100000`, and `C-l` scrollback preservation.
- **Git & Developer CLI**: [git-delta](https://github.com/dandavison/delta) side-by-side diffs, GitHub CLI (`gh`), [gitleaks](https://github.com/gitleaks/gitleaks), `ripgrep`, `fd`, `fzf`, `bat`, `tig`, `black` (Homebrew on macOS / `pipx` on Ubuntu), and Node.js LTS (NodeSource on Linux). Global `.gitignore` ignores `.codegraph/` and `.archify/`.
- **DevOps & Networking**: Pre-configured support for Terraform, Ansible, and Kubernetes (`make krew` / `make helm`). See [docs/tools/README.md](docs/tools/README.md) for curated third-party CLI & networking tool guides (e.g., Pinggy).

---

## 📦 Ubuntu 24.04 Offline Installation (OCI + Private Nexus)

Offline mode separates responsibilities across three layers so no SSH private keys or build-time home paths ever enter the image:

1. **Private Nexus (APT)** provides standard Ubuntu 24.04 packages declared in `.chezmoidata.yaml` (`offline.apt_packages`, including `black`, `nodejs`, `zsh`, `tmux`, `ripgrep`, `bats`, etc.).
2. **GHCR OCI Asset Image** (`ghcr.io/zx1986/dotfiles-offline:ubuntu-24.04`, built & E2E-tested via GitHub Actions) ships only stateless GitHub-only assets: `chezmoi`, Neovim tarball, `fzf`, `gitleaks`, `git-delta` & `gh` `.deb` packages, clean dotfiles source, Prezto, Spaceship Prompt v4, Oh My Tmux (+ TPM & plugins), pre-warmed NvChad/Lazy/Treesitter/Mason LSPs, Nerd Fonts, `install.sh`, `manifest.env`, and `SHA256SUMS`.
3. **Target host** generates its own symlinks, persistent `is_offline = true` chezmoi config, and unique `~/.ssh/id_ed25519`.

Deploy on an air-gapped Ubuntu 24.04 host (with Docker and internal APT/Nexus access):

```sh
# 1. Export static bundle from OCI image (no --privileged required)
rm -rf /tmp/dotfiles-offline && mkdir -p /tmp/dotfiles-offline
docker run --rm --user "$(id -u):$(id -g)" -v /tmp/dotfiles-offline:/out ghcr.io/zx1986/dotfiles-offline:ubuntu-24.04

# 2. Verify checksums, install APT/deb packages, extract assets, and apply dotfiles
sudo /tmp/dotfiles-offline/install.sh -u <user>   # omit -u to auto-detect SUDO_USER; add --skip-apt if pre-installed
```

Build and verify locally:

```sh
make build-offline      # Build dotfiles-offline:ubuntu-24.04
make test-offline-e2e   # Run Phase 0 (secret/checksum audit) + Phase 1 (simulated Nexus) + Phase 2 (--network none bats)
```

---

## 📁 Project Layout

```text
dotfiles/
├── .github/workflows/offline-bundle.yml              # CI build, E2E verification, and GHCR publish
├── .chezmoidata.yaml                                 # Central manifest (packages, fonts, user, AI tools, offline)
├── Makefile                                          # Entry point for init, updates, tests, and offline OCI image
├── dot_*                                             # Dotfiles managed by chezmoi
├── dot_zshrc.tmpl                                    # OS-aware zsh configuration
├── dot_gitconfig.tmpl                                # OS-aware Git configuration (delta, aliases, LFS)
├── dot_gitignore                                     # Global gitignore (incl. .codegraph/, .archify/)
├── dot_tmux.conf.local.tmpl                          # Oh My Tmux customizations & TPM plugins (offline-aware)
├── dot_config/spaceship.zsh                          # Spaceship Prompt v4 async configuration
├── dot_config/nvim/                                  # NvChad v2.5 overrides (lua/...)
├── dot_config/zsh/parts/                             # Modular zsh plugins
├── dot_gemini/config/skills.json                     # Mounts ~/.agents/skills for Antigravity CLI
├── .chezmoitemplates/                                # Shared zsh setup fragments
├── run_once_before_00_install_packages.sh.tmpl       # OS packages (brew/apt, delta, black, Node.js)
├── run_once_before_10_install_nvchad.sh.tmpl         # NvChad starter clone
├── run_once_before_15_setup_ssh.sh.tmpl              # SSH key setup
├── run_once_before_20_install_prezto.sh.tmpl         # Prezto installation
├── run_onchange_before_25_install_spaceship.sh.tmpl  # Spaceship Prompt v4 installation (skipped when offline)
├── run_once_before_30_install_oh_my_tmux.sh.tmpl     # Oh My Tmux installation
├── run_once_after_install_fonts.sh.tmpl              # Nerd Fonts installation (Linux)
├── run_onchange_before_06_install_antigravity.sh.tmpl # Antigravity CLI & plugins (skipped when offline)
├── run_onchange_before_07_install_ai_tools.sh.tmpl   # npm AI globals, CodeGraph MCP, declarative npx skills
├── docker/ubuntu/                                    # OCI offline asset Dockerfile, entrypoint.sh, install_offline.sh
├── docs/                                             # Cheatsheets & guides (NvChad, AI skills workflow, docs/tools/ third-party guides)
└── tests/                                            # Simulation suites, air-gapped E2E script, bats health checks
```

---

## 🧪 Testing & Health Checks

The project uses a lightweight simulation framework to verify template rendering across OSes without needing Docker, plus a `bats` health check suite for verifying a live environment.

```sh
make test         # Run all simulation tests (macOS + Linux)
make test-linux   # Test Linux rendering simulation
make test-macos   # Test macOS rendering simulation
make health       # Run live environment health checks (bats)
```

---

## Reference

- [chezmoi](https://www.chezmoi.io/)
- [NvChad](https://nvchad.com/)
- [Prezto](https://github.com/sorin-ionescu/prezto)
- [Oh My Tmux](https://github.com/gpakosz/.tmux)
- [git-delta](https://github.com/dandavison/delta)
- [Gitleaks](https://github.com/gitleaks/gitleaks)
- [CodeGraph](https://github.com/colbymchenry/codegraph)
- [Pinggy](https://pinggy.io/)
