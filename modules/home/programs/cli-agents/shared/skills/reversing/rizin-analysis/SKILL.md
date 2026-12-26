---
name: rizin-analysis
description: Guide to using Rizin and Radare2 for binary analysis - lookup instructions, functions, basic blocks, and control flow graphs. Use when analyzing binary structure, investigating control flow graphs, disassembling code, or exploring function calls and jumps.
license: MIT
---
# Rizin/Radare2 Binary Analysis

Open: `rizin /path/to/binary` (recommended; faster, modern Radare2 fork) or `radare2 /path/to/binary` (legacy). Both start an interactive shell; `?` for help / command cheat sheet.

## Commands

Functions:
- `aaa`: analyze all functions (auto-analysis)
- `afL`: list all functions
- `afl`: list functions (compact)
- `aflj`: list functions as JSON
- `aflc`: list functions with call count
- `afl~<filter>`: filter function list, e.g. `afl~sym.`, `afl~main`
- `pdf @ <addr>`: disassemble function at address (pretty-print)
- `af <addr>`: define/analyze function at address
- `afn <name> @ <addr>`: rename function at address
- `afi <addr>`: function info (size, basic blocks)

Disassembly:
- `pd <n>`: disassemble next N instructions
- `pd <n> @ <addr>`: disassemble N instructions at address
- `pdi <n>`: disassemble N instructions (simple format)
- `pi <n>`: print instructions (raw, one per line)
- `px <size> @ <addr>`: hex dump at address, e.g. `px 32 @ 0x401000` dumps 32 bytes

CFG and basic blocks:
- `agf`: ASCII CFG of current function
- `agf @ <addr>`: CFG of function at address
- `agg`: CFG in DOT format
- `agd`: detailed DOT graph
- `afb`: list basic blocks in function

Seeking:
- `s <addr>`: seek to address
- `s -`: undo seek
- `s +<offset>`: seek relative to current, e.g. `s +0x20` moves forward 32 bytes
- `@ <addr>`: one-time seek, appended to a command
- `pwd`: print current seek position

Xrefs:
- `axt <addr>`: xrefs TO address (who calls this?)
- `axf <addr>`: xrefs FROM address (what does this call?)

Search and flags:
- `/x <hex>`: search hex pattern, e.g. `/x 55` finds `push rbp` (x86-64 function prologue)
- `/i <instruction>`: search instruction pattern
- `fs`: list/manage flag spaces (symbol namespaces)
- `flag`: list all flags (symbols, functions)

## Workflows

### Lift a specific function

1. Open and analyze:

   ```bash
   $ rizin binary
   [0x00000000]> aaa
   ```

2. Find function:

   ```
   [0x00000000]> afl | grep -i "main\|target"
   ```

3. Disassemble: `pdf @ 0x401000`
4. Check control flow: `agf @ 0x401000`
5. Get address boundaries for lifter tools (e.g. `remill-lift`): `afi 0x401000`

### Trace call graph

```bash
$ rizin binary
[0x00000000]> aaa

# Find entry point
[0x00000000]> e entry0

# View main function
[0x00000000]> pdf @ main

# See what main calls
[0x00000000]> axf @ main

# Follow a specific call
[0x00000000]> pdf @ 0x401500
```

### Locate indirect jumps and calls

Indirect jumps complicate lifting (symbolic execution needed).

```
[0x00000000]> aaa

# Find all instructions with indirect references
[0x00000000]> /i "jmp.*r\|call.*r"    # grep-style search for register jumps
[0x00000000]> pI 4096 @ 0x401000 | grep "call.*r"

# Analyze switch tables (common with indirect jumps)
[0x00000000]> /x ff25     # Common indirect jump encoding
```

## Export

```
# Disassembly to file
[0x401000]> pdf @ 0x401000 > disasm.txt

# CFG in DOT format
[0x401000]> agd @ 0x401000 > cfg.dot
$ dot -Tpng cfg.dot -o cfg.png

# JSON export (functions)
[0x401000]> aflj > functions.json

# LLVM IR candidates (via lifter tools)
$ remill-lift --binary binary --address 0x401000 > ir.ll
```

Non-interactive, for external tools (lifters, jq, IDA, Ghidra):

```bash
# Export for lifter (e.g., remill-lift)
rizin -A binary -c "pdf @ main" > main_disasm.txt

# Use jq to parse JSON exports
rizin -A binary -c "aflj" | jq '.[] | {name, size, addr}'

# Integration with IDA, Ghidra (via export formats)
rizin -A binary -c "agd @ 0x401000 > cfg.dot"
```

## Launch flags

```bash
rizin -A binary          # Auto-analyze on open
rizin -2 binary          # Open read-only
rizin -a x86 binary      # Force architecture
rizin -e io.cache=true   # Cache I/O (faster)
```

## Settings

```
e asm.syntax=att          # AT&T syntax (x86)
e asm.syntax=intel        # Intel syntax (default x86-64)
e asm.comments=true       # Show comments
e asm.describe=true       # Describe operands
```

## Pitfalls

- Always run analysis before querying functions; `afl` shows functions only after `aaa`.
- Large binaries: use `aaa` sparingly; `af 0x401000` for targeted functions. Enable caching in shell: `e io.cache=true`.
- Chain commands with `;`, not `&&`:

  ```
  [0x00000000]> s 0x401000; pdf 10   # Correct
  [0x00000000]> s 0x401000 && pdf 10 # Wrong
  ```

- Many commands need `@` before address:

  ```
  [0x00000000]> pdf @ 0x401000       # Correct
  [0x00000000]> pdf 0x401000         # Wrong
  ```

- Functions with indirect jumps: Rizin may not discover all reachable code automatically: use symbolic execution tools for CFG reconstruction.

## References

- Rizin docs: https://rizin.re/
- Radare2 book: https://book.rada.re/
- Rizin AI plugin (LLM-assisted analysis and decompilation): https://github.com/rizinorg/rizin-plugin-ai
