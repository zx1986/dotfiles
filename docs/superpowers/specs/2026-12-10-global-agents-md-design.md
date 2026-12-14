# Global AGENTS.md — Design Spec

**Date**: 2026-12-10 (revised 2026-12-14)
**Branch**: `docs/agents-md`
**Scope**: Cross-platform (macOS + Ubuntu) global agent rules deployed via chezmoi to Antigravity (`agy`), Codex, Claude Code, and OpenCode.

---

## Goal

Deploy a single shared global instructions document to all four AI coding CLI tools (`~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`) via plain chezmoi templates.

---

## Design

### 1. Shared Content — `.chezmoitemplates/agents.md`

Single source of truth for the global rules text. It currently contains only the CodeGraph block (`<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->`).

- If CodeGraph updates its block in a future release, the block in `.chezmoitemplates/agents.md` is synced manually.
- On-demand reference material is kept out of the always-loaded rules and lives in `docs/` (ignored by chezmoi):
  - `docs/audit-agent-docs.md` — agent-docs audit procedure (source: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/)
  - `docs/agent-architecture-playbook.md` — agent system design playbook (source: public Google Drive file `GEMINI.md`)

### 2. Deployment Targets

Four 1-line `.tmpl` files render `.chezmoitemplates/agents.md` directly:

| Source file | Target path | Tool |
|---|---|---|
| `dot_gemini/GEMINI.md.tmpl` | `~/.gemini/GEMINI.md` | Antigravity (`agy`) |
| `dot_codex/AGENTS.md.tmpl` | `~/.codex/AGENTS.md` | Codex |
| `dot_claude/CLAUDE.md.tmpl` | `~/.claude/CLAUDE.md` | Claude Code |
| `dot_config/opencode/AGENTS.md.tmpl` | `~/.config/opencode/AGENTS.md` | OpenCode |

Each file contains:

```gotemplate
{{- template "agents.md" . -}}
```

### 3. Testing — `tests/suite_common.sh`

Simulation checks run by both `make test-macos` and `make test-linux`:

1. All four targets exist in `$TMP_HOME`: `.gemini/GEMINI.md`, `.codex/AGENTS.md`, `.claude/CLAUDE.md`, `.config/opencode/AGENTS.md`.
2. Each rendered file includes the `<!-- CODEGRAPH_START -->` / `<!-- CODEGRAPH_END -->` block.
3. `GEMINI.md` does not end with a trailing blank line.

---

## Out of Scope

- Repo-local `AGENTS.md` for `xProfile` itself
- Additional personal rules (language, git safety, commit conventions, etc.)
- Executing the audit / blinded ablation eval in `docs/audit-agent-docs.md`
