#!/usr/bin/env python3
"""Audit a git diff for changes a minimal diff would not contain.

Findings are grouped by rule ID (see ../SKILL.md). `fix` findings are mechanical;
`review` findings need a keep/remove decision. Exit 1 when any `fix` finding
exists (any finding with --strict), 2 on usage errors.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict
from dataclasses import asdict, dataclass, field

RULES = {
    "MD01": ("fix", "whitespace or line-wrap only hunk"),
    "MD02": ("review", "code moved or file renamed without change"),
    "MD03": ("review", "identifier renamed"),
    "MD04": ("fix", "pre-existing comment, doc, description or version pin edited"),
    "MD05": ("review", "lockfile, snapshot or generated file changed"),
    "MD06": ("review", "diff exceeds size budget"),
    "MD07": ("review", "new file"),
    "MD10": ("review", "added comment"),
    "MD11": ("review", "comment narrates the change"),
    "MD12": ("fix", "placeholder or chat artifact"),
    "MD13": ("fix", "TODO/FIXME/stub marker"),
    "MD14": ("review", "commented-out code"),
    "MD15": ("review", "README/CHANGELOG/AGENTS.md addition"),
    "MD16": ("review", "hype word or emoji"),
    "MD20": ("review", "new symbol, flag or option"),
    "MD21": ("review", "new symbol with one use or none"),
    "MD22": ("fix", "debugger residue"),
    "MD23": ("review", "debug-style print"),
    "MD24": ("review", "swallowed error"),
    "MD25": ("review", "lint or type suppression"),
    "MD26": ("review", "dependency added"),
    "MD27": ("review", "definition left unused by the change"),
    "MD30": ("review", "new test case"),
    "MD31": ("fix", "new test file"),
    "MD32": ("review", "test skipped, focused, or assertions/cases removed"),
}

HASH_EXT = {
    "py", "sh", "bash", "zsh", "fish", "nix", "toml", "yaml", "yml", "rb", "pl", "r",
    "jl", "ps1", "cmake", "conf", "ini", "mk", "tf", "nu", "makefile", "dockerfile",
    "justfile", "gnumakefile", "envrc", "gitignore",
}
SLASH_EXT = {
    "rs", "ts", "tsx", "js", "jsx", "mjs", "cjs", "go", "c", "h", "cc", "cpp", "cxx",
    "hpp", "java", "kt", "kts", "scala", "swift", "cs", "zig", "dart", "proto", "jsonc",
    "css", "scss", "less", "php", "groovy", "gradle", "sol", "glsl", "wgsl", "odin",
}
DASH_EXT = {"lua", "luau", "sql", "hs", "elm"}
MARKUP_EXT = {"md", "mdx", "html", "htm", "xml", "svg", "vue", "svelte"}
PROSE_EXT = {"md", "mdx", "rst", "txt", "adoc"}
INDENT_EXT = {"py", "yaml", "yml", "hs", "nim", "makefile", "mk", "gnumakefile"}

LOCK_TO_MANIFEST = {
    "Cargo.lock": {"Cargo.toml"},
    "package-lock.json": {"package.json"},
    "pnpm-lock.yaml": {"package.json", "pnpm-workspace.yaml"},
    "yarn.lock": {"package.json"},
    "bun.lock": {"package.json"},
    "bun.lockb": {"package.json"},
    "flake.lock": {"flake.nix"},
    "uv.lock": {"pyproject.toml"},
    "poetry.lock": {"pyproject.toml"},
    "go.sum": {"go.mod"},
    "Gemfile.lock": {"Gemfile"},
    "composer.lock": {"composer.json"},
}
DEPENDENCY_LINE = {
    "Cargo.toml": re.compile(r'^\s*(?!(version|edition|rust-version|name)\b)[\w-]+\s*=\s*(\{|"[\^~=<>]?\d)'),
    "package.json": re.compile(r'^\s*"[@\w./-]+"\s*:\s*"([\^~]?\d|workspace:|npm:|github:|file:)'),
    "pyproject.toml": re.compile(r'^\s*"[\w.-]+\s*(\[[\w,]+\])?\s*([<>=~!]|")'),
    "go.mod": re.compile(r"^\s*(require\s+)?[\w.-]+\.[\w./-]+\s+v\d"),
    "flake.nix": re.compile(r'\burl\s*=\s*"'),
    "Gemfile": re.compile(r"^\s*gem\s"),
    "composer.json": re.compile(r'^\s*"[\w-]+/[\w.-]+"\s*:'),
}

TEST_PATH = re.compile(
    r"(^|/)(tests?|__tests__|spec|testdata)/|(^|/)test_[^/]*\.py$|_test\.(py|go|rs|exs?)$"
    r"|\.(test|spec)\.[cm]?[jt]sx?$|_spec\.rb$|(^|/)Test[^/]*\.java$|Tests?\.(java|kt|cs|swift)$"
)
SNAPSHOT_OR_GENERATED = re.compile(
    r"\.snap(\.new)?$|__snapshots__/|(^|/)(dist|vendor|node_modules|generated|__generated__)/"
    r"|\.min\.(js|css)$|\.generated\.|_pb2\.py$|\.pb\.go$"
)
PROTECTED_DOC = re.compile(r"(^|/)(README|CHANGELOG|CHANGES|HISTORY|CONTRIBUTING|AGENTS|CLAUDE|GEMINI)(\.\w+)?$", re.I)

PIN_OR_DESCRIPTION = re.compile(
    r"""(?i)(\b(version|rev|tag|ref|hash|sha256|sha|commit|description)\b["']?\s*[=:]|\buses:\s*\S+@\S+|["'@=]v?\d+\.\d+\.\d+)"""
)
NARRATION = re.compile(
    r"(?i)\b(no longer|previously|used to|originally|as requested|per (the )?(review|request|user)"
    r"|this (pr|change|commit|patch)|changed (to|from)|updated to|(was|were) (removed|added|changed|renamed)"
    r"|now (uses|returns|supports|handles|calls|accepts)|new (approach|implementation|version|logic)"
    r"|instead of the old|fix(es|ed)? for)\b"
)
PLACEHOLDER = re.compile(
    r"(?i)(^\.\.\.$|^\.\.\.\s*(rest|remaining|existing|other|same|previous)\b"
    r"|\b(rest|remainder) of (the )?(code|file|function|implementation)\b|\bexisting code\b"
    r"|\b(code|logic|implementation) (goes )?here\b|\bsame as (before|above)\b"
    r"|\b(rest|everything else|remaining (code|cases))\b.*\bunchanged\b"
    r"|^(certainly|sure|of course|here'?s|here is|i'?ve|i have|as an ai|let me)\b)"
)
STUB_MARKER = re.compile(r"\b(TODO|FIXME|XXX|HACK|TBD)\b|\btodo!\(|\bunimplemented!\(")
CODE_LIKE = re.compile(
    r"[;{}]\s*$|^(let|const|var)\s+\w+\s*=|^(fn|def|func|function|class|struct|impl)\s+\w+"
    r"|^import\s+[\w.{*]|^from\s+[\w.]+\s+import\b|^use\s+[\w:]+(::|;)"
    r"|^(if|while)\s*\(.*\)\s*\{?$|^(if|elif|while)\s+\S.*:$|^for\s+\w+(,\s*\w+)*\s+in\s+\S.*:$"
    r"|^(else|try|finally):$|^except\b.*:$|^return\b.*;$"
    r"|^[\w.\[\]\"']+\s*(=|\+=|-=|:=)\s*\S|^[\w.:]+\(.*\)[;?]*$"
)
HYPE = re.compile(
    r"(?i)\b(robust|comprehensive|seamless(ly)?|elegant(ly)?|powerful|enhanced|cutting[- ]edge"
    r"|state[- ]of[- ]the[- ]art|blazing(ly)?[- ]fast|production[- ]ready|world[- ]class"
    r"|best[- ]in[- ]class|leverag(e|es|ing)|utiliz(e|es|ing)|delve)\b|[\U0001F300-\U0001FAFF\u2600-\u27BF]"
)
DEBUGGER = re.compile(
    r"\bdbg!\(|\bdebugger\s*;?\s*$|\bbreakpoint\(\)|\bi?pdb\.set_trace\(|^\s*import\s+i?pdb\b"
    r"|\bconsole\.(debug|trace)\(|^\s*set\s+-x\b"
)
DEBUG_PRINT = re.compile(
    r"\b(print|console\.log|fmt\.Println)\(\s*\w+\s*\)|\bprintln!\(\s*\"\{:#?\?\}\""
    r"|\b(print|console\.log|println!|eprintln!|fmt\.Printf?)\(\s*f?[\"'`](DEBUG|debug|>>>|---|here|XXX|TEMP)"
)
SWALLOW = re.compile(
    r"catch\s*(\([^)]*\))?\s*\{\s*\}|except\b[^:]*:\s*(pass|\.\.\.)\s*$"
    r"|\.catch\(\s*\(?\w*\)?\s*=>\s*(\{\s*\}|null|undefined)\s*\)|\|\|\s*true\b"
    r"|\blet\s+_\s*=|\.ok\(\);|\bunwrap_or_default\(\)|\b_\s*=\s*err\b|2>\s*/dev/null"
)
EXCEPT_OPEN = re.compile(r"^\s*except\b[^:]*:\s*$")
SUPPRESSION = re.compile(
    r"\bas\s+any\b|:\s*any\b|@ts-(ignore|expect-error|nocheck)|eslint-disable|#\s*type:\s*ignore"
    r"|#\s*noqa|#!?\[(allow|expect)\(|//\s*nolint|shellcheck\s+disable|@SuppressWarnings"
    r"|pylint:\s*disable|pragma:\s*no\s*cover"
)
DEFINITION = re.compile(
    r"^\s*(?:export\s+)?(?:default\s+)?(?:pub(?:\([\w:]+\))?\s+)?(?:async\s+)?(?:unsafe\s+)?"
    r"(?:def|fn|func|function|class|struct|enum|trait|interface|type)\s+(?:\([^)]*\)\s*)?([A-Za-z_]\w*)"
    r"|^\s*(?:export\s+)?(?:pub(?:\([\w:]+\))?\s+)?(?:const|static)\s+([A-Z][A-Z0-9_]+)\b"
    r"|^\s*(?:export\s+)?const\s+([A-Za-z_]\w*)\s*=\s*(?:async\s*)?(?:\([^)]*\)|\w+)\s*=>"
    r"|^([A-Z][A-Z0-9_]+)\s*(?::[^=]*)?=[^=]"
)
NEW_FLAG = re.compile(
    r"add_argument\(\s*[\"']--?([\w-]+)|\.option\(\s*[\"'](?:-\w,\s*)?--([\w-]+)"
    r"|\bflag\.\w+\(\s*\"([\w-]+)\"|([\w.-]+)\s*=\s*(?:lib\.)?mk(?:Enable|Package)?Option\b"
    r"|#\[(?:arg|clap)\(.*\blong\b"
)
IGNORED_SYMBOLS = {
    "main", "new", "default", "fmt", "from", "drop", "clone", "eq", "hash", "setUp", "tearDown",
    "constructor", "render", "init", "Self", "T",
}
CALL = re.compile(r"\b([A-Za-z_]\w{2,})\s*\(")
NOT_CALLS = {
    "if", "for", "while", "switch", "return", "print", "len", "str", "int", "catch", "function",
    "match", "new", "await", "typeof", "sizeof", "assert", "super", "self", "this", "Some", "Ok",
    "Err", "format", "println", "eprintln", "vec", "isinstance", "range", "list", "dict", "set",
    "tuple", "map", "filter", "require", "import", "def", "elif", "and", "not", "lambda", "with",
    "except", "async", "func", "panic", "unwrap", "expect", "Box", "Vec", "String", "Arc", "Rc",
}
TEST_CASE = re.compile(
    r"^\s*(#\[(\w+::)?(test|test_case|rstest)\b|@Test\b|(async\s+)?def test_\w*|func Test\w+"
    r"|(it|test)(\.each\([^)]*\))?\s*\(\s*['\"`])"
)
TEST_DISABLE = re.compile(
    r"\.(skip|only)\(|\bx(it|describe|test)\(|@pytest\.mark\.(skip|xfail)|#\[ignore\]|\bt\.Skip\("
    r"|@Disabled|@Ignore\b|\bpytest\.skip\("
)
ASSERTION = re.compile(r"\bassert|\bexpect\(|\.should\b|\bt\.(Error|Fatal)f?\(|\bself\.assert")


@dataclass
class Hunk:
    removed: list[tuple[int, str]] = field(default_factory=list)
    added: list[tuple[int, str]] = field(default_factory=list)


@dataclass
class FileDiff:
    path: str
    old_path: str
    status: str = "modified"  # added, deleted, modified, renamed
    binary: bool = False
    hunks: list[Hunk] = field(default_factory=list)


@dataclass
class Finding:
    rule: str
    path: str
    line: int
    text: str


def git(root: str, *args: str, check: bool = True) -> str:
    r = subprocess.run(
        ["git", "-c", "core.quotePath=false", *args],
        cwd=root, capture_output=True, text=True, errors="replace",
    )
    if check and r.returncode != 0:
        sys.exit(f"diff_audit: git {' '.join(args)} failed: {r.stderr.strip()}")
    return r.stdout


def resolve_base(root: str, ref: str | None) -> tuple[str, str]:
    if ref:
        candidates = [ref]
    else:
        origin_head = git(root, "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD", check=False).strip()
        candidates = [c for c in (origin_head, "origin/main", "origin/master", "main", "master") if c]
    for c in candidates:
        if git(root, "rev-parse", "-q", "--verify", f"{c}^{{commit}}", check=False).strip():
            merge_base = git(root, "merge-base", "HEAD", c, check=False).strip()
            if merge_base:
                return c, merge_base
    if ref:
        sys.exit(f"diff_audit: no merge base between HEAD and {ref}")
    return "HEAD", git(root, "rev-parse", "HEAD").strip()


def parse_diff(text: str) -> list[FileDiff]:
    files: list[FileDiff] = []
    cur: FileDiff | None = None
    old_no = new_no = 0
    for raw in text.splitlines():
        if raw.startswith("diff --git "):
            m = re.match(r"diff --git a/(.*) b/(.*)$", raw)
            cur = FileDiff(path=m.group(2), old_path=m.group(1)) if m else FileDiff(path="?", old_path="?")
            files.append(cur)
        elif cur is None:
            continue
        elif raw.startswith("@@"):
            m = re.match(r"@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@", raw)
            old_no, new_no = int(m.group(1)), int(m.group(2))
            cur.hunks.append(Hunk())
        elif cur.hunks:
            if raw.startswith("-"):
                cur.hunks[-1].removed.append((old_no, raw[1:]))
                old_no += 1
            elif raw.startswith("+"):
                cur.hunks[-1].added.append((new_no, raw[1:]))
                new_no += 1
        elif raw.startswith("new file mode"):
            cur.status = "added"
        elif raw.startswith("deleted file mode"):
            cur.status = "deleted"
        elif raw.startswith("rename from "):
            cur.old_path, cur.status = raw[len("rename from "):], "renamed"
        elif raw.startswith("rename to "):
            cur.path = raw[len("rename to "):]
        elif raw.startswith("--- a/"):
            cur.old_path = raw[len("--- a/"):]
        elif raw.startswith("+++ b/"):
            cur.path = raw[len("+++ b/"):]
        elif raw.startswith("Binary files"):
            cur.binary = True
    return files


def untracked_files(root: str, pathspecs: list[str]) -> list[FileDiff]:
    out = git(root, "ls-files", "--others", "--exclude-standard", "-z", "--", *pathspecs)
    files = []
    for path in filter(None, out.split("\0")):
        full = os.path.join(root, path)
        if not os.path.isfile(full) or os.path.getsize(full) > 1_000_000:
            continue
        with open(full, "rb") as fh:
            data = fh.read()
        f = FileDiff(path=path, old_path=path, status="added")
        if b"\0" in data:
            f.binary = True
        else:
            lines = data.decode("utf-8", errors="replace").splitlines()
            f.hunks.append(Hunk(added=list(enumerate(lines, start=1))))
        files.append(f)
    return files


def ext_of(path: str) -> str:
    base = os.path.basename(path).lower().lstrip(".")
    return base.rsplit(".", 1)[1] if "." in base else base


def comment_style(path: str) -> str | None:
    ext = ext_of(path)
    if ext in HASH_EXT:
        return "#"
    if ext in SLASH_EXT:
        return "//"
    if ext in DASH_EXT:
        return "--"
    if ext in MARKUP_EXT:
        return "<!--"
    return None


TRAILING = {
    "#": re.compile(r"\S\s+#\s(.*)$"),
    "//": re.compile(r"\S\s+//\s?(.*)$"),
    "--": re.compile(r"\S\s+--\s(.*)$"),
}


def comment(line: str, style: str | None, is_python: bool) -> tuple[str, str] | None:
    """Return (kind, body) when the line holds a comment; kind is line, doc or trailing."""
    s = line.strip()
    if not s or style is None:
        return None
    if style == "//":
        if s.startswith(("///", "//!")):
            return "doc", s[3:].strip()
        if s.startswith("//"):
            return "line", s[2:].strip()
        if s.startswith("/**"):
            return "doc", s[3:].strip(" */")
        if s.startswith("/*"):
            return "line", s[2:].strip(" */")
        if s == "*" or s.startswith(("* ", "*/")):
            return "line", s.strip("*/ ")
    elif style == "#":
        if s.startswith("#") and not s.startswith(("#!", "#[", "# -*-")):
            return "line", s.lstrip("#").strip()
        if is_python and s.startswith(('"""', "'''", 'r"""')):
            return "doc", s.strip("\"'r ")
    elif style == "--":
        if s.startswith("--"):
            return "line", s.lstrip("-[").strip()
    elif style == "<!--":
        if s.startswith("<!--"):
            return "line", s[4:].replace("-->", "").strip()
        return None
    m = TRAILING[style].search(line)
    if m:
        before = line[: m.start(1)]
        if before.count('"') % 2 == 0 and before.count("`") % 2 == 0:
            return "trailing", m.group(1).strip()
    return None


def squash(lines: list[str], keep_indent: bool) -> str:
    if keep_indent:
        return "\n".join(l[: len(l) - len(l.lstrip())] + " ".join(l.split()) for l in lines if l.strip())
    return "".join("".join(l.split()) for l in lines)


TOKEN = re.compile(r"\w+|[^\w\s]")
IDENT = re.compile(r"[A-Za-z_]\w*$")


def rename_pairs(h: Hunk) -> list[tuple[int, set[tuple[str, str]]]]:
    """Line pairs that differ only by identifier substitution, or [] when any pair differs otherwise."""
    if not h.removed or len(h.removed) != len(h.added):
        return []
    pairs = []
    for (_, old), (n, new) in zip(h.removed, h.added):
        a, b = TOKEN.findall(old), TOKEN.findall(new)
        if a == b:
            continue
        if len(a) != len(b):
            return []
        diffs = {(x, y) for x, y in zip(a, b) if x != y}
        if not all(IDENT.match(x) and IDENT.match(y) for x, y in diffs):
            return []
        if len({x for x, _ in diffs}) != len(diffs):
            return []
        pairs.append((n, diffs))
    return pairs


def count_refs(root: str, names: set[str], cached: bool) -> dict[str, int]:
    """Number of distinct lines in the tree that contain each name as a word."""
    if not names:
        return {}
    args = ["grep", "-I", "-n", "-w", "-o", "-F", "--cached" if cached else "--untracked"]
    for n in sorted(names):
        args += ["-e", n]
    hits: dict[str, set[tuple[str, str]]] = defaultdict(set)
    for line in git(root, *args, check=False).splitlines():
        m = re.match(r"^(.*):(\d+):(.*)$", line)
        if m:
            hits[m.group(3)].add((m.group(1), m.group(2)))
    return {n: len(hits[n]) for n in names}


def only_definition(root: str, names: set[str], cached: bool) -> dict[str, tuple[str, int, str]]:
    """For names left on exactly one line, return that line when it defines the name."""
    if not names:
        return {}
    args = ["grep", "-I", "-n", "-w", "-F", "--cached" if cached else "--untracked"]
    for n in sorted(names):
        args += ["-e", n]
    found = {}
    for line in git(root, *args, check=False).splitlines():
        m = re.match(r"^(.*?):(\d+):(.*)$", line)
        if not m:
            continue
        d = DEFINITION.match(m.group(3))
        name = d and next(g for g in d.groups() if g)
        if name in names:
            found[name] = (m.group(1), int(m.group(2)), m.group(3))
    return found


def is_lock(path: str) -> bool:
    return os.path.basename(path) in LOCK_TO_MANIFEST


def analyze(files: list[FileDiff], root: str, cached: bool, max_lines: int, max_files: int):
    out: list[Finding] = []
    def add(rule: str, path: str, line: int, text: str) -> None:
        out.append(Finding(rule, path, line, text))

    changed_basenames = {os.path.basename(f.path) for f in files}
    budget_lines = 0
    removed_pool: Counter[str] = Counter()
    removed_src: dict[str, set[str]] = defaultdict(set)
    renames: Counter[tuple[str, str]] = Counter()
    rename_first: dict[tuple[str, str], tuple[str, int]] = {}
    new_symbols: dict[str, tuple[str, int, str]] = {}
    removed_calls: set[str] = set()
    removed_defs: set[str] = set()
    whitespace_hunks: set[int] = set()

    def norm_move(s: str) -> str | None:
        s = " ".join(s.split())
        return s if len(s) >= 12 and re.search(r"[A-Za-z0-9]", s) else None

    for f in files:
        path, ext = f.path, ext_of(f.path)
        style = comment_style(path)
        is_test = bool(TEST_PATH.search(path))
        generated = bool(SNAPSHOT_OR_GENERATED.search(path))
        protected = bool(PROTECTED_DOC.search(path))
        code = style is not None and style != "<!--" and ext not in PROSE_EXT

        if is_lock(path):
            if not LOCK_TO_MANIFEST[os.path.basename(path)] & changed_basenames:
                add("MD05", path, 0, "lockfile changed without its manifest")
            continue
        if generated:
            add("MD05", path, 0, f"{f.status} snapshot or generated file")
            continue
        budget_lines += sum(len(h.added) + len(h.removed) for h in f.hunks)

        if f.binary:
            add("MD07" if f.status == "added" else "MD05", path, 0, f"binary file {f.status}")
            continue
        if f.status == "renamed" and not f.hunks:
            add("MD02", path, 0, f"renamed from {f.old_path}")
        if f.status == "added":
            add("MD31" if is_test else "MD07", path, 0, "new test file" if is_test else "new file")
        if f.status == "deleted":
            if protected:
                add("MD04", path, 0, "protected doc deleted")
            if is_test:
                add("MD32", path, 0, "test file deleted")

        manifest_rule = DEPENDENCY_LINE.get(os.path.basename(path))
        asserts_removed = asserts_added = cases_removed = cases_added = 0

        for h in f.hunks:
            if f.status == "modified" and h.removed:
                if squash([t for _, t in h.removed], ext in INDENT_EXT) == squash([t for _, t in h.added], ext in INDENT_EXT):
                    add("MD01", path, (h.added or h.removed)[0][0], (h.added or h.removed)[0][1])
                    whitespace_hunks.add(id(h))
                    continue
            elif f.status == "modified" and not "".join(t for _, t in h.added).strip():
                add("MD01", path, h.added[0][0], "blank lines only")
                whitespace_hunks.add(id(h))
                continue

            for n, diffs in rename_pairs(h):
                for d in diffs:
                    renames[d] += 1
                    rename_first.setdefault(d, (path, n))

            # Pre-existing lines this change edits or deletes.
            if h.removed and f.status != "deleted":
                removed_comments = [comment(t, style, ext == "py") for _, t in h.removed]
                if protected:
                    add("MD04", path, h.removed[0][0], h.removed[0][1])
                elif any(removed_comments) and all(c or not t.strip() for c, (_, t) in zip(removed_comments, h.removed)):
                    add("MD04", path, h.removed[0][0], h.removed[0][1])
                else:
                    for n, t in h.removed:
                        if PIN_OR_DESCRIPTION.search(t):
                            add("MD04", path, n, t)
            for n, t in h.removed:
                k = norm_move(t)
                if k:
                    removed_pool[k] += 1
                    removed_src[k].add(f.old_path)
                if code:
                    d = DEFINITION.match(t)
                    if d:
                        removed_defs.add(next(g for g in d.groups() if g))
                    else:
                        removed_calls.update(m for m in CALL.findall(t) if m not in NOT_CALLS)
                if is_test:
                    asserts_removed += bool(ASSERTION.search(t))
                    cases_removed += bool(TEST_CASE.search(t))

            if protected and h.added and not h.removed:
                add("MD15", path, h.added[0][0], h.added[0][1])

            comment_run: tuple[int, str] | None = None
            run_len = 0
            prev = ""
            for n, t in h.added:
                if STUB_MARKER.search(t):
                    add("MD13", path, n, t)
                if SUPPRESSION.search(t) and code:
                    add("MD25", path, n, t)
                if ext in PROSE_EXT and HYPE.search(t):
                    add("MD16", path, n, t)
                c = comment(t, style, ext == "py") if code else None
                if c:
                    kind, body = c
                    if comment_run is None:
                        comment_run, run_len = (n, t), 0
                    run_len += 1
                    if NARRATION.search(body):
                        add("MD11", path, n, t)
                    if PLACEHOLDER.search(body):
                        add("MD12", path, n, t)
                    if kind == "line" and CODE_LIKE.search(body):
                        add("MD14", path, n, t)
                    if HYPE.search(body):
                        add("MD16", path, n, t)
                    if kind == "trailing":
                        add("MD10", path, n, t)
                        comment_run = None
                    prev = t
                    continue
                if comment_run:
                    extra = f"  (+{run_len - 1} lines)" if run_len > 1 else ""
                    add("MD10", path, comment_run[0], comment_run[1].strip() + extra)
                    comment_run = None
                if not code:
                    continue
                if DEBUGGER.search(t):
                    add("MD22", path, n, t)
                if DEBUG_PRINT.search(t):
                    add("MD23", path, n, t)
                if SWALLOW.search(t) or (EXCEPT_OPEN.match(prev) and t.strip() in ("pass", "...")):
                    add("MD24", path, n, t)
                if is_test or TEST_CASE.search(t):
                    if TEST_CASE.search(t):
                        cases_added += 1
                        if f.status != "added":
                            add("MD30", path, n, t)
                    if TEST_DISABLE.search(t):
                        add("MD32", path, n, t)
                    asserts_added += bool(ASSERTION.search(t))
                if manifest_rule and manifest_rule.search(t):
                    add("MD26", path, n, t)
                flag = NEW_FLAG.search(t)
                if flag:
                    add("MD20", path, n, f"new flag/option: {t.strip()}")
                elif not is_test:
                    d = DEFINITION.match(t)
                    name = d and next(g for g in d.groups() if g)
                    if name and name not in IGNORED_SYMBOLS and not name.startswith(("test", "_")):
                        new_symbols.setdefault(name, (path, n, t))
                prev = t
            if comment_run:
                extra = f"  (+{run_len - 1} lines)" if run_len > 1 else ""
                add("MD10", path, comment_run[0], comment_run[1].strip() + extra)

        if is_test and f.status == "modified":
            if asserts_removed > asserts_added:
                add("MD32", path, 0, f"{asserts_removed - asserts_added} assertion line(s) removed net")
            if cases_removed > cases_added:
                add("MD32", path, 0, f"{cases_removed - cases_added} test case(s) removed net")

    # Moves: added lines that reappear unchanged from removed lines anywhere in the diff.
    for f in files:
        if is_lock(f.path) or SNAPSHOT_OR_GENERATED.search(f.path):
            continue
        moved, sources = [], set()
        for h in f.hunks:
            if id(h) in whitespace_hunks:
                continue
            for n, t in h.added:
                k = norm_move(t)
                if k and removed_pool[k] > 0:
                    removed_pool[k] -= 1
                    moved.append(n)
                    sources |= removed_src[k]
        if len(moved) >= 3:
            add("MD02", f.path, moved[0], f"{len(moved)} lines moved unchanged from {', '.join(sorted(sources))}")

    for (old, new), count in renames.items():
        path, n = rename_first[(old, new)]
        add("MD03", path, n, f"{old} -> {new} ({count} line(s))")

    new_symbols = {k: v for k, v in new_symbols.items() if k not in removed_defs}
    refs = count_refs(root, set(new_symbols) | removed_calls, cached)
    for name, (path, n, t) in new_symbols.items():
        uses = refs.get(name, 0) - 1
        if uses <= 1:
            add("MD21", path, n, f"{name}: {max(uses, 0)} reference(s) besides the definition")
        else:
            add("MD20", path, n, f"{name}: {uses} references")
    orphans = only_definition(root, {c for c in removed_calls if refs.get(c) == 1 and c not in new_symbols}, cached)
    for name, (path, n, t) in orphans.items():
        add("MD27", path, n, f"{name} is no longer referenced")

    changed = [f for f in files if not is_lock(f.path) and not SNAPSHOT_OR_GENERATED.search(f.path)]
    if budget_lines > max_lines or len(changed) > max_files:
        add("MD06", ".", 0, f"{budget_lines} lines across {len(changed)} files (budget {max_lines} lines / {max_files} files)")
    return out


def main() -> int:
    p = argparse.ArgumentParser(description="Audit a git diff against the minimal-diff rules.")
    p.add_argument("paths", nargs="*", help="limit the audit to these paths")
    p.add_argument("--base", help="base ref; default: merge-base with origin's default branch")
    p.add_argument("--staged", action="store_true", help="audit only the index against HEAD")
    p.add_argument("--no-untracked", action="store_true", help="ignore untracked files")
    p.add_argument("--exclude", action="append", default=[], help="glob to skip (repeatable)")
    p.add_argument("--max-lines", type=int, default=400)
    p.add_argument("--max-files", type=int, default=15)
    p.add_argument("--limit", type=int, default=30, help="findings listed per rule")
    p.add_argument("--json", action="store_true")
    p.add_argument("--strict", action="store_true", help="exit 1 on review findings too")
    args = p.parse_args()

    top = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    if top.returncode != 0:
        print("diff_audit: not inside a git repository", file=sys.stderr)
        return 2
    root = top.stdout.strip()
    pathspecs = [os.path.relpath(os.path.abspath(x), root) for x in args.paths]

    if args.staged:
        base_desc = "HEAD (staged)"
        text = git(root, "diff", "--cached", "--no-color", "--no-ext-diff", "-U0", "-M", "HEAD", "--", *pathspecs)
    else:
        ref, base = resolve_base(root, args.base)
        base_desc = f"{ref} ({base[:10]})"
        text = git(root, "diff", "--no-color", "--no-ext-diff", "-U0", "-M", base, "--", *pathspecs)
    files = parse_diff(text)
    if not args.staged and not args.no_untracked:
        files += untracked_files(root, pathspecs)
    files = [
        f for f in files
        if not any(fnmatch.fnmatch(f.path, g) or fnmatch.fnmatch(os.path.basename(f.path), g) for g in args.exclude)
    ]

    findings = analyze(files, root, args.staged, args.max_lines, args.max_files)
    findings.sort(key=lambda x: (x.rule, x.path, x.line))
    added = sum(len(h.added) for f in files for h in f.hunks)
    removed = sum(len(h.removed) for f in files for h in f.hunks)
    stats = {"base": base_desc, "files": len(files), "added": added, "removed": removed}

    if args.json:
        print(json.dumps({"stats": stats, "rules": RULES, "findings": [asdict(x) for x in findings]}, indent=2))
    else:
        print(f"minimal-diff audit vs {base_desc}: {len(files)} files, +{added} -{removed}")
        by_rule: dict[str, list[Finding]] = defaultdict(list)
        for x in findings:
            by_rule[x.rule].append(x)
        if not by_rule:
            print("no findings")
        for rule, items in by_rule.items():
            tier, title = RULES[rule]
            print(f"\n[{tier}] {rule} {title} ({len(items)})")
            for x in items[: args.limit]:
                text = " ".join(x.text.split())
                print(f"  {x.path}:{x.line}  {text[:120] + '…' if len(text) > 120 else text}")
            if len(items) > args.limit:
                print(f"  … {len(items) - args.limit} more")

    tiers = {RULES[x.rule][0] for x in findings}
    return 1 if "fix" in tiers or (args.strict and findings) else 0


if __name__ == "__main__":
    sys.exit(main())
