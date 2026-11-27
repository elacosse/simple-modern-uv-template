# Spec Delta

## Purpose

Provides a TOML-configured multi-model code and specification review runner (`devtools/review.sh`) and matching agent skill (`multi-model-review`) that invokes Claude, Gemini, and Codex in parallel with read-only review instructions, supports host-agent verification and synthesis, and archives review trails alongside OpenSpec changes.

## ADDED Requirements

### Requirement: TOML review configuration
The system SHALL read review settings, the shared two-axis system prompt, and per-model configuration (`claude`, `gemini`, `codex`) from a TOML file (defaulting to `devtools/review.toml`, overridable via `--config <path>`), and SHALL support per-invocation CLI overrides archived in `meta.json`.

#### Scenario: Shared system prompt with optional per-model extension
- **WHEN** `devtools/review.toml` defines `[prompts].system` and a model entry defines a non-empty `system_prompt_append` (or `--model-prompt HARNESS=TEXT` is passed)
- **THEN** that model SHALL receive the shared system prompt combined with its per-model extension, while models with an empty extension SHALL receive only the shared system prompt

#### Scenario: Per-invocation subset and model overrides
- **WHEN** `--models`, `--effort`, `--model-prompt`, or `--model-id` flags are passed
- **THEN** the runner SHALL apply those overrides only for that invocation and archive the invocation arguments and overrides in `meta.json`

#### Scenario: Disabling a model in configuration
- **WHEN** a model entry sets `enabled = false` in `devtools/review.toml`
- **THEN** the runner SHALL skip invoking that model and record it as skipped in `meta.json`

#### Scenario: Invalid or missing configuration file
- **WHEN** the configured TOML file does not exist, contains invalid TOML syntax, or has invalid setting types (such as non-boolean `strict` or non-positive `timeout_seconds`)
- **THEN** the runner SHALL exit non-zero with a clear diagnostic message on stderr without invoking any model harness

### Requirement: Parallel harness invocation
The runner SHALL disable CLI sandboxing and approval prompts. The review prompt SHALL instruct models not to modify files. These instructions do not enforce read-only operation. Host restrictions still apply.
The runner SHALL invoke all enabled model harnesses (`claude`, `gemini`, `codex`) concurrently against the repository with instructions not to modify files, capturing each model's review output to `<run-dir>/<model>.md` and recording per-model status, exit code, duration, and command metadata in `<run-dir>/meta.json`.

#### Scenario: All enabled harnesses succeed
- **WHEN** all enabled harnesses complete within the configured timeout with exit code 0 and non-empty review output
- **THEN** the runner SHALL write `<model>.md` for each enabled model, write `meta.json`, print live completion progress and the run directory path, and exit 0

#### Scenario: Graceful degradation when a harness fails, produces empty output, or is missing
- **WHEN** `strict = false` (default) and one enabled harness CLI is not installed, fails to launch, times out, exits non-zero, or exits 0 with empty output while at least one other enabled harness succeeds
- **THEN** the runner SHALL still complete the remaining harnesses, record the failure or missing-CLI status in `meta.json`, and exit 0

#### Scenario: Strict mode or total failure
- **WHEN** `strict = true` (via config or `--strict`) and any enabled harness fails, OR when all enabled harnesses fail
- **THEN** the runner SHALL record all outcomes in `meta.json` and exit non-zero

#### Scenario: Nested harness invocation
- **WHEN** `devtools/review.sh` is invoked from inside an active host agent session (such as Claude Code with `CLAUDECODE` set in the environment)
- **THEN** the runner SHALL sanitize nested-session guard environment variables for child harness processes so the review invocation succeeds

### Requirement: Flexible review target selection
The runner SHALL accept flexible review targets and pass clear review scope instructions to every enabled harness.

#### Scenario: Default uncommitted diff review
- **WHEN** `devtools/review.sh` is invoked with no target flags or paths
- **THEN** the runner SHALL fail fast if there are no uncommitted changes or if git fails, and otherwise inject the changed-files summary and instruct each harness to review the repository's current uncommitted changes (staged and unstaged)

#### Scenario: Base ref comparison
- **WHEN** `devtools/review.sh --base <ref>` is invoked
- **THEN** the runner SHALL validate `<ref>` and fail fast if it does not resolve or has no diff, and otherwise inject commits in scope and diff stats and instruct each harness to review changes relative to `<ref>` (e.g. `<ref>...HEAD` plus any uncommitted changes)

#### Scenario: Explicit files or directories and custom focus prompt
- **WHEN** one or more paths and/or `--prompt <text>` are supplied
- **THEN** the review prompt SHALL scope the review to those paths and include the custom focus instructions

### Requirement: OpenSpec change archiving and ad-hoc storage
The runner SHALL store review artifacts either inside an active OpenSpec change directory (for automatic archiving and version control) or in a gitignored ad-hoc directory.

#### Scenario: Change-scoped review archived with OpenSpec
- **WHEN** `devtools/review.sh --change <name>` is invoked and `openspec/changes/<name>` exists
- **THEN** the runner SHALL write outputs to `openspec/changes/<name>/reviews/<YYYYMMDD-HHMMSS>/` so all review files (`claude.md`, `gemini.md`, `codex.md`, `meta.json`, and `synthesis.md`) are tracked in git and moved automatically by `openspec archive`

#### Scenario: Unknown OpenSpec change name
- **WHEN** `devtools/review.sh --change <name>` is invoked and `openspec/changes/<name>` does not exist
- **THEN** the runner SHALL exit non-zero with an error message without creating a change directory

#### Scenario: Ad-hoc review outside an OpenSpec change
- **WHEN** `devtools/review.sh` is invoked without `--change`
- **THEN** the runner SHALL write outputs to `<output_dir>/<YYYYMMDD-HHMMSS>/` (defaulting to `.review-runs/`), and `.review-runs/` SHALL be ignored by git

### Requirement: Host-agent synthesis skill and template integration
The repository SHALL include a `multi-model-review` agent skill in both `.agents/skills/multi-model-review/SKILL.md` and `.claude/skills/multi-model-review/SKILL.md`, a `make review` target, and template smoke-test coverage.

#### Scenario: Skill-driven review and verified synthesis
- **WHEN** an agent follows the `multi-model-review` skill
- **THEN** it SHALL run `devtools/review.sh` (passing `--change <name>` when reviewing an active OpenSpec change), read all raw `<model>.md` files and `meta.json`, verify unique catches and disagreements against the repository files, write `synthesis.md` into the run directory, and report Consensus findings, Verified unique catches, Disagreements/trade-offs, Run status, and links to raw reports

#### Scenario: Template capability survives bootstrap
- **WHEN** `devtools/template_smoke.py` renders and bootstraps a new project from this template
- **THEN** `devtools/review.sh`, `devtools/review.py`, `devtools/review.toml`, `.agents/skills/multi-model-review/SKILL.md`, and `.claude/skills/multi-model-review/SKILL.md` SHALL be present in the generated project and `.review-runs` SHALL be excluded from template copying
