## Standards

**(a) Breaches of documented standards**

- **[judgment] AGENTS.md "Zero speculative features" / "Subtraction over addition"**: `devtools/review.sh:6-8` exports `UV_CONFIG_FILE`, but the script never runs `uv`, so the export does nothing. Line 3 adds `~/.local/bin:/opt/homebrew/bin` to `PATH` for a problem no one has reported. Delete both and keep only the Python lookup and `exec`.
- **[judgment] AGENTS.md "Subtraction over addition"**: `.gitignore:70` adds `!openspec/changes/**/reviews/**/*.log`. This means `<model>.stderr.log` noise gets committed into change folders. The spec's list of archived files doesn't include stderr logs (`spec.md:67`). Drop the rule, or write stderr into `meta.json` instead.

**(b) Baseline smells (all [judgment])**

- **Duplicated Code**: `resolve_run_dir` (`devtools/review.py:277-294`) and `create_run_dir` (`:297-320`) contain the same timestamp-suffix collision loop. A dry run only needs `parent / timestamp`, so `resolve_run_dir` can go.
- **Duplicated Code**: the empty-report cleanup runs twice. `review.py:465-466` deletes the output file when there is no report, and `:479-480` checks for the same case again. The three result dicts at `:469-497` also repeat the `output_file`/`stderr_file` conditionals. Do the cleanup once, then build one result with `status` and `exit_code` filled in per branch.
- **Repeated Switches**: `build_model_command` (`review.py:338-391`) repeats `if model_id … if effort … extend(extra_args)` in each per-harness branch. A small per-harness table (base args, model flag, effort formatter, prompt delivery) would remove the repetition. In the same function, `default_binary = "agy" if name == "gemini"` (`:334`) duplicates `command = "agy"` in `review.toml:244`. Keep one source.
- **Duplicated Code**: `str(cfg.get(k, "") or "").strip()` appears five times (`review.py:332,333,335,411-413`). Normalize the values once in `_prepare_models`.
- **Data Clumps**: `(timeout, output_dir, strict)` is returned as a tuple (`review.py:113`) and its parts are passed around separately. Similarly, `(cmd, stdin_text)` and `(None, None)` travel together through `_plan_invocations` and `run_single_model`. A small dataclass for each would simplify `main`.
- **Middle Man / redundant guard**: `run_single_model:419` checks `enabled` and also `cmd is None`, which is the same condition. Disabled models could be recorded as skipped in `main` without sending them to the thread pool.
- **Duplicated Code**: `compose_system_prompt` is reused to merge `--model-prompt` overrides (`review.py:559`), and `parse_model_overrides(join_multiple=True)` (`:249-250`) joins them with the same `\n\n` rule. That's two places doing the same join.

## Spec

**(a) Missing or partial**
- Task 3.1 says to "verify `make review ARGS="--dry-run"` runs cleanly". In practice `--dry-run` stops at `inspect_git_scope` (`review.py:171-176`) on a clean tree, so the dry run depends on there being uncommitted changes.

**(b) Scope creep**
- The `.gitignore` negation that commits stderr logs (`.gitignore:70`) isn't asked for anywhere (`spec.md:67` lists only `.md`, `meta.json` and `synthesis.md`).
- The `PATH` and `UV_CONFIG_FILE` changes in `review.sh:3-8` aren't in the spec.

**(c) Wrong implementation / artifact drift**
- `proposal.md` says "locally installed `claude`, `gemini`, and `codex` CLIs", but the implementation calls `agy` (`review.toml:244`, `review.py:334`).
- The proposal's Impact section leaves `devtools/review.py` out of "New files", although `spec.md:86` and the smoke test (`template_smoke.py`) require it.
- `design.md` (Risks) says "Pin sensible defaults in `devtools/review.sh`", but the defaults actually live in `review.py`.

## Summary
Standards: 2 breaches of documented standards and 7 baseline smells. The worst is the duplicated run-directory loop plus the repeated result building in `run_single_model`, which together are about 60 lines that could be deleted. Spec: 1 missing or partial, 2 scope creep, 3 wrong implementation or artifact drift. The worst is the proposal and design still describing `gemini` and `review.sh` while the code uses `agy` and `review.py`.
