# Architecture, Rendering, Caching, and Security

This document explains how `fff.cr` is structured internally, how it keeps TUI rendering fast, and what security and cross-platform boundaries it enforces.

## Module Structure

`src/fff.cr` is the CLI entry point (`FFF::Application`), parsing `--version`, `-h`/`--help`, `-p`, and the optional starting directory before launching `FFF::FileManager`.

`FileManager` (`src/fff/file_manager.cr`) coordinates the event loop and mixes in three handler modules that share its instance state:

```text
FFF::Application (src/fff.cr)
└── FFF::FileManager (src/fff/file_manager.cr)
    ├── include NavigationHandlers   (cursor, paging, parent, home, prev, trash, bookmarks)
    ├── include FileOpHandlers       (enter, new file/dir, rename, bulk rename, mark, yank/cut/paste, delete, symlink, chmod)
    ├── include ViewHandlers         (full-screen preview, attributes, subshell spawn)
    ├── Config                       (env + JSON config, LS_COLORS, memoized key_bindings)
    ├── DirectoryManager             (readdir, stat/lstat caches, sorting, hidden filter)
    ├── InputMode                    (search & rename buffers, cursor editing, traversal guard)
    ├── SearchEngine                 (fuzzy scoring, recursive tree scan, ripgrep fiber + timeout)
    ├── MessageBus                   (expiring Error/Success/Warning/Info toast queue)
    ├── FileOperations / FileService (bulk progress callbacks, writability checks, trash)
    └── Terminal / UIRenderer        (raw ANSI TUI wrapper, DrawState, Theme, IconProvider, PreviewPanel, ProgressBar)
```

For key dispatch, `FileManager#setup_key_handlers` populates `@key_handlers : Hash(String, Proc(Nil))` once during initialization so `handle_key` resolves every normal-mode keypress in a single hash lookup.

## Rendering & Caching

### Incremental vs. Full Redraw

`FileManager#redraw` snapshots all render inputs into a single `DrawState` struct (`src/fff/draw_state.cr`) and passes it to `UIRenderer#redraw` (`src/fff/ui_renderer.cr`):

- **Incremental redraw (`draw_incremental`):** When only the cursor moves within the current page (`prev_scroll != scroll`), only the topbar and the two affected rows (`prev_scroll` and `scroll`) plus the preview panel are redrawn.
- **Full redraw (`draw_full`):** Triggered on startup, directory or list-size change, page scroll (`prev_page_offset != page_offset`), active input mode, active toast message, help overlay, terminal resize (`SIGWINCH`), or explicit `@force_full_redraw`.
- **Interrupt-safe resize:** On POSIX, `Signal::WINCH` sets `@resize_requested = true`; `event_loop` consumes it between frames via `handle_resize` instead of drawing inside a signal handler.

### Hot-Path Caches

- **`Config#key_bindings`:** Memoized in `@key_bindings_cache` so the binding table is constructed once.
- **`FileManager#update_git_branch`:** Cached per directory (`@git_dir_cache`), including non-git directories, so `git rev-parse` and `git status --porcelain` only run on directory change.
- **`DirectoryManager` stat caches:** `@stat_cache` and `@lstat_cache` are populated during `read!` and reused for sorting and rendering without per-frame `stat` syscalls.
- **`UIRenderer` caches:** `@color_cache`, `@format_cache`, and `@count_cache` are cleared automatically when `state.current_dir` changes.
- **`PreviewPanel` caches:** Directory entries are cached for the active `@cached_path`, and previewed text lines use a `MAX_CACHED_FILES = 16` LRU cache.

## Search Performance Guards

- **Content search (`!`):** Deferred until `Enter` (never run per keystroke), spawns `rg` in a worker fiber with a `Channel(Process?)` handshake and a 2-second timeout fiber that terminates and reaps the child process.
- **Recursive tree search (`>`):** Deferred until `Enter`, skips dot-entries, stops at depth `5`, and caps results at `200` items.

## Security Boundaries

- **No shell interpolation:** All external commands (`rg`, `file`, `git`, `bat`, `less`, editor, opener, shell) execute through `Process.run` or `Process.new` with explicit argv arrays. `$EDITOR` strings are parsed by `FFF.split_shell_words` without expanding shell metacharacters.
- **Argument injection guard (`--`):** File paths passed to `rg`, `file`, `bat`, `less`, the editor (`open_in_editor`), and the POSIX opener (`open_with_opener`) follow `--` so filenames starting with `-` are not parsed as flags. On Windows, `open_with_opener` runs `explorer.exe` directly with `[path]` (avoiding `cmd.exe /c start` command-line re-parsing).
- **Path-traversal guards:** `FileOperations#new_file` and `#new_directory` reject names containing `/` or `\`. `InputMode#apply_rename` rejects `/`, `\`, `.`, and `..` so renames stay within the current directory.
- **Pre-operation writability checks (POSIX):** `FileService` verifies destination (and source parent, for move/trash) write permissions before mutating files. On Windows, `writable_dir?` returns `true` and relies on OS error handling.
- **Restrictive cache permissions:** `FileManager#write_exit_cache_file` sets mode `0o600` on `~/.cache/fff/opened_file` on POSIX.

## Cross-Platform & `crystal-term` Details

- **POSIX vs. Windows:** Signal traps (`INT`, `TERM`, `QUIT`, `WINCH`), `file --mime-type`, `chmod`, and POSIX executable checks are conditionally compiled with `{% unless flag?(:windows) %}` / `{% if flag?(:windows) %}`.
- **Shard patches and workarounds:** `scripts/patch_shards.cr` patches `lib/term-reader/src/reader/console.cr` for the non-blocking escape-key read hang (fiber timeout on POSIX, `LibMSVCRT.kbhit` on Windows). `Terminal` also avoids `term-cursor`'s swapped `move_to` coordinates by emitting raw `\e[row;colH`, and passes `raw: false` to `Term::Reader#read_keypress` due to inverted `Mode#raw` semantics.

## Further Reading

- [ADR-0001: `crystal-term` Workarounds and Shard Patching](../decisions/0001-crystal-term-workarounds-and-patches.md)
- [ADR-0002: Subprocess Execution and Path Safety Guards](../decisions/0002-process-run-and-path-guards.md)
- [ADR-0003: `DrawState` Incremental Rendering and Bounded Caches](../decisions/0003-incremental-rendering-and-caches.md)
- Back to [Documentation Index](../index.md) or [README](../../README.md)
