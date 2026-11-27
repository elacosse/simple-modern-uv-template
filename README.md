# changeme

<!-- template-setup:start -->
## Start a New Project

Create a repository from this GitHub template, clone it, install
[uv](https://docs.astral.sh/uv/getting-started/installation/), and run:

```shell
uv run python devtools/bootstrap.py \
  --project-name my-project \
  --github-org my-github-name \
  --author-name "My Name" \
  --author-email me@example.com \
  --description "What this project does"
```

The command renames the package, updates project metadata and documentation, and refreshes
`uv.lock`.

Then run `make setup` to install dependencies and Git hooks, followed by `make check`.
CI is disabled by default; see [development.md](development.md) to enable it.
<!-- template-setup:end -->

[![PyPI](https://img.shields.io/pypi/v/changeme.svg)](https://pypi.org/project/changeme/)

A modern Python project template with `uv`, `pre-commit`, and `pytest`.

## Installation

To install the package, run:

```shell
pip install changeme
```

## Usage

To use the CLI, run:

```shell
changeme --name "Your Name"
```

This will output:

```
Hello, Your Name!
```

## Optional AI Agent Skills

See the [agent skills guide](agent-skills.md) for installation and selection.

### Multi-Model Review Agents

Run Claude (`claude`), Gemini (`agy`), and Codex (`codex`) in parallel for a
read-only, two-axis (**Standards** + **Spec**) review configured in
`devtools/review.toml`.

The runner disables CLI sandboxes and approval prompts. The review prompt asks
models not to change files, but cannot enforce that request. Host restrictions
still apply and can prevent the CLIs from starting.

```shell
# Review uncommitted changes (writes to gitignored .review-runs/<timestamp>/)
./devtools/review.sh
make review

# Review against a git ref or archive alongside an active OpenSpec change
./devtools/review.sh --base main
./devtools/review.sh --change my-change
```

From an AI coding assistant, invoke the built-in `/multi-model-review` skill
(installed in `.agents/skills/` and `.claude/skills/`) with optional per-model
reasoning effort (`low` | `medium` | `high`) and focus instructions:

```text
/multi-model-review
change: my-change
claude - medium - focus on simplification opportunities
gemini - medium - check alignment with the OpenSpec spec and design
codex - medium - focus on edge cases and error handling
```

The host agent verifies unique catches and disagreements against the codebase
and writes `synthesis.md` alongside the raw reports (archived automatically with
`openspec archive` when `--change` is used). See [agent-skills.md](agent-skills.md)
for more options.

## Project Docs

For how to install uv and Python, see [installation.md](installation.md).

For development workflows, see [development.md](development.md).

For instructions on publishing to PyPI, see [publishing.md](publishing.md).

* * *

*This project was built from
[simple-modern-uv](https://github.com/jlevy/simple-modern-uv).*
