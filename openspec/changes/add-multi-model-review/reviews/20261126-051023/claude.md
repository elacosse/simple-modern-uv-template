I've finished reading the diff and the OpenSpec artifacts. Here is the two-axis review.

## Standards

**(a) Documented standard violations**
- **[judgment] Speculative features.** AGENTS.md says "Zero speculative features" and "Subtraction over addition". The spec and `tasks.md` 1.2 list these flags: `--config`, `--base`, `--prompt`, paths, `--change`, `--strict` and `--dry-run`. The diff adds four more: `--models`, `--effort`, `--model-prompt` and `--model-id` (`devtools/review.sh:66-91`). It also adds a parser for them (`:218-236`), a merge loop for overrides (`:536-550`), an `overrides` block in meta.json (`:634-639`) and `reasoning_effort`/`command` keys in TOML (`devtools/review.toml:79,85-87`). The fix is to cut them, or to add them to the spec first.
- **[judgment] Python hidden from the required checks.** AGENTS.md requires `ruff` and `ty` on `devtools`. About 640 lines of Python sit in a bash heredoc (`devtools/review.sh:22-662`), so ruff, ty and coverage never see that code, and tests have to shell out. A simpler layout is `devtools/review.py` plus a 3-line `review.sh` wrapper. `design.md` §1 already allows a "companion" Python file.

**(b) Baseline smells**
- **[judgment] Duplicated Code / Data Clumps.** The result dict is built four times with the same fields (`model`, `reasoning_effort`, `system_prompt_append`, …): `review.sh:348-359, 370-382, 422-433, 440-452`. The two `model_id`/`effort` lookups are also repeated (`:274-275` vs `:341-342`). Fix: build one `base = {...}` and return `{**base, "status": ...}`.
- **[judgment] Duplicated Code.** `compose_system_prompt(...)` followed by `build_model_command(...)` appears in both the dry-run loop (`:567-581`) and the run loop (`:597-611`). Fix: work out the commands once, then either print them or run them. The prompt join `f"{system_prompt}\n\n---\n\n{user_prompt}" if system_prompt else …` is also repeated at `:299` and `:325`.
- **[judgment] Duplicated Code.** The block `except ValueError: print(...); return 2` appears four times (`:470, 491, 501, 532`). Fix: put `main` in a single `try`.
- **[judgment] Redundant cleanup.** `.codex.stdout.tmp` is deleted three times (`:417, 439, 454`); the `finally` alone covers every path.
- **Dead code.** `isinstance(data, dict)` at `:117` can never be false, because `tomllib.loads` always returns a dict. `bool(args.strict)` at `:480` wraps a value that is already a bool.
- **Inconsistent default.** A model missing from the TOML gets `enabled: False` (`:538`), but later checks use `.get("enabled", True)` (`:347, 552, 569`). Pick one default.
- **Mac-specific workaround.** `review.sh:6` hard-codes `/opt/homebrew/bin` onto PATH. `verify_file.sh:9` only adds `~/.local/bin`.

## Spec

**(a) Missing or partial**
- None of substance. The skill files are identical, and the smoke test, `make review` and `.gitignore` entry are all present.

**(b) Scope creep**
- The four per-harness override flags and the `command`/`reasoning_effort` config keys listed under Standards are not in `spec.md`. That spec only allows overriding the config file "via `--config <path>`".
- `inspect_git_scope` (`review.sh:132-165`) exits with an error when there is nothing to diff and adds commit lists and diff stats to the prompt. The spec only asks that the prompt "instruct each harness to review…".

**(c) Wrong implementation**
- **Gemini runs a different CLI.** The design says "`gemini -p "<user_prompt>"` … system prompt … via `GEMINI_SYSTEM_MD`". The code defaults to the `agy` binary with `--mode plan --effort` (`review.sh:276,300-304`; `review.toml:85`). `agent-skills.md:27-28` still says it runs the "`gemini`" CLI, so the docs and the design no longer match the code.
- **stderr logs won't be committed.** The design says to capture "`<model>.stderr.log` alongside `meta.json` so flag errors are immediately visible", but the existing `*.log` rule (`.gitignore:69`) ignores them. Change-scoped archives will therefore lose the logs.

## Summary
Standards: 9 findings. The worst is the speculative per-harness flags and duplicated result and command building in a file that ruff and ty can't check. Spec: 4 findings. The worst is the Gemini harness running `agy` instead of the `gemini` CLI with `GEMINI_SYSTEM_MD` that the design specifies.
