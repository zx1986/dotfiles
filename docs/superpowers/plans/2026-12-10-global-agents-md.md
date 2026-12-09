# Global AGENTS.md Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deploy a single shared global `AGENTS.md` instructions document via chezmoi to `~/.gemini/GEMINI.md` (agy), `~/.codex/AGENTS.md` (Codex), and `~/.claude/CLAUDE.md` (Claude Code) while preserving any existing CodeGraph marker block.

**Architecture:** Store the verbatim instructions text once in `.chezmoitemplates/agents.md` (with the source URL in a stripped template comment) and the CodeGraph-preserving merge logic once in `.chezmoitemplates/agents-modify`. Three 2-line `chezmoi:modify-template` files (`dot_gemini/modify_GEMINI.md`, `dot_codex/modify_AGENTS.md`, `dot_claude/modify_CLAUDE.md`) invoke `agents-modify` via `includeTemplate`. Simulation tests in `tests/suite_common.sh` verify all three targets, comment stripping, and CodeGraph preservation on both macOS and Linux.

**Tech Stack:** chezmoi v2 (`modify-template`, `includeTemplate`, Sprig `regexFind` / `trim`), bash simulation tests (`make test-macos`, `make test-linux`).

**Spec:** `docs/superpowers/specs/2026-12-10-global-agents-md-design.md`

## Global Constraints

- Content of `.chezmoitemplates/agents.md` MUST be the source post verbatim, with no framing wrapper.
- Source URL `https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/` MUST be recorded ONLY in a chezmoi template comment in `.chezmoitemplates/agents.md` and MUST NOT appear in any deployed file.
- All three targets MUST be deployed: `~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`.
- Existing `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` blocks in target files MUST be preserved verbatim after a single blank line; when no CodeGraph block exists (e.g., new file), output ends with a single trailing newline.
- Use `includeTemplate` (NOT `template`) inside `modify-template` files and `.chezmoitemplates/agents-modify`.
- Work on branch `docs/agents-md`; do NOT push to remote.

---

### Task 1: Shared templates, 3 modify targets, and simulation tests

**Files:**
- Create: `.chezmoitemplates/agents.md`
- Create: `.chezmoitemplates/agents-modify`
- Create: `dot_gemini/modify_GEMINI.md`
- Create: `dot_codex/modify_AGENTS.md`
- Create: `dot_claude/modify_CLAUDE.md`
- Modify: `tests/suite_common.sh`

**Interfaces:**
- Consumes: nothing
- Produces:
  - `.chezmoitemplates/agents.md` — shared prompt body with stripped source comment
  - `.chezmoitemplates/agents-modify` — shared merge template reading `.chezmoi.stdin`
  - `dot_gemini/modify_GEMINI.md` → `~/.gemini/GEMINI.md`
  - `dot_codex/modify_AGENTS.md` → `~/.codex/AGENTS.md`
  - `dot_claude/modify_CLAUDE.md` → `~/.claude/CLAUDE.md`

- [ ] **Step 1: Write the failing simulation tests**

Append to `tests/suite_common.sh` (at the end of the file, after the `.codegraph directory is ignored by chezmoi` check):

```sh
check "GEMINI.md rendered" "[[ -f \$TMP_HOME/.gemini/GEMINI.md ]]"
check "Codex AGENTS.md rendered" "[[ -f \$TMP_HOME/.codex/AGENTS.md ]]"
check "Claude CLAUDE.md rendered" "[[ -f \$TMP_HOME/.claude/CLAUDE.md ]]"
check "GEMINI.md contains audit instructions" "grep -q 'Audit all unstructured agent-facing text' \$TMP_HOME/.gemini/GEMINI.md"
check "Codex AGENTS.md contains audit instructions" "grep -q 'Audit all unstructured agent-facing text' \$TMP_HOME/.codex/AGENTS.md"
check "Claude CLAUDE.md contains audit instructions" "grep -q 'Audit all unstructured agent-facing text' \$TMP_HOME/.claude/CLAUDE.md"
check "GEMINI.md strips source URL comment" "! grep -q 'davidpetrie.com' \$TMP_HOME/.gemini/GEMINI.md"
check "Codex AGENTS.md strips source URL comment" "! grep -q 'davidpetrie.com' \$TMP_HOME/.codex/AGENTS.md"
check "Claude CLAUDE.md strips source URL comment" "! grep -q 'davidpetrie.com' \$TMP_HOME/.claude/CLAUDE.md"
check "modify_GEMINI.md preserves CodeGraph block" "printf '<!-- CODEGRAPH_START -->\nCG_SENTINEL\n<!-- CODEGRAPH_END -->\n' | chezmoi execute-template --source . --with-stdin -f dot_gemini/modify_GEMINI.md | grep -q 'CG_SENTINEL'"
```

- [ ] **Step 2: Run tests to verify they fail (RED)**

Run: `make test-macos`
Expected: FAIL — the new checks for `GEMINI.md`, `AGENTS.md`, `CLAUDE.md`, and `modify_GEMINI.md` fail (non-zero exit).

- [ ] **Step 3: Create `.chezmoitemplates/agents.md`**

Create `.chezmoitemplates/agents.md` with exact content:

```gotemplate
{{- /* Source: https://www.davidpetrie.com/blog/how-and-why-i-deleted-99-77-percent-of-our-repo-docs/ */ -}}
Audit all unstructured agent-facing text in this repo (AGENTS.md, skills, cursor rules, architecture/spec markdown docs) and replace as much of it as possible with executable code, types, lints, and tests. Then prove empirically what text actually earns its context window.

1. Inventory: list every doc, rule, and skill file, its byte size, and classify each claim into:
   - Restates code or types (delete)
   - Mechanically enforceable (convert into a linter, compiler check, typed API, or test, then delete the prose)
   - Irreducible judgment call (candidate to keep, only if concise)

2. Prune and enforce: move enforceable rules into CI/lints/tests first, delete the dead prose, and shrink root instructions to only what automated checks cannot catch.

3. Run a blinded ablation eval before keeping any remaining instructions/skills:
   - Pick 1 to 2 representative real tasks from this repo with an objective rubric and stress tests.
   - Pre-register a prune rule before running (for example: drop the larger text set unless its median beats the smaller set by at least 2 points).
   - Run 3 fresh isolated replicates per condition on clean commits that differ ONLY in the text under test:
     - A: full current instructions/skills
     - B: domain-only instructions
     - C: minimal root instructions only (0 skills/extra docs)
   - Audit transcripts for leaks (verify which files were actually opened vs just sitting in the system prompt).
   - Grade blinded diffs + built artifacts only (strip branch names, SHAs, and notes) using a separate judge model + automated probe tests.

4. Report the scorecard, which docs/skills were never opened, where extra text hurt or helped, and delete everything that fails the pre-registered prune rule. Turn any recurring failure modes into tests or lints, not new prose.
```

- [ ] **Step 4: Create `.chezmoitemplates/agents-modify`**

Create `.chezmoitemplates/agents-modify` with exact content:

```gotemplate
{{ includeTemplate "agents.md" . | trim }}
{{- $cg := regexFind "(?s)<!-- CODEGRAPH_START -->.*<!-- CODEGRAPH_END -->" .chezmoi.stdin }}
{{- if $cg }}

{{ $cg }}
{{- end }}
```

- [ ] **Step 5: Create the three `modify_` deployment targets**

Create all three files with the exact same 2-line content:
- `dot_gemini/modify_GEMINI.md`
- `dot_codex/modify_AGENTS.md`
- `dot_claude/modify_CLAUDE.md`

Content for each:

```gotemplate
{{- /* chezmoi:modify-template */ -}}
{{ includeTemplate "agents-modify" . }}
```

- [ ] **Step 6: Run simulation tests to verify they pass (GREEN)**

Run: `make test-macos && make test-linux`
Expected: Both suites pass with `0 failed` (macOS: 37 passed, Linux: 38 passed).

- [ ] **Step 7: Verify live `chezmoi apply` preservation in an isolated temp directory**

Run:

```bash
D=$(mktemp -d) && mkdir -p "$D/dst/.gemini" && \
printf 'old noise\n<!-- CODEGRAPH_START -->\nCG_KEEP\n<!-- CODEGRAPH_END -->\ntrailing noise\n' > "$D/dst/.gemini/GEMINI.md" && \
chezmoi apply --source . --destination "$D/dst" --cache "$D/cache" --persistent-state "$D/state" --exclude scripts --force && \
grep -q 'Audit all unstructured agent-facing text' "$D/dst/.gemini/GEMINI.md" && \
grep -q 'CG_KEEP' "$D/dst/.gemini/GEMINI.md" && \
! grep -q 'old noise' "$D/dst/.gemini/GEMINI.md" && \
! grep -q 'davidpetrie.com' "$D/dst/.gemini/GEMINI.md" && \
echo "APPLY_PRESERVE_OK" && rm -rf "$D"
```

Expected: `APPLY_PRESERVE_OK`.

- [ ] **Step 8: Commit**

```bash
git add .chezmoitemplates/agents.md .chezmoitemplates/agents-modify dot_gemini/modify_GEMINI.md dot_codex/modify_AGENTS.md dot_claude/modify_CLAUDE.md tests/suite_common.sh
git commit -m "feat: deploy global AGENTS.md to agy, Codex, and Claude Code via modify templates"
```
