#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml"]
# ///
"""Audit first-party agent skills in dotfiles-nix.

  audit.py usage [--days N] [--managed]   reads, sessions and sizes per skill
  audit.py check [SKILL ...]              frontmatter, code fences, links, unused scripts
  audit.py diff [REF] [SKILL ...]         size change and content lost since REF

Exit codes: 0 ok, 1 findings that need a fix, 2 usage error.
"""

import argparse
import csv
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

import yaml

USAGE_CSV = Path.home() / ".omp/skill-usage.csv"
MANAGED = Path.home() / ".omp/agent/managed-skills"
MIN_SAVING = 5.0
VENDORED_DIRS = {"third-party", "worktrunk", "ida-pro"}
SCRIPT_SUFFIXES = {".sh", ".py", ".ts", ".js", ".fish"}
URL = re.compile(r"https?://[^\s)>\]\"'`]+")


def git(*args: str) -> str:
    result = subprocess.run(["git", *args], capture_output=True, text=True)
    if result.returncode:
        sys.exit(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout


def is_vendored(path: Path, siblings: set[str]) -> bool:
    return bool(VENDORED_DIRS & set(path.parts) or {"NOTICE.md", "LICENSE"} & siblings)


def skill_name(directory: Path) -> str:
    return directory.parent.name if directory.name == "skill" else directory.name


def group_skills(paths: list[str]) -> dict[str, list[Path]]:
    """Map each first-party skill name to its files, SKILL.md first."""
    files = [Path(p) for p in paths]
    skills = {}
    for root in (p.parent for p in files if p.name == "SKILL.md"):
        members = [p for p in files if p.is_relative_to(root)]
        if not is_vendored(root, {p.name for p in members if p.parent == root}):
            skills[skill_name(root)] = sorted(members, key=lambda p: (p.name != "SKILL.md", p))
    return skills


def current_skills() -> dict[str, list[Path]]:
    listed = git("ls-files", "-z", "-co", "--exclude-standard").split("\0")
    return group_skills([p for p in listed if p and Path(p).exists()])


def select(skills: dict, names: list[str]) -> dict:
    unknown = sorted(set(names) - skills.keys())
    if unknown:
        print(f"unknown or vendored skill: {', '.join(unknown)}", file=sys.stderr)
        sys.exit(2)
    return {n: skills[n] for n in names or sorted(skills)}


def split_fences(text: str) -> tuple[str, list[str], bool]:
    """Return prose, code lines, and whether a code fence stays open."""
    prose, code, fence = [], [], None
    for line in text.splitlines():
        match = re.match(r"\s*(`{3,}|~{3,})(.*)", line)
        if match and fence is None:
            fence = match[1]
        elif match and match[1].startswith(fence) and not match[2].strip():
            fence = None
        elif fence is not None:
            code.append(line.strip())
        else:
            prose.append(line)
    return "\n".join(prose), code, fence is not None


def frontmatter(text: str) -> dict:
    match = re.match(r"---\n(.*?)\n---(?:\n|$)", text, re.S)
    if not match:
        raise ValueError("missing frontmatter")
    data = yaml.safe_load(match[1])
    if not isinstance(data, dict):
        raise ValueError("frontmatter is not a mapping")
    return data


def usage(args: argparse.Namespace) -> int:
    with USAGE_CSV.open(newline="") as handle:
        rows = list(csv.DictReader(handle))
    if not rows:
        sys.exit(f"no rows in {USAGE_CSV}")
    cutoff = (datetime.now(timezone.utc) - timedelta(days=args.days)).isoformat()
    reads, recent, sessions = Counter(), Counter(), defaultdict(set)
    for row in rows:
        reads[row["skill"]] += 1
        sessions[row["skill"]].add(row["session"])
        recent[row["skill"]] += row["timestamp"] >= cutoff

    if args.managed:
        skills = {
            p.parent.name: [f for f in p.parent.rglob("*") if f.is_file()]
            for p in MANAGED.glob("*/SKILL.md")
        }
        for name, files in skills.items():
            files.sort(key=lambda p: p != MANAGED / name / "SKILL.md")
    else:
        skills = current_skills()

    stamps = [row["timestamp"][:10] for row in rows]
    print(f"{USAGE_CSV}: {len(rows)} reads, {min(stamps)} to {max(stamps)}")
    print(f"{'skill':<48}{'reads':>6}{'sess':>6}{f'{args.days}d':>6}{'body':>8}{'total':>8}{'desc':>6}")
    listing = 0
    for name in sorted(skills, key=lambda n: (-reads[n], n)):
        files = skills[name]
        try:
            description = len(str(frontmatter(files[0].read_text()).get("description", "")))
        except (ValueError, yaml.YAMLError):
            description = 0
        listing += len(name) + description
        total = sum(f.stat().st_size for f in files)
        print(
            f"{name:<48}{reads[name]:>6}{len(sessions[name]):>6}{recent[name]:>6}"
            f"{files[0].stat().st_size:>8}{total:>8}{description:>6}"
        )
    unread = sum(not reads[n] for n in skills)
    print(f"{len(skills)} skills, {unread} never read, {listing} chars of names and descriptions")
    return 0


def check_skill(files: list[Path]) -> list[str]:
    problems, texts = [], {f: f.read_text() for f in files if f.suffix == ".md"}
    try:
        meta = frontmatter(texts[files[0]])
        for key in ("name", "description"):
            if not isinstance(meta.get(key), str) or not meta[key].strip():
                problems.append(f"{files[0]}: missing {key}")
        if meta.get("name") != skill_name(files[0].parent):
            problems.append(f"{files[0]}: name {meta.get('name')!r} does not match its directory")
    except (ValueError, yaml.YAMLError) as error:
        problems.append(f"{files[0]}: {' '.join(str(error).split())}")

    for path, text in texts.items():
        prose, _, is_open = split_fences(text)
        if is_open:
            problems.append(f"{path}: unclosed code fence")
        for target in re.findall(r"\]\(([^)\s]+)\)", re.sub(r"`[^`\n]*`", "", prose)):
            relative = target.split("#")[0]
            if relative and "://" not in target and not target.startswith("mailto:"):
                if not (path.parent / relative).exists():
                    problems.append(f"{path}: broken link {target}")

    docs = "\n".join(texts.values())
    root = files[0].parent
    for path in files:
        if path.suffix in SCRIPT_SUFFIXES and path.parent in (root, root / "scripts"):
            if path.name not in docs:
                problems.append(f"{path}: script never mentioned in the skill")
    return problems


def check(args: argparse.Namespace) -> int:
    skills = select(current_skills(), args.skills)
    problems = [p for files in skills.values() for p in check_skill(files)]
    print("\n".join(problems) or f"{len(skills)} skills ok")
    return bool(problems)


def comments(text: str) -> set[str]:
    blocks = re.findall(r"<!--.*?-->", text, re.S)
    return {line.strip() for block in blocks for line in block.splitlines() if line.strip()}


def literals(text: str) -> set[str]:
    prose, code, _ = split_fences(re.sub(r"<!--.*?-->", "", text, flags=re.S))
    inline = re.findall(r"`([^`\n]+)`", prose)
    return {item for item in [*inline, *code] if len(item) > 3}


def diff(args: argparse.Namespace) -> int:
    names, ref = args.skills, args.ref
    current = current_skills()
    if ref in current:
        names, ref = [ref, *names], "HEAD"
    listed = git("ls-tree", "-r", "-z", "--name-only", ref).split("\0")
    before = group_skills([p for p in listed if p])
    failed = False
    for name, files in select(before | current, names).items():
        if name not in before or name not in current:
            print(f"{name}: {'added' if name in current else 'removed'}")
            continue
        old = {p: git("show", f"{ref}:{p}") for p in before[name] if p.suffix == ".md"}
        new = {p: p.read_text() for p in files if p.suffix == ".md"}
        if old == new:
            continue
        old_body, new_body = old[before[name][0]], new[files[0]]
        old_size, new_size = len(old_body.encode()), len(new_body.encode())
        saving = (1 - new_size / old_size) * 100
        verdict = "" if saving >= MIN_SAVING else f", under {MIN_SAVING:g}%"
        print(f"{name}: {old_size} -> {new_size} bytes ({saving:.1f}% saved{verdict})")

        try:
            if frontmatter(old_body).get("description") != frontmatter(new_body).get("description"):
                print("  description changed")
        except (ValueError, yaml.YAMLError):
            print("  frontmatter unreadable, run check")

        old_text, new_text = "\n".join(old.values()), "\n".join(new.values())
        lost = {
            "comment": comments(old_text) - comments(new_text),
            "url": {u for url in URL.findall(old_text) if (u := url.rstrip(".,;:")) not in new_text},
            "literal": {item for item in literals(old_text) if item not in new_text},
        }
        failed |= bool(lost["comment"] or lost["url"])
        for kind, items in lost.items():
            for item in sorted(items):
                print(f"  lost {kind}: {item}")
    return failed


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)
    sub = commands.add_parser("usage")
    sub.add_argument("--days", type=int, default=30)
    sub.add_argument("--managed", action="store_true", help="managed skills instead of repo skills")
    sub.set_defaults(run=usage)
    sub = commands.add_parser("check")
    sub.add_argument("skills", nargs="*")
    sub.set_defaults(run=check)
    sub = commands.add_parser("diff")
    sub.add_argument("ref", nargs="?", default="HEAD")
    sub.add_argument("skills", nargs="*")
    sub.set_defaults(run=diff)
    args = parser.parse_args()
    if args.run is not usage or not args.managed:
        os.chdir(git("rev-parse", "--show-toplevel").strip())
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
