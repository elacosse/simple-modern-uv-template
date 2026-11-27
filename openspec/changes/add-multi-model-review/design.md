# Design

## Context

This repository is a Python 3.11+ (`uv`) project template with `openspec/` initialized, executable shell utilities under `devtools/` (e.g., `devtools/verify_file.sh`), convenience targets in `Makefile`, and agent skills mirrored under `.agents/skills/` (Codex / Antigravity) and `.claude/skills/` (Claude Code). See `proposal.md` for motivation and `specs/multi-model-review/spec.md` for required behavior.

`pyproject.toml` enforces a strict dependency freeze and 100% branch coverage on `src/changeme`, while `devtools/` scripts are tested via `tests/` and verified end-to-end by `devtools/template_smoke.py`.

## Goals / Non-Goals

**Goals:**
- Single source of truth for review config (`devtools/review.toml`) and execution (`devtools/review.sh`), with zero new Python or shell dependencies.
- Parallel execution with read-only review instructions of `claude`, `gemini`, and `codex` CLIs from both terminal (`./devtools/review.sh` / `make review`) and host agents (`/multi-model-review`).
- Deterministic, testable config parsing and command construction so unit tests can verify behavior without making live LLM calls.
- Seamless OpenSpec review archiving by placing change-scoped runs inside `openspec/changes/<name>/reviews/<timestamp>/`.

**Non-Goals:**
- Building an HTTP/API client or managing API keys directly (each harness CLI manages its own authentication).
- Running a 4th LLM call inside `devtools/review.sh` to synthesize outputs (synthesis belongs to the host agent via `SKILL.md`).
- Modifying OpenSpec's schema or `openspec/config.yaml` (storing reviews in `reviews/` inside the change directory works with the default `spec-driven` schema out of the box).

## Decisions

### 1. Bash entrypoint + companion Python stdlib runner (`devtools/review.py`)
- **Decision:** Keep `devtools/review.sh` as a thin user-facing bash entrypoint (matching `devtools/verify_file.sh`) that invokes `devtools/review.py` using Python 3.11+ stdlib (`tomllib`, `concurrent.futures`, `json`).
- **Rationale:** Pure bash cannot reliably parse multi-line TOML strings or emit valid JSON, and placing the Python logic in `devtools/review.py` rather than a heredoc ensures `ruff` and `ty` check it automatically and allows direct unit testing.

### 2. Per-harness invocation and system-prompt mapping
- **Decision:** Normalize each locally installed harness CLI behind a small per-model adapter inside `devtools/review.py`:
  - **`claude`:** Run with `CLAUDECODE` unset via `claude -p --dangerously-skip-permissions --no-session-persistence --system-prompt "<effective_system_prompt>" [--model <model>] [--effort <level>] [extra_args...] "<user_prompt>"`, capturing stdout to `claude.md` and stderr to `claude.stderr.log`.
  - **`codex`:** Run with `codex exec --dangerously-bypass-approvals-and-sandbox --ephemeral -o "<run-dir>/codex.md" [-m <model>] [-c model_reasoning_effort="<level>"] [extra_args...] -`, passing the combined system and user prompt via stdin so `codex.md` contains the clean final response.
  - **`gemini` (via `agy`):** Run with `agy --dangerously-skip-permissions --output-format text [--model <model>] [--effort <level>] [extra_args...] -p "<combined_prompt>"`, capturing stdout to `gemini.md`.
- CLI sandboxes and approval prompts are disabled. The prompt requests a read-only review but cannot enforce it. Host restrictions still apply.
- **Rationale:** Each CLI has different flags for headless mode, approval bypass, reasoning effort, and system prompt injection. Encapsulating these adapters in one place keeps `devtools/review.toml` clean and portable.

### 3. Two-axis output contract & host-agent synthesis (`SKILL.md`)
- **Decision:** The shared `[prompts].system` in `devtools/review.toml` instructs every model to evaluate along two strictly separate axes (`## Standards` combining documented repo standards with 12 Fowler *Refactoring* ch. 3 smells, and `## Spec` checking missing/partial, scope creep, and wrong implementation) plus a one-line `## Summary`. The `multi-model-review` skill parses conversational per-model directives into `--models`/`--effort`/`--model-prompt`/`--model-id`, runs `devtools/review.sh`, verifies unique catches and disagreements against repository files, and writes `synthesis.md` (including archived invocation metadata).

### 4. Change-scoped archiving inside `openspec/changes/<name>/reviews/`
- **Decision:** When `--change <name>` is passed, write runs to `openspec/changes/<name>/reviews/<YYYYMMDD-HHMMSS>/` and commit all files (`claude.md`, `gemini.md`, `codex.md`, `meta.json`, `synthesis.md`). Ad-hoc runs (no `--change`) write to `.review-runs/<YYYYMMDD-HHMMSS>/`, which is gitignored.
- **Rationale:** `openspec-archive-change` moves the entire `openspec/changes/<name>/` directory into `openspec/changes/archive/YYYY-MM-DD-<name>/`. Storing reviews under `reviews/` requires zero schema customization and preserves the full review audit trail alongside the archived spec.

### 5. Dual-directory skill installation without script duplication
- **Decision:** Keep `devtools/review.sh` and `devtools/review.toml` in `devtools/` and place thin `SKILL.md` files in both `.agents/skills/multi-model-review/SKILL.md` and `.claude/skills/multi-model-review/SKILL.md` (matching how `openspec-*` skills are mirrored in this repo).
- **Rationale:** Avoids duplicating executable scripts or TOML configs across agent directories while ensuring discovery in Codex, Antigravity, and Claude Code.

## Risks / Trade-offs

- **[CLI flag drift across harness upgrades]** -> Pin sensible defaults in `devtools/review.py`, allow per-model `extra_args` overrides in `devtools/review.toml`, and capture stderr logs (`<model>.stderr.log`) alongside `meta.json` so flag errors are immediately visible.
- **[Slow or hanging model harness]** -> Enforce `timeout_seconds` from `devtools/review.toml` per harness (using `timeout` or Python subprocess timeout) so one stalled CLI cannot block the other two indefinitely.
- **[Dry-run / automated testing without live LLM calls]** -> Support a `--dry-run` flag (or fake harness binaries on `PATH` in pytest) so unit tests verify TOML parsing, prompt composition, parallel execution, graceful degradation, `--strict`, and `--change` output placement deterministically with zero network calls.
- **[`codespell` / `ruff` / `yamllint` CI checks]** -> Ensure all new markdown, TOML, bash, and Python test files pass `make check` and `make template-test`.
