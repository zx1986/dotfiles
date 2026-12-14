# Global AGENTS.md — Design Spec

**Date**: 2026-12-10
**Branch**: `docs/agents-md`
**Scope**: Cross-platform (macOS + Ubuntu) global agent rules deployed via chezmoi to Antigravity (`agy`), Codex, Claude Code, and OpenCode.
**Source**: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/

---

## Goal

Deploy a single shared global instructions document to all four AI coding CLI tools (`~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`) via chezmoi while preserving any existing `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block maintained by CodeGraph.

---

## Context

- `~/.gemini/GEMINI.md` (agy) and `~/.codex/AGENTS.md` (Codex) currently contain only the CodeGraph block (`<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->`).
- `~/.claude/CLAUDE.md` does not exist yet on this machine, but is pre-provisioned so Claude Code picks up the same rules once installed.
- Plain chezmoi target files would overwrite CodeGraph's managed block and cause churn on every `chezmoi apply`. Chezmoi v2 `modify-template` scripts (`{{- /* chezmoi:modify-template */ -}}`) read the existing target file on `.chezmoi.stdin`, allowing chezmoi to own everything outside the CodeGraph markers while preserving CodeGraph's block verbatim.
- Per chezmoi's `modify-template` behavior, `.chezmoitemplates/` partials are invoked via `includeTemplate` (not `template`).

---

## Design

### 1. Shared Content — `.chezmoitemplates/agents.md`

Stores the single source of truth for the global rules text (~2.3 KB, well under agy's 24 KB per-file limit).

- Line 1 records the source URL in a chezmoi template comment (`{{- /* Source: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/ */ -}}`), so it is visible in the repo and omitted from all deployed files.
- Body contains the source post verbatim, with no framing wrapper.

### 2. Shared Merge Logic — `.chezmoitemplates/agents-modify`

```gotemplate
{{ includeTemplate "agents.md" . | trim }}
{{- $cg := regexFind "(?s)<!-- CODEGRAPH_START -->.*<!-- CODEGRAPH_END -->" .chezmoi.stdin }}
{{- if $cg }}

{{ $cg }}
{{- end -}}
```

- Renders `.chezmoitemplates/agents.md` (trimmed to a single trailing newline).
- If `.chezmoi.stdin` contains a `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block, appends one blank line followed by that block verbatim.
- Any other pre-existing content outside the CodeGraph markers is replaced so chezmoi owns the rest of the file cleanly.

### 3. Deployment Targets

Four 2-line `modify_` templates invoke `agents-modify`:

| Source file | Target path | Tool |
|---|---|---|
| `dot_gemini/modify_GEMINI.md` | `~/.gemini/GEMINI.md` | Antigravity (`agy`) |
| `dot_codex/modify_AGENTS.md` | `~/.codex/AGENTS.md` | Codex |
| `dot_claude/modify_CLAUDE.md` | `~/.claude/CLAUDE.md` | Claude Code |
| `dot_config/opencode/modify_AGENTS.md` | `~/.config/opencode/AGENTS.md` | OpenCode |

Each file contains:

```gotemplate
{{- /* chezmoi:modify-template */ -}}
{{ includeTemplate "agents-modify" . }}
```

- When the target file does not exist yet (e.g. `~/.claude/CLAUDE.md`), `.chezmoi.stdin` is empty and chezmoi creates the file with just the `agents.md` content.
- When CodeGraph updates its block later, the next `chezmoi apply` preserves the updated block without conflict.

### 4. Testing — `tests/suite_common.sh`

Add simulation checks run by both `make test-macos` and `make test-linux`:

1. All four targets exist in `$TMP_HOME`: `.gemini/GEMINI.md`, `.codex/AGENTS.md`, `.claude/CLAUDE.md`, `.config/opencode/AGENTS.md`.
2. Each rendered file contains `Audit all unstructured agent-facing text`.
3. None of the rendered files contain `davidpetrie.com` (verifying the source URL comment is stripped).
4. CodeGraph preservation test: pipe a fixture containing a `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block into `chezmoi execute-template --source . --with-stdin -f dot_gemini/modify_GEMINI.md` (or apply against a pre-seeded `$TMP_HOME/.gemini/GEMINI.md`) and verify both the `agents.md` text and the CodeGraph block appear in the output.

---

## Known Trade-off

Because the post is deployed verbatim without a framing trigger line, agents in arbitrary repositories may interpret the opening imperative ("Audit all unstructured agent-facing text in this repo...") as an immediate instruction. This trade-off is accepted knowingly; if it causes unwanted behavior in practice, a one-line trigger frame can be added to `.chezmoitemplates/agents.md` later.

## Out of Scope

- Repo-local `AGENTS.md` for `xProfile` itself
- Additional personal rules (language, git safety, commit conventions, etc.)
- Executing the audit / blinded ablation eval described in the post
