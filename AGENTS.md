# AGENTS.md

Development guide for AI agents working in this repository. Keep repo-only docs out of `$HOME` via `.chezmoiignore`.

## Purpose & Target Environments

This repository manages personal dotfiles with [chezmoi](https://www.chezmoi.io/). Every change must stay valid across three runtime targets:

| Target | Shells | Package Source | Scope |
| --- | --- | --- | --- |
| **macOS** (`arm64`, online) | `bash` 3.2 / `zsh` | Homebrew | Full workstation + AI tools |
| **Ubuntu 24.04 LTS** (`amd64`, online) | `bash` 5.x / `zsh` | APT (+ NodeSource / pipx) | Full workstation + AI tools |
| **Ubuntu 24.04 LTS** (`amd64`, offline) | `bash` 5.x / `zsh` | Private Nexus APT/Go/PyPI/npm + GHCR OCI asset image (`linux/amd64`) | Core CLI/shell/Neovim/Tmux only (excludes AI tools) |

## Cross-Platform & Template Rules

- **Shebang at byte 0:** Every non-empty rendered `run_*.sh.tmpl` must start with `#!/bin/sh` or `#!/bin/bash` on line 1. Trim newlines on any template tag before a shebang using `-}}` (e.g., `{{- if not (index . "is_offline") -}}`).
- **Shell portability:** Keep `#!/bin/sh` scripts strictly POSIX. Keep `#!/bin/bash` scripts shared with macOS compatible with **Bash 3.2** (avoid `mapfile`, `declare -A`, `${var,,}`).
- **Zsh startup:** Keep `dot_zshrc.tmpl` and `.chezmoitemplates/zsh_*` clean under non-TTY `zsh -i -c` (CI/`bats`) and minimal Linux hosts lacking `en_US.UTF-8` (unset `LC_CTYPE` on Linux; fall back to `C.UTF-8`). Guard TTY-only behavior with `[[ -t 0 ]]`.
- **Complete offline blocks:** Wrap `{{- if not (index . "is_offline") }}` around entire `if ... fi` statements so `is_offline: true` never produces empty `then ... fi` or `then ... elif` branches.
- **Chezmoi source hygiene:** Add repo-only files and directories (`AGENTS.md`, `.githooks/`, `.github/`, `docs/`, `tests/`, `scripts/`, `docker/`) to `.chezmoiignore` so `chezmoi apply` never copies them into `$HOME`.
- **Stateless offline OCI & zero secrets:** Never run `chezmoi apply`, `ssh-keygen`, or snapshot `/home/user` inside `docker/ubuntu/Dockerfile`. Centralize versions and package lists in `.chezmoidata.yaml`. Ensure zero private keys and zero build-time absolute symlinks or wrapper paths enter git or the OCI bundle.

## Verification Gates

- `make init` and `make update` enable `.githooks/pre-commit` automatically (also runnable standalone via `make install-hooks`) to block private keys.
- Run `make test` after any template, dotfile, script, or hook change (covers macOS/Linux rendering, shebangs, offline `bash -n`, and tracked private-key scan).
- `make test-offline-e2e` (validates checksums/no secrets, simulated Private Nexus install, and `--network none` `bats`) is handled by CI and may be skipped locally unless explicitly requested. Docker images and builds always target `linux/amd64`; when running locally on Apple Silicon macOS (`arm64`), set `DOCKER_DEFAULT_PLATFORM=linux/amd64`.
