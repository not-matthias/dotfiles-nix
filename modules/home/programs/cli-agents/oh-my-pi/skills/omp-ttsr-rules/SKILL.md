---
name: omp-ttsr-rules
description: Create and validate Oh My Pi TTSR rules. Use when asked to add a stream rule, prevent a recurring agent mistake, or fix a rule that does not trigger or triggers too broadly.
---

# Omp TTSR Rules

Turn a recognizable mistake into a narrowly scoped trigger + actionable correction. Verify with omp's native matcher; do not implement a second one. Assume documented commands available; do not check omp version.

## Choose the rule

- Identify forbidden output, allowed alternative, and surface where the mistake occurs: prose, thinking, shell command, or introduced source code.
- Before writing the rule, gather a positive example for every proposed condition and realistic allowed near-misses.
- TTSR: detectable, occasional mistakes. Always-on instructions: general guidance. Deterministic tool interception: hard execution boundary. TTSR cannot undo completed actions; normally fires only once per session.
- Prefer a distinctive regex for commands or phrases, `astCondition` for structural code patterns with varying formatting or identifiers. Avoid broad keywords and nested ambiguous repetition such as `(.*)+`.
- One concern per rule. Markdown body: state the constraint and a useful alternative; do not repeat the trigger or narrate the originating incident.

## Write the file

Use a unique, descriptive filename: rule name derives from it, not from frontmatter `name`. Native project rules win over same-name native user rules.

- Project rule: `.omp/rules/<name>.md` or `.mdc` at project root.
- Personal rule: active profile's rules directory, normally `~/.omp/agent/rules/` (affected by `PI_CODING_AGENT_DIR`).
- In dotfiles-nix, edit the declarative personal-rule source at `modules/home/programs/cli-agents/oh-my-pi/rules/`, not its Home Manager-managed destination. Test the source file directly before activation.

Minimal regex example, saved as `no-box-leak.md`:

```markdown
---
description: Avoid permanent Box::leak allocations in Rust edits
condition: '\bBox::leak\s*\('
scope:
  - 'tool:edit(*.rs)'
  - 'tool:write(*.rs)'
interruptMode: always
---

Do not introduce `Box::leak`. Keep ownership explicit and choose an owned value
or shared ownership appropriate to the required lifetime.
```

For a structural TypeScript rule, use these fields instead:

```yaml
astCondition: '$VALUE as any'
scope:
  - 'tool:edit(*.ts)'
  - 'tool:write(*.ts)'
```

### Matching contract

- `condition`: JavaScript regex string or list. Leading `(?i)`, `(?m)`, `(?s)` supported. Single-quote in YAML to preserve backslashes; no `/.../` delimiters.
- `astCondition`: ast-grep pattern string or list. Matches source-bearing edit/write content with a recognizable file extension, not prose or unchanged code elsewhere in the file.
- Conditions are alternatives: any regex OR any AST pattern can trigger after scope and path gates pass. A list does not mean AND.
- Use explicit `scope` lists. Tokens include `text`, `thinking`, `tool`, `tool:bash`, `tool:edit(src/**/*.ts)`. An explicit list replaces the default (text plus all tools, excluding thinking).
- `globs`: additional path gate. Without a matching candidate path the rule cannot fire, even if scope allows text or a shell tool. Path matching includes normalized paths and basenames.
- Edit/write regexes see introduced source content; other tools generally expose streamed arguments. Match the actual tool surface, not an imagined whole file or command AST. A shell regex can also match quoted examples inside a command.
- Avoid glob shorthand in `condition`: `condition: '*.rs'` becomes a catch-all condition scoped to Rust edit/write calls. Put path restrictions in `scope` or `globs`.
- `interruptMode: always`: use when the matched action must not proceed. `never` lets the tool finish, then supplies a reminder; `prose-only` and `tool-only` interrupt only their named surfaces. Omitted: inherits global setting.
- Do not combine TTSR triggers with `alwaysApply` to get both behaviors: a registered TTSR rule is excluded from the always-apply bucket.
- Keep secrets out of the body: it is sent to the model on firing and can persist in session history.

## Validate the rule

### 1. Check the document

Require well-formed YAML frontmatter starting on the first line, closing `---`, at least one non-empty `condition` or `astCondition`, valid field types, and a non-empty corrective body. Reject misspelled fields and invalid interrupt modes rather than relying on defaults. If syntax is uncertain, use a strict YAML parser.

Loading is not strict validation:

- Frontmatter parser can recover partial metadata from malformed YAML.
- Registration logs and drops invalid regexes individually; one usable condition can keep a broken multi-condition rule registered.
- AST patterns are accepted at registration; matching errors become non-matches.

### 2. Exercise every condition in isolation

Run `omp ttsr test --rule` with explicit context. For the example above:

```bash
omp ttsr test --rule .omp/rules/no-box-leak.md --json \
  --source tool --tool edit --path src/lib.rs \
  'let value = Box::leak(Box::new(input));'

omp ttsr test --rule .omp/rules/no-box-leak.md --json \
  --source tool --tool edit --path src/lib.rs \
  'let value = Box::new(input);'
```

- Require a positive case for **every declared regex and AST condition**, plus an in-scope negative case. Prefer examples that distinguish conditions. If conditions overlap, run the same native command against a temporary copy containing only the condition under test.
- Positive case: assert target rule appears in JSON `triggered` and the intended pattern appears in that entry's `matched.regex` or `matched.ast`. Negative case: assert target rule absent from `triggered`.
- Exit status alone does not prove a match. `matched` details also appear under `notTriggered` when a scope/path gate rejects the rule; those are not successful triggers.
- Cover each intended tool and relevant path/language. Add wrong-tool, wrong-path, and wrong-source cases for restrictions the rule relies on. Thinking must be explicitly included if intended.
- Test allowed alternatives, quoted discussion, comments or strings where relevant, identifier substrings, and whitespace variants. Evaluate partial prefixes if a regex could fire before enough context arrives, especially with end anchors or negative lookaheads.
- AST conditions: supply `--source tool`, `--tool edit` or `write`, and `--path` with the intended extension. Test each supported language; do not assume patterns are portable.
- `--file <sample>` for larger samples, `--file -` for stdin. Explicit source/tool/path flags avoid the CLI's file-extension-based inference.
- Keep temporary samples and single-condition rule copies outside discovered rule directories, under `.agents/`; remove only those temporary files after verification.

The CLI exercises matching snapshots, not a live model retry or the corrective body's effectiveness. Do not claim end-to-end interruption from these checks alone.

### 3. Check discovery and false positives

After placing or activating the rule:

```bash
omp ttsr list --json
omp ttsr test --json --source tool --tool edit --path src/lib.rs \
  'let value = Box::leak(Box::new(input));'
```

- Confirm filename-derived name and effective source path in `list`, then repeat a positive case without `--rule` to exercise real discovery and settings. Inspect the target by name; unrelated rules may also trigger.
- Source-code rules: sample the relevant tree with `omp ttsr scan --rule <rule.md> src/`. Hits are candidates, not proven violations. Scanning existing files does not substitute for testing a shell/prose rule or incremental edits.
- Isolation works but discovery does not: inspect `ttsr.enabled`, `ttsr.disabledRules`, active profile, and same-name shadowing. Do not silently change global settings to make the test pass.
- Start a new session after adding or changing rules. Default repeat policy: once per session; fired state survives resume. Isolated tests bypass that session history and project settings.
- If declarative activation has not happened, report source-file verification separately from installed discovery; do not claim the new rule is active yet.

## Deliver

Report file, intended trigger and scope, positive/negative results, discovery or activation status, and any coverage limitation. Do not leave an unproven condition enabled or claim that a passing matcher test establishes hard safety enforcement.

<!-- Sources:
https://omp.sh/docs/ttsr
https://nibblebot.github.io/oh-my-pi/features/stream-rules/
Implementation: packages/coding-agent/src/discovery/helpers.ts; packages/coding-agent/src/capability/rule.ts; packages/coding-agent/src/export/ttsr.ts; packages/coding-agent/src/session/ttsr-coordinator.ts; packages/coding-agent/src/cli/ttsr-cli.ts; packages/utils/src/frontmatter.ts in https://github.com/can1357/oh-my-pi
-->
