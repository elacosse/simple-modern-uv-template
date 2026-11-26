# Multi-Model Review Synthesis

## Run Status
- **Run directory:** `openspec/changes/add-multi-model-review/reviews/20261126-061918`
- **Scope:** OpenSpec change `add-multi-model-review` (current uncommitted working tree changes)
- **Invocation:**
  - `change: add-multi-model-review`
  - `claude` — `effort=low` — `"focus on simplification opportunities"`
  - `gemini` — `effort=low` — `"check alignment with the OpenSpec spec and design"`
  - `codex` — `effort=low` (normalized from `loww`) — `"focus on edge cases and error handling"`
- **Models:**
  - `claude` (`claude-opus-5-5`, `ok`, 41.4s, `effort=low`)
  - `gemini` (`agy` / `gemini-4-neon`, `ok`, 61.7s, `effort=low`)
  - `codex` (`gpt-6.2-sol`, `ok`, 71.4s, `effort=low`)
- **Raw reports:** `claude.md`, `gemini.md`, `codex.md`, `meta.json`

## Standards
### Consensus (2-3 Models)
- **[judgment]** `devtools/review.py:277-320` — **Duplicated Code (run-directory naming loop)** *(flagged by: claude, gemini, codex)*: `resolve_run_dir` and `create_run_dir` duplicate the `timestamp` / `f"{timestamp}-{suffix}"` collision loop, and `exists()` vs `mkdir()` disagree on dangling symlinks. Share the candidate generator (or have dry-run check `lexists` / drop the duplicate loop).
- **[judgment]** `devtools/review.py:332-336,406-417` — **Primitive Obsession / Data Clumps** *(flagged by: claude, gemini)*: Raw `model_cfg: dict[str, Any]` values (`model`, `reasoning_effort`, `system_prompt_append`, `command`) are repeatedly extracted and coerced via `str(cfg.get(...) or "").strip()`. Normalize each `[models.<name>]` table once into a small `@dataclass` (`ModelConfig`).

### Verified Unique Catches (1 Model, Confirmed in Code)
- **[hard]** `devtools/review.py:436-511` — **`AGENTS.md` "No silent workarounds" (broad `except OSError` misreporting I/O errors as launch failures)** *(flagged by: codex)*: The `try` block covers opening log files, `subprocess.run`, and post-run report reading/cleanup, so a post-launch file I/O error is misreported as `"Failed to launch ..."`. Narrow the launch `OSError` handler to `subprocess.run`.
- **[judgment]** `devtools/review.sh:9-11` — **Unused `UV_CONFIG_FILE` export** *(flagged by: claude)*: `devtools/review.sh` exports `UV_CONFIG_FILE` even though it never invokes `uv`. Remove those 3 lines.
- **[judgment]** `devtools/review.py:465-497` — **Duplicated empty-report cleanup & result-dict assembly** *(flagged by: claude)*: Empty-report unlinking and `output_file`/`stderr_file` checks are repeated across branches; normalize cleanup once.
- **[judgment]** `tests/test_review.py:189-586` — **Duplicated TOML fixture boilerplate** *(flagged by: gemini)*: Six tests repeat near-identical TOML config strings; a small `_write_config(...)` helper would trim the repetition.

### Disagreements & Trade-offs
- **`PATH` append in `devtools/review.sh:6`:** Claude flagged `~/.local/bin:/opt/homebrew/bin` as speculative. However, non-login shells on macOS genuinely omit both directories where `claude`, `agy`, and `codex` are installed (verified during live testing), so keeping it appended at the end of `PATH` is intentional.
- **`.gitignore:70` (`!openspec/changes/**/reviews/**/*.log`):** Claude flagged this as scope creep relative to `spec.md:67`, while the previous review run flagged `*.log` hiding `<model>.stderr.log` relative to `design.md` Risks. Human decision: keep the negation so failure logs can be committed when needed, or drop it if you only want `.md`/`meta.json` committed.

## Spec
### Consensus (2-3 Models)
- **[wrong]** `devtools/review.py:336` — **`spec.md:25-26` ("invalid setting types ... exit non-zero with a clear diagnostic")** *(flagged by: gemini, codex)*: `extra_args = [str(arg) for arg in (model_cfg.get("extra_args") or [])]` does not validate that `extra_args` is a list of strings. Passing `extra_args = "--verbose"` silently splits into character flags (`["-", "-", "v", ...]`), and `extra_args = 123` raises an uncaught `TypeError`. Validate `extra_args` in `_prepare_models`.

### Verified Unique Catches (1 Model, Confirmed in Code)
- **[wrong]** `devtools/review.py:464` — **`spec.md:39` ("record all outcomes in `meta.json`")** *(flagged by: codex)*: `output_file.read_text(encoding="utf-8")` runs before checking `proc.returncode` and without catching `UnicodeDecodeError`, so non-UTF-8 bytes from a failing harness can crash `future.result()` and prevent `meta.json` from being written. Decode with `errors="replace"` (or catch `UnicodeDecodeError`).
- **[wrong]** `devtools/review.py:265-274` — **`spec.md:67` ("write outputs to `openspec/changes/<name>/reviews/<YYYYMMDD-HHMMSS>/`")** *(flagged by: codex)*: `_resolve_output_parent` validates `change_dir` but not `(change_dir / "reviews").resolve()`, so a symlinked `reviews` directory could write outside the change.
- **[wrong]** `openspec/changes/add-multi-model-review/proposal.md`, `design.md` — **Minor doc drift** *(flagged by: claude)*: `proposal.md` still references `gemini` CLI and omits `devtools/review.py` in Impact; `design.md` Risks still says `devtools/review.sh` for defaults.
- **[missing]** `openspec/changes/add-multi-model-review/tasks.md:16` — **`make review ARGS="--dry-run"` on a clean working tree** *(flagged by: claude)*: Because `inspect_git_scope` fails fast when there are no uncommitted changes, `make review ARGS="--dry-run"` requires either uncommitted changes, `--base <ref>`, or a path argument.

### Disagreements & Trade-offs
- **Codex stdout fallback (`devtools/review.py:460-462`):** Codex flagged copying `.codex.stdout.tmp` into `codex.md` when `-o` is empty as risking progress/banner stdout being treated as a valid review. Keep `-o` strict for real Codex runs if you prefer failing cleanly whenever `-o` is empty.

## Summary
Standards: 6 verified findings (1 `[hard]`, 5 `[judgment]`), worst is the overly broad `except OSError` in `devtools/review.py:436-511` misreporting artifact I/O failures as launch errors. Spec: 5 verified findings (4 `[wrong]`, 1 `[missing]`), worst is unvalidated `extra_args` types (`devtools/review.py:336`) and uncaught `UnicodeDecodeError` (`devtools/review.py:464`).
