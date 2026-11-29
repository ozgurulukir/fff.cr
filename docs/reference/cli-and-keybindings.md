# CLI, Search Modes, and Keybindings Reference

All behavior documented below is verified directly against `src/fff.cr`, `src/fff/config.cr`, `src/fff/file_manager.cr`, `src/fff/input_mode.cr`, and `src/fff/search_engine.cr`.

## Command-Line Interface

```text
fff-cr [options] [directory]
```

| Flag / Argument | Behavior |
|---|---|
| `[directory]` | First non-`-` argument. Starts `fff-cr` in that directory (default: `.`). |
| `-p` | Picker mode. On exit, writes the absolute path of the highlighted entry to `~/.cache/fff/opened_file`. |
| `-h`, `--help` | Prints CLI usage and key summary, then exits. |
| `--version` | Prints `fff-cr 0.3.3`, then exits. |

## Normal-Mode Keybindings

### Configurable Keys (`FFF_KEY_*` / `config.json` `"keys"`)

| Action | Default Key | Env Variable | JSON Key | Handler / Effect |
|---|---|---|---|---|
| Down | `j` | `FFF_KEY_DOWN` | `keys.down` | Move cursor down |
| Up | `k` | `FFF_KEY_UP` | `keys.up` | Move cursor up |
| Enter / Open | `l` | `FFF_KEY_ENTER` | `keys.enter` | Enter directory, open text file in `$EDITOR`, or open with `opener` |
| Parent directory | `h` | `FFF_KEY_PARENT` | `keys.parent` | Navigate to parent directory |
| Top | `g` | `FFF_KEY_TOP` | `keys.top` | Jump to first item |
| Bottom | `G` | `FFF_KEY_BOTTOM` | `keys.bottom` | Jump to last item |
| Page up | `\e[5~` (`PgUp`) | `FFF_KEY_PAGE_UP` | `keys.page_up` | Scroll up one screenful (`@term.max_items`) |
| Page down | `\e[6~` (`PgDn`) | `FFF_KEY_PAGE_DOWN` | `keys.page_down` | Scroll down one screenful (`@term.max_items`) |
| Mark | `SPACE` (`" "`) | `FFF_KEY_MARK` | `keys.mark` | Toggle mark on current item and advance cursor down |
| Mark all | `m` | `FFF_KEY_MARK_ALL` | `keys.mark_all` | Mark all visible items, or clear all marks if all are marked |
| Copy (yank) | `y` | `FFF_KEY_COPY` | `keys.copy` | Copy marked items (or current item) to clipboard |
| Cut (move) | `v` | `FFF_KEY_MOVE` | `keys.move` | Cut marked items (or current item) to clipboard |
| Paste | `p` | `FFF_KEY_PASTE` | `keys.paste` | Paste clipboard items (confirms inline for cut; progress bar if `> 5` items) |
| Delete (trash) | `d` | `FFF_KEY_DELETE` | `keys.delete` | Confirm inline and move marked/current items to trash (progress bar if `> 5` items) |
| New directory | `n` | `FFF_KEY_NEW_DIR` | `keys.new_dir` | Create directory via inline prompt |
| New file | `f` | `FFF_KEY_MKFILE` | `keys.mkfile` | Create empty file via inline prompt |
| Rename | `r` | `FFF_KEY_RENAME` | `keys.rename` | Rename current item inline |
| Bulk rename | `b` | `FFF_KEY_BULK_RENAME` | `keys.bulk_rename` | Edit names of marked/current items in `$EDITOR` |
| Symlink | `S` | `FFF_KEY_SYMLINK` | `keys.symlink` | Create `<name>.lnk` symlink(s) in current directory |
| Attributes | `x` | `FFF_KEY_ATTRIBUTES` | `keys.attributes` | Show type, human size, permissions, and mtime |
| Toggle executable | `X` | `FFF_KEY_EXECUTABLE` | `keys.executable` | Confirm inline and toggle POSIX execute bits (`Owner/Group/Other`) |
| Preview | `i` | `FFF_KEY_PREVIEW` | `keys.preview` | Full-screen preview (`bat` → `less` → built-in fallback) |
| Search | `/` | `FFF_KEY_SEARCH` | `keys.search` | Enter search mode |
| Shell | `s` | `FFF_KEY_SHELL` | `keys.shell` | Spawn interactive shell in current directory |
| Toggle hidden | `.` | `FFF_KEY_HIDDEN` | `keys.hidden` | Show/hide dotfiles |
| Home directory | `~` | `FFF_KEY_HOME` | `keys.home` | Navigate to `FFF::HOME` |
| Previous directory | `-` | `FFF_KEY_PREVIOUS` | `keys.previous` | Return to previous directory |
| Go to directory | `:` | `FFF_KEY_GO_DIR` | `keys.go_dir` | Prompt for destination path |
| Go to trash | `t` | `FFF_KEY_GO_TRASH` | `keys.go_trash` | Navigate to `trash_dir` if it exists |
| Refresh | `e` | `FFF_KEY_REFRESH` | `keys.refresh` | Re-read current directory |
| Help overlay | `?` | `FFF_KEY_HELP` | `keys.help` | Toggle centered keybinding help overlay |
| Quit | `q` | `FFF_KEY_QUIT` | `keys.quit` | Exit `fff-cr` |

### Fixed Normal-Mode Keys

| Key | Action |
|---|---|
| `↑` / `↓` / `←` / `→` | Cursor up / cursor down / parent directory / enter item |
| `=` | Cycle sort mode (`:name` → `:size` → `:time`) |
| `+` | Toggle reverse sort order |
| `1`–`9` | Jump to configured favorite directory (`FFF_FAV1`–`FFF_FAV9` or `favorites`) |
| `ESC` | Clear active search filter and marks while keeping focus on the current item if present |

## Search Modes (`/`)

Prefix the query after pressing `/`:

| Prefix | Mode | Evaluation Timing | Query Rules & Limits |
|---|---|---|---|
| _(none)_ | **Fuzzy Filename** | Live on every character | Case-insensitive fuzzy match on basename. Exact match (`1000`), prefix match (`500`), consecutive char bonus (`+5 * consecutive`), substring bonus (`+50`). |
| `!` | **Content Search** (`rg`) | Deferred until `Enter` | Runs `rg -l --max-count 1 -- <query> <dir>` with a 2-second timeout. Requires at least 2 characters after `!`. Filters current directory entries matching returned paths. |
| `>` | **Recursive Tree Search** | Deferred until `Enter` | Scans subdirectories recursively up to depth `5`, skips dot-entries, caps at `200` results, requires at least 1 character after `>`. |

## Inline Input Keys (Search, Rename, and `prompt_inline`)

| Key | Behavior |
|---|---|
| `←` / `→` | Move text cursor left / right |
| `Home` / `End` | Jump to start / end of input |
| `Backspace` / `Delete` | Delete character before / at cursor |
| `↑` / `↓` (in search mode) | Navigate filtered results without leaving search mode |
| `Enter` | Confirm rename/prompt, or keep search results |
| `ESC` / `Ctrl+C` | Cancel input; in search mode, lands on the navigated item if you moved with `↑`/`↓`, otherwise restores pre-search scroll position |

---

Back to [Documentation Index](../index.md) or [README](../../README.md).
