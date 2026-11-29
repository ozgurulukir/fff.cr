# AGENTS.md

## Project Overview

**fff.cr** (`fff-cr`) — terminal file manager written in **Crystal 1.20.1** (version `0.3.3` in `shard.yml` and `src/fff.cr`), ported from Bash `fff` for native speed, flicker-free rendering, and safe subprocess execution on Linux, macOS, and Windows 11.

### Documentation Pointers

- **CLI flags, search prefixes (`/`, `!`, `>`), and all keybindings:** read `docs/reference/cli-and-keybindings.md` before changing key dispatch or CLI parsing.
- **Env vars, `config.json`, themes, icons, and `PreviewPanel` rules:** read `docs/reference/configuration.md` before changing `Config`, `Theme`, `IconProvider`, or `PreviewPanel`.
- **Rendering, caching, search guards, and security design:** read `docs/explanation/architecture.md` and `docs/decisions/` before refactoring core subsystems or `crystal-term` integration.

## Setup and Build Commands

**Linux / macOS:**

```bash
make deps       # shards install + crystal run scripts/patch_shards.cr
make build      # release binary -> bin/fff-cr
make debug      # unoptimized debug build -> bin/fff-cr
make run        # build + run ./bin/fff-cr
make clean      # removes bin/ and build artifacts
```

**Windows 11 (PowerShell):**

```powershell
shards install
crystal run scripts/patch_shards.cr
crystal build src/fff.cr -o bin/fff-cr.exe
```

**Build gotchas:**
- `make clean` runs `rm -rf bin/`, removing the directory itself; run `mkdir -p bin` before a subsequent `make build` if the linker fails.
- Run `make clean && make build` after reordering or renaming `property` declarations, as incremental builds can mislink changed struct layouts.
- `shards install` overwrites `lib/` cleanly; always re-run `scripts/patch_shards.cr` (or `make deps`) afterward.

## Testing Instructions

All specs run headless without a real TTY or display.

```bash
make test                                              # run full suite (spec/)
crystal spec spec/fff/<module>_spec.cr                 # single unit spec file
crystal spec spec/integration/<suite>_integration_spec.cr  # single integration suite
```

- **Layout:** `spec/fff/` (16 unit spec files) and `spec/integration/` (4 integration suites: `navigation`, `file_operations`, `ui`, `advanced`), totaling 319 examples.
- **Helpers (`spec/spec_helper.cr`):** Use `SpecHelper.create_temp_dir`, `create_temp_file`, `create_test_structure`, `cleanup_temp_dir`, `mock_ls_colors`, and `mock_env_vars`.
- **Mocking TUI input (`MockTerminal` / `MockFOTerminal`):** Subclass `FFF::Terminal` and override `read_keypress`, `prompt_inline`, and `confirm_inline` with queues (`@read_buffer`, `@answer_queue`); pass the mock via `FileManager.new(config, start_dir, term: mock_term)`. Standalone non-subclassed mocks fail type checks in inheritance-sensitive paths.
- **Isolated handler tests (`spec/fff/file_op_handlers_spec.cr`):** Include `FileOpHandlers` (or sibling handler modules) in a lightweight test host class (`DummyFileOpHandler`) to test handlers without instantiating `FileManager`.
- **Windows spec rules:** Compare temp paths downcased (drive letter casing differs), use `Dir.tempdir` rather than `/tmp`, and normalize Windows glob patterns with `.gsub('\\', '/')`.
- **Known pre-existing spec behavior:** `spec/fff/input_mode_spec.cr` (line 302) checks `File.exists?(File.join(File.dirname(temp_dir), File.basename(bad_name)))` for `"."` and `".."`, which evaluates `true` on the parent directory regardless of rename rejection.

## Architecture and Core Patterns

`FFF::Application` (`src/fff.cr`) parses `--version`, `-h`/`--help`, `-p`, and `[directory]`, then runs `FFF::FileManager` (`src/fff/file_manager.cr`):

```text
FileManager (event_loop, @key_handlers, InputMode routing, DrawState assembly)
├── include NavigationHandlers  (cursor, paging, parent, home, prev, trash, bookmarks)
├── include FileOpHandlers      (enter, new, rename, bulk_rename, mark, yank/cut/paste, delete, symlink, chmod)
├── include ViewHandlers        (full-screen preview, attributes, subshell spawn)
├── Config / DirectoryManager   (env+JSON precedence, stat/lstat caches, sorting)
└── Terminal / UIRenderer       (raw ANSI TUI, Theme, IconProvider, PreviewPanel, ProgressBar, MessageBus)
```

- **Hash-table key dispatch:** `FileManager#setup_key_handlers` builds `@key_handlers : Hash(String, Proc(Nil))` once at init; `handle_key` resolves keys in one lookup (`@key_handlers[key]?.try(&.call)`). `Config#key_bindings` is memoized via `@key_bindings_cache`.
- **Input mode routing:** `InputMode` (`src/fff/input_mode.cr`) handles search (`/`) and inline rename (`r`). When `↑`/`↓` is pressed in search mode, `InputMode` sets `@navigating = true` and returns `false`; `FileManager#handle_input_mode` routes navigation without re-running `live_search`.
- **Deferred expensive searches:** Plain queries filter live; `!` (ripgrep content search, 2 s fiber timeout) and `>` (recursive search, depth 5, max 200) run only on `Enter`.
- **Inline TUI prompts:** Use `Terminal#confirm_inline` (`[y/N]`) and `Terminal#prompt_inline` (supports `←`/`→`/`Home`/`End`/`Backspace`/`Delete`, returns `nil` on `ESC`/`Ctrl+C` and `default || ""` on empty `Enter`) instead of exiting the alternate screen.
- **Lifecycle cleanup:** `FileManager#run` uses `rescue` before `ensure { @term.leave_tui }`; call `perform_shutdown` only for exit cache writes, never duplicate `leave_tui`.
- **Resize & redraw:** `Signal::WINCH` (POSIX) sets `@resize_requested = true` so `event_loop` invokes `handle_resize` safely between frames. `UIRenderer` clears `@color_cache`, `@format_cache`, and `@count_cache` on `current_dir` change; `PreviewPanel` caches directory entries per path and bounds text lines with a `MAX_CACHED_FILES = 16` LRU cache.
- **Bulk progress bar:** `FileOpHandlers` triggers `ProgressBar` during `paste_files` and `delete_files` when `count > 5` (6+ items).

## Code Style and Crystal 1.20 Conventions

```bash
make format     # crystal tool format
make lint       # crystal run lib/ameba/bin/ameba.cr -- src/  (config in .ameba.yml)
```

- **Crystal lacks Ruby `instance_variable_get/set`:** Expose test-inspected state on `FileManager` via `property` or `getter` (use `property` when specs inject mocks or reset state), and keep handler mixin methods `def` (not `private def`) so specs can call them directly.
- **Mixin ivars (`include` modules):** Initialize `@ivar` inside `initialize` (rather than declaring `property`/`getter` inside included modules if relying on parent macros) and verify nilability.
- **Crystal 1.20 APIs:** Use `File::Info.executable?(path)` (not deprecated `File.executable?`), `Process.signal(Signal::TERM, pid)` (not removed `Process.kill`), and `File.chmod(String, File::Permissions)` (avoid `Int32`/`Path` permission unions).
- **Hot-path allocations:** Build strings in one pass with `String.build` (avoid `.ljust` + `[0...n]` slices and `.chars.map { ... }.join`). Note `print` is a kernel method—concatenate its arguments with `+`, not `<<`.
- **Splat and `Proc` typing:** Use `Array(String)` instead of `*splat` when callers pass arrays (e.g. `Config#json_get`). For optional `Proc` callbacks, type explicitly (`&block : -> String`) as in `Config#resolve` / `resolve_lazy`.
- **Nil-safe `HOME`:** Use `FFF::HOME` (`src/fff/format_utils.cr`) rather than `ENV["HOME"]`.
- **Directory entry order:** Filter `"."` and `".."` before incrementing `@hidden_count` in `DirectoryManager#read!`, otherwise `"."` and `".."` inflate hidden counts by 2.
- **Subprocess timeout synchronization:** Pass the spawned `Process` to timeout fibers via `Channel(Process?)` and call `wait` after termination to prevent uninitialized reads and zombie processes.

## Security Invariants

- **Direct `Process.run` / `Process.new`:** Pass explicit `Array(String)` argv arrays everywhere; parse `$EDITOR` with `FFF.split_shell_words` without shell invocation or variable expansion.
- **Argument injection guard (`--`):** Pass `--` before user-supplied paths for `rg`, `file`, `bat`, `less`, editor, and POSIX opener. On Windows, `open_with_opener` runs `explorer.exe` directly with `[path]`.
- **Path-traversal guards:** `FileOperations#new_file` and `#new_directory` reject `/` and `\`; `InputMode#apply_rename` rejects `/`, `\`, `.`, and `..`.
- **Permissions:** `FileService` checks directory writability before mutating files on POSIX; `FileManager#write_exit_cache_file` sets `0o600` on `~/.cache/fff/opened_file` on POSIX.

## `crystal-term` Patch and Workarounds

All five `crystal-term` shards are pinned to `~> 1.0.0`. Only one shard patch and two source workarounds remain active (see `docs/decisions/0001-crystal-term-workarounds-and-patches.md`):

- **Patched by `scripts/patch_shards.cr`:** `lib/term-reader/src/reader/console.cr` `get_char` non-blocking read (uses a 5 ms fiber timeout on POSIX and `LibMSVCRT.kbhit` on Windows so `ESC` sequences do not hang).
- **Handled in `FFF::Terminal`:** `move_to` emits raw `\e[row;colH` (bypasses swapped row/col in `term-cursor`), and `read_keypress` passes `raw: false` (bypasses inverted `Mode#raw` semantics in `term-reader`).

## Verification Before Finishing Changes

1. Run `make format` and `make lint`.
2. Run `make test` (or targeted `crystal spec` files during iteration, followed by `make test`).
3. Run `make build` if compilation paths or struct layouts changed.
4. Inspect `git status` and `git diff --check`.
