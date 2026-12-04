#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise the sibling rust-no-single-use-const.md rule via omp's native matcher.

Runs every case against the source file in isolation, then again through real
discovery if the rule is installed (~/.omp/agent/rules after a home-manager switch).
Exits non-zero if any case disagrees with the expected outcome.
"""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("rust-no-single-use-const.md")
NAME = RULE.stem
RS_EDIT = ["--source", "tool", "--tool", "edit", "--path", "src/lib.rs"]
RS_WRITE = ["--source", "tool", "--tool", "write", "--path", "src/model.rs"]
TOP_CONST = r"(?m)^\+?(?:pub\((?:crate|super|self)\)\s+)?const\s+[A-Z][A-Z0-9_]*\s*:"

# (name, expected_trigger, expected_regex or None, flags, text)
CASES = [
    ("top_level_const", True, TOP_CONST, RS_EDIT, "const MAX_RETRIES: u32 = 3;"),
    ("hashline_added_const", True, TOP_CONST, RS_EDIT, "+const MAX_RETRIES: u32 = 3;"),
    ("pub_crate_const_write", True, TOP_CONST, RS_WRITE,
     "use std::io;\n\npub(crate) const BUF_SIZE: usize = 4096;\n"),
    ("pub_super_const", True, TOP_CONST, RS_EDIT, "pub(super) const LIMIT: usize = 8;"),
    ("fn_local_const", False, None, RS_EDIT,
     "fn retry() {\n    const MAX_RETRIES: u32 = 3;\n}"),
    ("hashline_fn_local_const", False, None, RS_EDIT, "+    const N: u32 = 1;"),
    ("associated_const", False, None, RS_EDIT, "impl Foo {\n    const N: usize = 2;\n}"),
    ("pub_const", False, None, RS_EDIT, 'pub const VERSION: &str = "1";'),
    ("const_fn", False, None, RS_EDIT, "const fn size() -> usize { 4 }"),
    ("const_generic", False, None, RS_EDIT, "struct Buf<const N: usize>([u8; N]);"),
    ("const_underscore_assert", False, None, RS_EDIT, "const _: () = assert!(true);"),
    ("wrong_extension_ts", False, None,
     ["--source", "tool", "--tool", "edit", "--path", "src/lib.ts"],
     "const MAX_RETRIES: number = 3;"),
    ("wrong_tool_bash", False, None, ["--source", "tool", "--tool", "bash"],
     "rg 'const MAX_RETRIES:' src"),
    ("prose_text", False, None, ["--source", "text"], "const MAX_RETRIES: u32 = 3;"),
]


def run(flags: list[str], text: str, isolated: bool) -> dict:
    cmd = ["omp", "ttsr", "test", "--json", *(["--rule", str(RULE)] if isolated else []), *flags, text]
    out = subprocess.run(cmd, capture_output=True, text=True)
    return json.loads(out.stdout)


def rule_is_discovered() -> bool:
    out = subprocess.run(["omp", "ttsr", "list", "--json"], capture_output=True, text=True)
    return NAME in out.stdout


def main() -> int:
    failures = 0
    modes = [(True, "isolated ")]
    if rule_is_discovered():
        modes.append((False, "discovery"))
    else:
        print(f"[discovery] skipped: {NAME} not installed yet (home-manager switch pending)")
    for isolated, mode in modes:
        for name, expected, pattern, flags, text in CASES:
            result = run(flags, text, isolated)
            hit = next((t for t in result.get("triggered", []) if t.get("name") == NAME), None)
            ok = (hit is not None) == expected
            if ok and pattern is not None:
                ok = pattern in hit.get("matched", {}).get("regex", [])
            status = "ok  " if ok else "FAIL"
            failures += not ok
            print(f"[{mode}] {status} {name:30} triggered={hit is not None} expected={expected}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
