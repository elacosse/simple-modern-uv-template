# Proposal

## Why

Single-model code and specification reviews carry blind spots and model-specific biases. Running Claude, Gemini, and Codex in parallel against the same codebase—configured from a single TOML file with shared and per-model system prompts—lets developers and host agents triangulate findings, verify unique catches against the repository, and archive the complete review trail alongside OpenSpec changes.

## What Changes

- Add a TOML configuration file (`devtools/review.toml`) defining review runner settings, a shared base system prompt, and per-model settings (`claude`, `gemini`, `codex`) with optional per-model prompt extensions.
- Add an executable bash runner (`devtools/review.sh`) that parses `devtools/review.toml` via Python stdlib `tomllib`, invokes enabled harnesses in parallel with instructions to perform a read-only review, supports flexible review targets (uncommitted diff, `--base <ref>`, explicit paths, optional focus prompt), and writes raw outputs plus run metadata (`claude.md`, `gemini.md`, `codex.md`, `meta.json`).
- Support OpenSpec change archiving via `--change <name>`, writing review artifacts under `openspec/changes/<name>/reviews/<timestamp>/` so they are committed and archived automatically by `openspec archive`, while ad-hoc runs default to a gitignored `.review-runs/<timestamp>/` directory.
- Add a `multi-model-review` template skill in `.agents/skills/multi-model-review/SKILL.md` and `.claude/skills/multi-model-review/SKILL.md` that invokes `devtools/review.sh`, reads the raw reports, spot-checks unique catches and disagreements against the repository, writes `synthesis.md` into the run directory, and presents a structured synthesis.
- Add a `make review` target in `Makefile`, ignore `.review-runs/` in `.gitignore` and `devtools/template_smoke.py`, verify the template capability survives `devtools/bootstrap.py` in `devtools/template_smoke.py`, document usage in `agent-skills.md`, and add automated unit tests for config parsing, CLI argument/flag assembly, and output/archiving behavior.

## Capabilities

### New Capabilities

- `multi-model-review`: Multi-model parallel review runner configured via TOML (`devtools/review.toml`), invoked via bash (`devtools/review.sh`) or the `multi-model-review` agent skill, with read-only review instructions, host-agent synthesis, and OpenSpec change-scoped review archiving.

### Modified Capabilities

<!-- None. No existing specs exist in openspec/specs/. -->

## Impact

- **New files:** `devtools/review.toml`, `devtools/review.sh`, `devtools/review.py`, `.agents/skills/multi-model-review/SKILL.md`, `.claude/skills/multi-model-review/SKILL.md`, and unit tests under `tests/`.
- **Modified files:** `Makefile`, `.gitignore`, `devtools/template_smoke.py`, `agent-skills.md`.
- **Dependencies:** None added to `pyproject.toml` (uses Python >= 3.11 stdlib `tomllib` and locally installed `claude`, `agy`, and `codex` CLIs at runtime).
- **Packaging:** `devtools/` and `.claude/` are already excluded from wheel/sdist builds via `pyproject.toml`; no published package impact.
