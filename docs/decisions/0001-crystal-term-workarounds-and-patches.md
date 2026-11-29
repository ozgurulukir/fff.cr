# ADR-0001: `crystal-term` Workarounds and Shard Patching

## Status
Accepted

## Date
2026-11-29

## Context
`fff.cr` uses the `crystal-term` shard family (`term-color`, `term-screen`, `term-cursor`, `term-reader`, `term-prompt` `~> 1.0.0`) for terminal control, color output, and keypress reading. Three upstream behaviors affect correctness on Linux, macOS, and Windows:

1. `term-reader` `get_char` relies on `@input.blocking = !nonblock` in `lib/term-reader/src/reader/console.cr`, which does not reliably make `read_char` non-blocking on TTYs, causing escape-sequence detection to hang after pressing `ESC`.
2. `term-cursor` `move_to` swaps row and column arguments.
3. `term-reader` `Mode#raw` has inverted semantics (`raw: false` enables raw keypress mode).

Because `shards install` overwrites `lib/` cleanly on every dependency install, manual edits to `lib/` would be lost unless automated.

## Decision
Keep `crystal-term` `~> 1.0.0` and handle the issues in two layers:

1. Maintain an idempotent, cross-platform Crystal patch script (`scripts/patch_shards.cr`, invoked automatically by `make deps`) that normalizes CRLF line endings and patches `lib/term-reader/src/reader/console.cr` using a 5 ms fiber timeout on POSIX and `LibMSVCRT.kbhit` on Windows.
2. Wrap the remaining API quirks directly in `FFF::Terminal` (`src/fff/terminal.cr`): emit raw `\e[row;colH` ANSI sequences in `move_to` and pass `raw: false` to `@reader.read_keypress`.

## Alternatives Considered

### Fork all `crystal-term` shards
- **Pros:** No post-install patch step required.
- **Cons:** Higher maintenance burden across multiple repositories and divergence from upstream v1.0.0 bug fixes (three earlier shard bugs were already fixed upstream in v1.0.0).
- **Rejected:** A 57-line idempotent patch script plus two localized wrappers in `Terminal` is simpler to maintain and drop once fixed upstream.

### Replace `crystal-term` with raw `termios` / Win32 FFI
- **Pros:** Zero external shard dependencies.
- **Cons:** Reimplements terminal size queries, prompt helpers, and cross-platform console handling across POSIX and Windows.
- **Rejected:** Unnecessary scope expansion when `crystal-term` covers almost all terminal abstractions cleanly.

## Consequences
- `make deps` (or `crystal run scripts/patch_shards.cr` after `shards install` on Windows) must be run whenever `lib/` is populated.
- If a future `term-reader` release changes `console.cr` upstream, `scripts/patch_shards.cr` prints a warning and exits cleanly without corrupting files.
- All TUI code goes through `FFF::Terminal`, isolating callers from `term-cursor` and `term-reader` quirks.
