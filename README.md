# xProfile — Dotfiles

Managed with [chezmoi](https://www.chezmoi.io/). Supports macOS and Ubuntu 22.04, with NvChad v2.5, AI tooling & agent skills, and Ubuntu offline bundle support.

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
| `make test` | **Test**: Run all lightweight OS template rendering simulation tests (macOS + Linux). |
| `make test-linux` | **Test (Linux)**: Run Linux rendering simulation tests. |
| `make test-macos` | **Test (macOS)**: Run macOS rendering simulation tests. |
| `make health` | **Health Check**: Run live environment health checks with `bats` (`tests/health_check.bats`). |
| `make bundle-offline` | **Offline Bundle**: Build the Ubuntu 22.04 offline installation tarball (`dist/xProfile-offline.tar.gz`) using Docker. |
| `make clean-offline` | **Clean Bundle**: Remove generated offline bundles (`dist/`). |
| `make krew` | **Kubernetes (krew)**: Install `kubectl krew` and curated plugins. |
| `make helm` | **Kubernetes (helm)**: Install `helm` via `asdf` and curated helm plugins. |
| `make iterm` | **iTerm2**: Install shell integration and utilities (`imgcat`, `imgls`). |
| `make clean` | **Cleanup**: Remove chezmoi-managed files and third-party tool directories (`.zprezto`, `.tmux`, `.asdf`). |
| `make help` | **Help**: List all available Makefile targets. |

---

## 🛠️ Major Components

- **Data-Driven Configuration (`.chezmoidata.yaml`)**: Central manifest for OS packages (`darwin`/`linux`), Nerd Fonts (`JetBrainsMono v3.2.1`), Git user info, Antigravity plugins, and AI tools (`npm_globals`, `npx_skills`).
- **AI Tooling & Agent Skills**:
    - **Antigravity CLI (`agy`)**: Installed with plugins (`obra/superpowers`, `DietrichGebert/ponytail`) via `run_onchange_before_06_install_antigravity.sh.tmpl`.
    - **CodeGraph (`@colbymchenry/codegraph`)**: Installed globally via npm and auto-configured for detected agents (`codegraph install --yes`, refreshed via `make update-ai`); manages agent instruction files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`) directly.
    - **Declarative `npx skills`**: Synced from `.chezmoidata.yaml` (`mattpocock/skills`, `vercel-labs/skills`, `tt-a1i/archify`) via `run_onchange_before_07_install_ai_tools.sh.tmpl` and mounted via `~/.gemini/config/skills.json`. (See [docs/ai-skills-workflow-guide.md](docs/ai-skills-workflow-guide.md) for daily workflow guidance.)
- **Neovim**: Powered by [NvChad v2.5](https://nvchad.com/).
    - **Flash.nvim**: Modern, lightning-fast jump motion.
    - **EasyAlign**: Powerful text alignment tool.
    - **Treesitter & Mason LSP**: Configured for `lua-language-server`, `stylua`, `html-lsp`, `css-lsp`, and `prettier` (with parsers for `vim`, `lua`, `vimdoc`, `html`, `css`).
- **Zsh**: Based on the [Prezto](https://github.com/sorin-ionescu/prezto) framework with Spaceship prompt, `fzf` integration, and modular plugins in `dot_config/zsh/parts/`.
- **Tmux**: User-friendly configuration via [Oh My Tmux](https://github.com/gpakosz/.tmux) with TPM plugins (`nord-tmux`, `tmux-sensible`, `tmux-copycat`, `tmux-sidebar`, `tmux-pain-control`, `tmux-prefix-highlight`, `tmux-resurrect`, `tmux-continuum`), `C-a` prefix, `history-limit 100000`, and `C-l` scrollback preservation.
- **Git & Developer CLI**: [git-delta](https://github.com/dandavison/delta) side-by-side diffs, GitHub CLI (`gh`), `ripgrep`, `fd`, `fzf`, `bat`, `tig`, `black` (Homebrew on macOS / `pipx` on Ubuntu), Node.js LTS (NodeSource on Linux), and `asdf` (managing versions declared in `.tool-versions`, e.g., `terraform`). Global `.gitignore` ignores `.codegraph/` and `.archify/`.
- **DevOps**: Pre-configured support for Terraform, Ansible, and Kubernetes (`make krew` / `make helm`).

---

## 📦 Ubuntu Offline Installation

Build a self-contained offline bundle on an internet-connected host with Docker:

```sh
make bundle-offline
```

This generates `dist/xProfile-offline.tar.gz`, containing:
- Pre-downloaded `.deb` packages derived from `.chezmoidata.yaml` (`packages.linux` and `git-delta`)
- Neovim Linux tarball (`v0.10.0`)
- Home snapshot with pre-warmed Lazy plugins, compiled Treesitter parsers, and Mason LSPs (`lua-language-server`, `stylua`, `html-lsp`, `css-lsp`, `prettier`), with `agy` and `.gemini` purged
- `chezmoi` binary and `install.sh`

Deploy on an air-gapped Ubuntu 22.04 host:

```sh
tar -xzf xProfile-offline.tar.gz
sudo ./install.sh            # auto-detects SUDO_USER or current user
sudo ./install.sh -u <user>  # or specify target username explicitly
```

`install.sh` extracts the snapshot with proper ownership and applies dotfiles with `is_offline: true`, automatically skipping internet-dependent installers (Antigravity, AI tools, `asdf`, and apt/brew installs).

---

## 📁 Project Layout

```text
dotfiles/
├── .chezmoidata.yaml                                 # Central manifest (packages, fonts, user, AI tools)
├── Makefile                                          # Entry point for init, updates, tests, and offline bundle
├── dot_*                                             # Dotfiles managed by chezmoi
├── dot_zshrc.tmpl                                    # OS-aware zsh configuration
├── dot_gitconfig.tmpl                                # OS-aware Git configuration (delta, aliases, LFS)
├── dot_gitignore                                     # Global gitignore (incl. .codegraph/, .archify/)
├── dot_tmux.conf.local                               # Oh My Tmux customizations & TPM plugins
├── dot_tool-versions                                 # asdf tool versions
├── dot_config/nvim/                                  # NvChad v2.5 overrides (lua/...)
├── dot_config/zsh/parts/                             # Modular zsh plugins
├── dot_gemini/config/skills.json                     # Mounts ~/.agents/skills for Antigravity CLI
├── .chezmoitemplates/                                # Shared zsh setup fragments
├── run_once_before_00_install_packages.sh.tmpl       # OS packages (brew/apt, delta, black, Node.js, asdf)
├── run_once_before_10_install_nvchad.sh.tmpl         # NvChad starter clone
├── run_once_before_15_setup_ssh.sh.tmpl              # SSH key setup
├── run_once_before_20_install_prezto.sh.tmpl         # Prezto installation
├── run_once_before_30_install_oh_my_tmux.sh.tmpl     # Oh My Tmux installation
├── run_once_after_install_fonts.sh.tmpl              # Nerd Fonts installation (Linux)
├── run_onchange_before_06_install_antigravity.sh.tmpl # Antigravity CLI & plugins (skipped when offline)
├── run_onchange_before_07_install_ai_tools.sh.tmpl   # npm AI globals, CodeGraph MCP, declarative npx skills
├── run_onchange_after_01_install_asdf_versions.sh.tmpl # asdf plugin & .tool-versions install
├── docker/ubuntu/                                    # Offline bundle Dockerfile & install_offline.sh
├── docs/                                             # AI skills workflow & agent architecture docs
└── tests/                                            # Simulation test suites & bats health checks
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
- [CodeGraph](https://github.com/colbymchenry/codegraph)
