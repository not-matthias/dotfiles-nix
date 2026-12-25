# Linux perf-event access

Use when `samply record` (or `perf record`) fails before the target starts.

## Diagnose
```bash
sysctl kernel.perf_event_paranoid kernel.perf_event_mlock_kb
ulimit -l
```
No persisted sysctl exists in dotfiles-nix (as of 2026-11-28; re-check), so after boot the kernel default `perf_event_paranoid=2` applies. `paranoid=1` appears only after a manual sysctl, and then the mlock quota is the next blocker. A kernel-matched `perf` is available in the Nix store.

## paranoid=2: "level needs to be set to 1 or lower"
`samply` requires `perf_event_paranoid <= 1`. Verified 2026-08-21: pinned `/nix/store/ivkp4wpfq71n0w1rnam7dwqkds40h976-samply-0.13.1/bin/samply` and `nix run nixpkgs#samply` both failed on paranoid=2.
- With sudo: `sudo sysctl -w kernel.perf_event_paranoid=1` (ephemeral on NixOS, resets on reboot). Then check the mlock quota below.
- Without passwordless sudo: paranoid=2 still permits user-space sampling of processes you spawn. Use the kernel-matched perf below.

## paranoid=1: "Failed to start profiling: mmap failed"
Samply's perf ring buffer exceeds `kernel.perf_event_mlock_kb` (common default `516` KiB). On this host `paranoid=1` with mlock `516` failed even for `/bin/true`; `1024` allowed a 12-iteration engine capture (samply issue #25: https://github.com/mstange/samply/issues/25).
```bash
sudo sysctl -w kernel.perf_event_mlock_kb=1024
```
Retry the exact `samply record` command and confirm it writes a `.json.gz` profile. Last resort only, since it weakens perf-event access controls:
```bash
sudo sysctl -w kernel.perf_event_paranoid=-1
```
`profilingPerf` in `pkgs/tern.nix` in dotfiles-nix works around the quota with `perf record --mmap-pages=1024`.

## Persist on NixOS
```nix
boot.kernel.sysctl = {
  "kernel.perf_event_paranoid" = 1;
  "kernel.perf_event_mlock_kb" = 1024;
};
```

## Kernel-matched perf without sudo (paranoid=2)

```bash
PERF=$(ls -d /nix/store/*-perf-linux-$(uname -r)/bin/perf | head -1)
```
The store hash varies per system closure: always discover, never hardcode.

Record (user-space, own child, fixed CPU):
```bash
$PERF record -g --no-inherit -F 199 -o /tmp/x.data -- \
  taskset -c 6 env -i PATH=/usr/bin:/bin HOME=/tmp LANG=C <cmd>
```
Report / annotate:
```bash
$PERF report --stdio -i /tmp/x.data | head -40
$PERF annotate --stdio -i /tmp/x.data   # per-line/per-insn samples
```

- Runs under 0.5 s yield too few samples at `-F 199`; lengthen the workload or raise the frequency.
- Annotation output mixes symbols; bound extraction to the symbol's address range before quoting hot lines.
- `env -i` keeps profiles reproducible (inherited env changes guest stack/instruction counts).
- When byte-comparing profiler outputs across runs, keep the working directory and absolute paths identical (`cmd:` lines embed them).
