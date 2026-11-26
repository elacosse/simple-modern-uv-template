## Standards

### (a) Documented standard violations
None.

### (b) Baseline smells
- **`[judgment]` Primitive Obsession / Data Clumps** — `devtools/review.py:332-336` and `devtools/review.py:406-417`:
  `model_cfg: dict[str, Any]` is passed across `_prepare_models`, `_plan_invocations`, `build_model_command`, and `run_single_model`, with `"model"`, `"reasoning_effort"`, `"system_prompt_append"`, and `"enabled"` repeatedly extracted and coerced via `str(model_cfg.get(..., "") or "").strip()`.
  - *Fix:* Parse each `[models.<name>]` table once into a small `@dataclass` (`ModelConfig`) so field types and defaults are validated at load time and accessed as attributes.
- **`[judgment]` Duplicated Code** — `devtools/review.py:277-320`:
  `resolve_run_dir` (`devtools/review.py:277-294`) and `create_run_dir` (`devtools/review.py:297-320`) duplicate the `_resolve_output_parent(...)` call and the `timestamp` / `f"{timestamp}-{suffix}"` collision-avoidance loop.
  - *Fix:* Extract a shared candidate-name generator or have `resolve_run_dir` and `create_run_dir` share the suffix-iteration logic.
- **`[judgment]` Duplicated Code** — `tests/test_review.py:189-215`, `tests/test_review.py:253-276`, `tests/test_review.py:297-321`, `tests/test_review.py:341-364`, `tests/test_review.py:458-484`, `tests/test_review.py:562-586`:
  Six tests repeat nearly identical multi-line TOML config fixture boilerplate.
  - *Fix:* Extract a small `_write_config(tmp_path, ...)` helper in `tests/test_review.py`.

## Spec

### (a) Missing or partial
- **Partial validation of TOML setting types** — `devtools/review.py:336`:
  Spec (`openspec/changes/add-multi-model-review/specs/multi-model-review/spec.md:25-26`):
  > "WHEN the configured TOML file does not exist, contains invalid TOML syntax, or has invalid setting types (such as non-boolean `strict` or non-positive `timeout_seconds`) THEN the runner SHALL exit non-zero with a clear diagnostic message on stderr without invoking any model harness"
  In `devtools/review.py:336`, `extra_args = [str(arg) for arg in (model_cfg.get("extra_args") or [])]` does not check `isinstance(raw_extra_args, list)`. If a user sets `extra_args = "--verbose"` (a string instead of a list), it silently splits into individual characters (`["-", "-", "v", ...]`) instead of exiting non-zero with a diagnostic.

### (b) Scope creep
None.

### (c) Wrong implementation
None.

## Summary
Standards: 3 `[judgment]` baseline smells (worst: repeated raw-dict coercion / Primitive Obsession in `devtools/review.py:332-336,406-417`); Spec: 1 partial gap (worst: unvalidated `extra_args` type in `devtools/review.py:336`).
