# Multi-Model Review Synthesis

## Run Status
- **Run directory:** `openspec/changes/add-multi-model-review/reviews/20261126-051023`
- **Scope:** OpenSpec change `add-multi-model-review` (current uncommitted working tree changes)
- **Invocation:**
  - `change: add-multi-model-review`
  - `claude` — `effort=medium` — `"focus on simplification opportunities"`
  - `gemini` — `effort=medium` — `"check alignment with the OpenSpec spec and design"`
  - `codex` — `effort=medium` — `"focus on edge cases and error handling"`
- **Models:**
  - `claude` (`claude-opus-5-5`, `ok`, 51.1s, `effort=medium`)
  - `gemini` (`agy` / `gemini-4-neon`, `ok` exit code but **empty output**, 11.4s, `effort=medium` — `gemini.stderr.log`: headless mode denied `command` permission)
  - `codex` (`gpt-6.2-sol`, `ok`, 148.6s, `effort=medium`)
- **Raw reports:** `claude.md`, `gemini.md` (empty), `gemini.stderr.log`, `codex.md`, `meta.json`

## Standards
### Consensus (2-3 Models)
- **[hard]** `devtools/review.sh:22` — **`AGENTS.md` required `ruff` & `ty` checks bypassed** *(flagged by: claude, codex)*: ~640 lines of Python live inside a Bash heredoc in `devtools/review.sh`, so `ruff check`, `ruff format`, and `uv check --locked` (`ty`) never inspect it. Move the Python logic to `devtools/review.py` and keep `devtools/review.sh` as a thin wrapper (already permitted by `design.md` §1).
- **[judgment]** `devtools/review.sh:348,370,422,440` — **Duplicated Code / Data Clumps** *(flagged by: claude, codex)*: The skipped, missing, completed, and timeout branches each reconstruct the same model-metadata dictionary (`model`, `reasoning_effort`, `system_prompt_append`, `output_file`, `stderr_file`, `command`). Build one shared base dict and merge branch-specific keys.

### Verified Unique Catches (1 Model, Confirmed in Code)
- **[hard]** `devtools/review.sh:132-166` — **`AGENTS.md` "No silent workarounds" (masking upstream git failures)** *(flagged by: codex)*: `inspect_git_scope` calls `_run_git(..., check=False)` for `git diff`, `git status`, and `git log` without checking `returncode`. A failing `git diff` (e.g., `fatal: no merge base`) produces empty stdout and is misreported as `"No changes found"`. Check `returncode` on every git command and surface stderr.
- **[hard]** `devtools/review.sh:490-492` — **`AGENTS.md` "No silent workarounds" (silent config coercion)** *(flagged by: codex)*: `bool(review_cfg.get("strict", False))` silently coerces `strict = "false"` to `True`, and `int(review_cfg.get("timeout_seconds", 300))` accepts non-positive values / bools or leaks an uncaught traceback on bad types. Validate `strict` is `bool` and `timeout_seconds` is a positive `int` (not `bool`).
- **[judgment]** `devtools/review.sh:567-611,299,325` — **Duplicated Code (command building, prompt join, `ValueError` handlers, `.codex.stdout.tmp` cleanup)** *(flagged by: claude)*: Command planning is duplicated between `--dry-run` and live execution; `<system>\n\n---\n\n<user>` join is duplicated between `gemini` and `codex`; four `except ValueError` blocks duplicate exit-code-2 handling; `.codex.stdout.tmp` is unlinked in three places when `finally` already handles it.
- **[judgment]** `devtools/review.sh:118,492,550` — **Dead code & inconsistent `enabled` default** *(flagged by: claude)*: `isinstance(data, dict)` is always true for `tomllib.loads`; `bool(args.strict)` wraps a `bool`; missing model tables default `enabled` to `False` at `:550` while later checks use `.get("enabled", True)`.

### Disagreements & Trade-offs
- **Speculative features (`--models`, `--effort`, `--model-prompt`, `--model-id`) vs. user-requested evolution:** Both Claude (under Standards) and Codex (under Spec) flagged the four per-harness CLI override flags and `reasoning_effort`/`command` TOML keys as out of sync with the original `spec.md`/`tasks.md`. These were explicitly requested by the user during implementation; the human decision is to **update the OpenSpec spec/design/tasks** to document them rather than removing them.
- **Hard-coded `/opt/homebrew/bin` in `devtools/review.sh:6`:** Flagged by Claude as Mac-specific compared to `devtools/verify_file.sh:9`. It is appended at the end of `PATH` (so harmless on Linux and preserves caller precedence), making it a low-risk convenience trade-off.

## Spec
### Consensus (2-3 Models)
- **[wrong]** `devtools/review.sh:276,298-307`, `devtools/review.toml:83-88`, `agent-skills.md:27-28`, `design.md:36` — **Gemini harness uses `agy` instead of `gemini` CLI, and `agy --mode plan` failed in headless mode** *(flagged by: claude, codex)*: The user explicitly requested `agy` for Gemini, so `design.md` and `agent-skills.md` are stale. More critically, in this live run `agy --mode plan` exited `0` with an **empty `gemini.md`** because headless mode denied `command` permission (`gemini.stderr.log:1`). Fix `agy` invocation permissions (e.g., allow read-only `git` commands via `--settings` or `--sandbox`) and treat empty output as failure.
- **[scope-creep]** `devtools/review.sh:66-91,538-562,646-651`, `devtools/review.toml:79,85-87` — **Per-harness CLI overrides & `reasoning_effort`/`command` config keys not in `spec.md`/`tasks.md`** *(flagged by: claude, codex)*: Spec says configuration overrides are via `--config <path>` only. Update `spec.md`, `design.md`, and `tasks.md` to capture the user-requested override flags and archived invocation metadata before archiving the change.

### Verified Unique Catches (1 Model, Confirmed in Code)
- **[wrong]** `devtools/review.sh:424-443` — **Empty report recorded as `ok`** *(flagged by: codex; confirmed live on `gemini.md`)*: Spec requires writing `<model>.md` for each enabled model. Both `gemini` (observed in this run!) and `codex` can exit `0` with an empty/missing output file and still be marked `ok`. Fail any model whose report file is missing or empty.
- **[wrong]** `devtools/review.sh:366-468,627` — **Launch `OSError` aborts entire run instead of degrading gracefully** *(flagged by: codex)*: Spec requires recording failure/missing status in `meta.json` and exiting `0` when another harness succeeds in non-strict mode. Catch `OSError` around `subprocess.run` so a broken executable/shebang does not crash `future.result()`.
- **[wrong]** `devtools/review.sh:258-263,602` — **Race condition on timestamped run directory creation** *(flagged by: codex)*: `resolve_run_dir` checks `candidate.exists()` before `mkdir(exist_ok=True)`, allowing concurrent runs in the same second to overwrite each other. Reserve the directory atomically with `mkdir(exist_ok=False)` in a retry loop.
- **[wrong]** `devtools/review.sh:247-253` — **`--change` accepts `archive` and `.` outside an active OpenSpec change** *(flagged by: codex)*: Reject `.`, `archive`, and any directory that does not look like an active change under `openspec/changes/`.
- **[wrong]** `.gitignore:69` — **`*.log` ignores `<model>.stderr.log` in archived change reviews** *(flagged by: claude)*: Design calls for capturing `<model>.stderr.log` alongside `meta.json`, but `.gitignore:69` (`*.log`) prevents git from tracking stderr logs inside `openspec/changes/<name>/reviews/`. Add `!openspec/changes/**/reviews/**/*.log` (or rename to `.stderr.txt`).
- **[missing]** `tests/test_review.py:24-88,175-203` — **Parallel execution test does not prove concurrency** *(flagged by: codex)*: Task 1.3 requires verifying parallel execution, but current stubs exit immediately without a synchronization barrier. Add a stub rendezvous (with bounded timeout) so a serial runner would fail.
- **[scope-creep]** `devtools/review.sh:133-166` — **Fail-fast git scope check and commit/diff-stat prompt injection not in `spec.md`** *(flagged by: claude)*: Document in `spec.md` alongside the other post-proposal refinements.

### Disagreements & Trade-offs
- None between Claude and Codex; Gemini produced no report due to the `agy` headless permission error.

## Summary
Standards: 6 verified findings (3 `[hard]`, 3 `[judgment]`), worst is `devtools/review.sh` masking git failures as empty diffs and hiding 640 lines of Python from `ruff`/`ty`. Spec: 9 verified findings (6 `[wrong]`, 1 `[missing]`, 2 `[scope-creep]`), worst is `agy --mode plan` denying `command` permission in headless mode and being recorded as `ok` with an empty `gemini.md`.
