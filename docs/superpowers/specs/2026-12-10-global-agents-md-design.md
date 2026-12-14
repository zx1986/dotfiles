# Global AGENTS.md — Design Spec

**Date**: 2026-12-10 (revised 2026-12-14)
**Branch**: `docs/agents-md`
**Scope**: Cross-platform (macOS + Ubuntu) global agent rules deployed via chezmoi to Antigravity (`agy`), Codex, Claude Code, and OpenCode.
**Source**: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/

---

## Goal

Deploy a single shared global instructions document (including the CodeGraph block) to all four AI coding CLI tools (`~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`) via plain chezmoi templates.

---

## Design

### 1. Shared Content — `.chezmoitemplates/agents.md`

Single source of truth for the global rules text (~3.1 KB, well under agy's 24 KB per-file limit):

- Line 1 records the source URL in a stripped chezmoi template comment (`{{- /* Source: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/ */ -}}`), so it is visible in the repo and omitted from all deployed files.
- Body contains the source post verbatim, followed by a blank line and the `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block.
- If CodeGraph updates its block in a future release, the block in `.chezmoitemplates/agents.md` is synced manually.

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
2. Each rendered file contains `Audit all unstructured agent-facing text`.
3. None of the rendered files contain `davidpetrie.com` (verifying the source URL comment is stripped).
4. Rendered files include the `<!-- CODEGRAPH_START -->` / `<!-- CODEGRAPH_END -->` block and do not end with a trailing blank line.

---

## Out of Scope

- Repo-local `AGENTS.md` for `xProfile` itself
- Additional personal rules (language, git safety, commit conventions, etc.)
- Executing the audit / blinded ablation eval described in the post
