---
description: "Use uv for Python package installation and environment management"
condition: '(?:^|[\n;&|]+)\s*(?:sudo\s+)?(?:pip(?:3(?:\.\d+)?)?\s+install\b|python(?:3(?:\.\d+)?)?\s+-m\s+(?:pip\s+install|venv|virtualenv)\b|(?:virtualenv|poetry|pipenv|conda)(?:\s|$))'
scope: "tool:bash"
interruptMode: always
---

Use uv instead of `pip install`, `python -m pip install`, `python -m venv`, `virtualenv`, `poetry`, `pipenv`, or `conda`:

- Project dependency: `uv add <pkg>`, then `uv run <cmd>`.
- Throwaway script: declare dependencies inline (`# /// script` metadata) and run it with `uv run script.py`, or use `uv run --with <pkg> python ...`.
- CLI tool: `uvx <tool>`.
- Existing virtualenv that uv does not manage: `uv pip install <pkg>`.

Running Python, `pytest`, `ruff`, or `mypy` directly is allowed; prefer `uv run` or `uvx`.
