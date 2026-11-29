# ADR-0003: `DrawState` Incremental Rendering and Bounded Caches

## Status
Accepted

## Date
2026-11-29

## Context
Rendering a TUI file manager on every keypress can cause visible flicker and high syscall overhead if every frame clears the terminal, re-runs `stat`/`git` calls, and rebuilds formatting strings across hundreds of files. At the same time, passing dozens of loose parameters into `UIRenderer` makes state management error-prone, and unbounded caches grow memory indefinitely in long-running sessions.

## Decision
1. **Immutable frame snapshot (`DrawState`):** Bundle all 30 rendering inputs (`scroll`, `page_offset`, `list`, `marked`, caches, git info, preview path, etc.) into `FFF::DrawState` (`src/fff/draw_state.cr`) passed to `UIRenderer#redraw`.
2. **Two-tier redraw (`draw_incremental` vs. `draw_full`):** When only the cursor row changes on the current page, redraw only the topbar, the old and new cursor rows, the preview panel (if active), and the status bar. Reserve full terminal clears (`\e[2J`) for directory/list changes, page scrolls, overlays, active input modes, and terminal resizes (`@resize_requested`).
3. **Directory-scoped and LRU-bounded caches:**
   - Cache `@stat_cache` and `@lstat_cache` per `DirectoryManager#read!`.
   - Cache `@git_dir_cache` (including non-git directories) per directory change.
   - Clear `UIRenderer`'s `@color_cache`, `@format_cache`, and `@count_cache` whenever `state.current_dir` changes.
   - Bound `PreviewPanel`'s file-content cache with a `MAX_CACHED_FILES = 16` LRU queue.

## Alternatives Considered

### Full-screen redraw on every keypress
- **Pros:** Simplest render loop with zero incremental state tracking.
- **Cons:** Visible flicker on slower terminals and wasted ANSI/syscall work on simple `j`/`k` cursor movement.
- **Rejected:** Incremental 2-row updates eliminate cursor-movement flicker while keeping `draw_full` available via `@force_full_redraw`.

### Unbounded global caches
- **Pros:** Maximum hit rate across revisited directories and files.
- **Cons:** Unbounded memory growth and stale file metadata across long sessions.
- **Rejected:** Directory-change invalidation plus a 16-file preview LRU bounds memory while keeping hot-path frame rendering fast.

## Consequences
- Adding new render inputs only requires extending `DrawState` rather than changing `UIRenderer#redraw`'s call signature.
- File size/date/color and previewed text lines within the same directory are cached until directory change (or manual refresh `e`), trading instantaneous background-change reflection for zero per-frame `stat`/disk reads.
