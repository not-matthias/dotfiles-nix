#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise fan control change detection through omp's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-unrequested-fan-changes.md")
NAME = RULE.stem

# Index of the condition that must match, or None when the rule must stay silent.
COMMAND = 0
NIX = 1

CASES = [
    ("use", COMMAND, "bash", None, "fw-fanctrl use perf 2>&1"),
    ("use_json_arguments", COMMAND, "bash", None, '{"command":"fw-fanctrl use perf"}'),
    ("escaped_newline", COMMAND, "bash", None, '{"command":"uptime\\nfw-fanctrl reset"}'),
    ("sudo_path", COMMAND, "bash", None, "sudo /run/current-system/sw/bin/fw-fanctrl use quiet"),
    ("option_first", COMMAND, "bash", None, "fw-fanctrl --output-format JSON use perf"),
    ("chained", COMMAND, "bash", None, "uptime; timeout 5 fw-fanctrl reset"),
    ("loop", COMMAND, "bash", None, "for s in quiet perf; do fw-fanctrl use $s; done"),
    ("newline_pause", COMMAND, "bash", None, "uptime\nfw-fanctrl pause"),
    ("ssh", COMMAND, "bash", None, "ssh pc 'fw-fanctrl use silent'"),
    ("ectool", COMMAND, "bash", None, "sudo ectool fanduty 80"),
    ("service_restart", COMMAND, "bash", None, "sudo systemctl restart fw-fanctrl"),
    ("pkill", COMMAND, "bash", None, "sudo pkill -f fw-fanctrl"),
    ("nix_block", NIX, "edit", "hosts/pc/default.nix", "fw-fanctrl = {"),
    ("nix_option", NIX, "edit", "hosts/pc/default.nix", "hardware.fw-fanctrl.enable = false;"),
    ("nix_strategy", NIX, "edit", "hosts/pc/default.nix", 'defaultStrategy = "perf";'),
    ("nix_curve", NIX, "write", "modules/fan.nix", "speedCurve = ["),
    ("print", None, "bash", None, "fw-fanctrl print all"),
    ("print_json", None, "bash", None, "fw-fanctrl --output-format JSON print all"),
    ("service_status", None, "bash", None, "systemctl status fw-fanctrl --no-pager"),
    ("service_log", None, "bash", None, "journalctl -u fw-fanctrl -n 40"),
    ("ectool_read", None, "bash", None, "sudo ectool pwmgetfanrpm"),
    ("search", None, "bash", None, "rg 'ectool fanduty|fw-fanctrl use' ~/.local/share/omp/sessions"),
    ("search_timeout", None, "bash", None, 'timeout 20 atuin search "fw-fanctrl use perf"'),
    ("nix_eval", None, "bash", None, "nix eval .#nixosConfigurations.pc.config.hardware.fw-fanctrl.schedule"),
    ("other_nix", None, "edit", "hosts/pc/default.nix", "bluetooth.enable = true;"),
    ("other_file", None, "edit", "notes.md", "fw-fanctrl = {"),
]


def main() -> int:
    failures = 0
    for name, expected, tool, path, text in CASES:
        result = subprocess.run(
            [
                "omp",
                "ttsr",
                "test",
                "--rule",
                str(RULE),
                "--json",
                "--source",
                "tool",
                "--tool",
                tool,
                *(["--path", path] if path else []),
                text,
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        data = json.loads(result.stdout)
        hit = next(
            (item for item in data.get("triggered", []) if item.get("name") == NAME),
            None,
        )
        ok = (hit is not None) == (expected is not None)
        if ok and hit:
            ok = hit["matched"]["regex"] == [hit["defined"]["regex"][expected]]
        failures += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: triggered={hit is not None}")
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
