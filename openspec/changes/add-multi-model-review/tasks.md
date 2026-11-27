# Tasks

## 1. TOML Configuration & Bash Runner

- [x] 1.1 Create `devtools/review.toml` with `[review]` settings (`timeout_seconds`, `output_dir`, `strict`), `[prompts].system` (two-axis Standards + Spec rubric), and `[models.claude]`, `[models.gemini]`, `[models.codex]` sections (`enabled`, `command`, `model`, `reasoning_effort`, `extra_args`, `system_prompt_append`), and verify it parses cleanly with Python `tomllib`
- [x] 1.2 Implement `devtools/review.py` and thin executable wrapper `devtools/review.sh` supporting parallel invocation with read-only review instructions of `claude`, `agy` (Gemini), and `codex`, nested-session env sanitization (`CLAUDECODE`), per-harness timeout/launch-error/empty-output handling, graceful degradation vs. `--strict`, fail-fast git scope validation, atomic run-dir reservation, `--dry-run`, `--config`, `--base`, `--prompt`, `--models`, `--effort`, `--model-prompt`, `--model-id`, positional path targets, and `--change <name>` output routing (`openspec/changes/<name>/reviews/<timestamp>/` vs. `.review-runs/<timestamp>/`), and verify `bash -n devtools/review.sh` succeeds
- [x] 1.3 Add `tests/test_review.py` using temporary stub binaries on `PATH` to verify TOML parsing, shared + `system_prompt_append` composition, disabled models, invalid/missing TOML errors, parallel execution, graceful degradation, `--strict`/total-failure exit codes, `CLAUDECODE` sanitization, `--base`/paths/`--prompt` scoping, `--change` archiving path validation, and ad-hoc output routing, and verify `uv run pytest tests/test_review.py` passes

## 2. Multi-Model Review Agent Skill & Documentation

- [x] 2.1 Create `.agents/skills/multi-model-review/SKILL.md` and `.claude/skills/multi-model-review/SKILL.md` instructing the host agent to invoke `devtools/review.sh` (with `--change <name>` for active OpenSpec changes), read `meta.json` and raw `<model>.md` reports, spot-check unique catches and disagreements against repository files, write `synthesis.md` into the run directory, and report structured findings with links to raw outputs, and verify both skill files stay identical and pass `codespell`
- [x] 2.2 Document the multi-model review runner, `devtools/review.toml`, `make review`, and OpenSpec review archiving in `agent-skills.md`, and verify `uv run codespell agent-skills.md` passes

## 3. Template & Workflow Integration

- [x] 3.1 Add a `review` target to `Makefile` invoking `./devtools/review.sh` (forwarding optional arguments) and add `.review-runs/` to `.gitignore`, and verify `make review ARGS="--dry-run"` runs cleanly
- [x] 3.2 Update `devtools/template_smoke.py` to exclude `.review-runs` from template copies and assert that `devtools/review.sh`, `devtools/review.toml`, `.agents/skills/multi-model-review/SKILL.md`, and `.claude/skills/multi-model-review/SKILL.md` are present after `devtools/bootstrap.py`, and verify `make template-test` passes

## 4. Full Verification

- [x] 4.1 Run `make check` (`codespell`, `ruff`, `uv check --locked`, `yamllint`, and `pytest` with 100% coverage on `src/changeme`) and `openspec validate add-multi-model-review`, and verify all checks pass
