# Configuration, Themes, Icons, and Preview Reference

Configuration precedence is strictly:

1. **Environment variables**
2. **`~/.config/fff/config.json`**
3. **Built-in defaults**

If `~/.config/fff/config.json` contains invalid JSON, `Config` silently ignores it and uses environment variables and defaults.

## Core & Behavior Settings

| Env Variable | JSON Key | Default | Notes |
|---|---|---|---|
| `EDITOR` | `editor` | `vi` (POSIX) / `notepad` (Windows) | Split with `FFF.split_shell_words` (no shell interpolation); used for text files and bulk rename (`b`). |
| `FFF_OPENER` | `opener` | `xdg-open` (Linux) / `open` (macOS) / `explorer` (Windows) | Used for non-text files. On Windows, `FileManager#open_with_opener` runs `explorer.exe` directly. |
| `FFF_TRASH` | `trash_dir` | `~/.local/share/fff/trash` | Destination for `d` (delete) and `t` (go to trash). |
| `FFF_CD_ON_EXIT` | `cd_on_exit` | `false` (`"1"` / `true` enables) | Writes current directory on exit (when `-p` is not set). |
| `FFF_CD_FILE` | `cd_file` | `~/.cache/fff/.fff_d` | Parsed by `Config`; note `FileManager#save_cd_on_exit` currently writes to `~/.cache/fff/opened_file`. |
| `FFF_HIDDEN` | _(env only)_ | disabled (`"1"` enables) | Show dotfiles on startup. |
| `FFF_FAV1`..`FFF_FAV9` | `favorites."1"`..`"9"` | _(unset)_ | Directory paths bound to keys `1`–`9` and rendered in the bookmark bar. |
| _(none)_ | `bookmarks` | `{}` | Parsed into `Config#bookmarks` (`Hash(String, String)`). |
| `LS_COLORS` | _(env only)_ | _(unset)_ | Parses `*.ext=<code>` rules mapping standard ANSI color codes (`31`–`37`, `01;31`–`01;37`) to theme-compatible RGB colors. |
| `SHELL` / `COMSPEC` | _(env only)_ | `bash` (POSIX) / `powershell.exe` (Windows) | Shell spawned by `s`. |
| `FFF_LEVEL` | _(env only)_ | `0` | Incremented in child environment when spawning a subshell (`s`). |
| `FFF_DEBUG` | _(env only)_ | disabled (`"1"` enables) | Prints full exception backtraces to `STDERR` if `run` rescues an error. |

## UI, Layout, and Preview Settings

| Env Variable | JSON Key | Default | Valid Values / Behavior |
|---|---|---|---|
| `FFF_THEME` | `theme.name` | `"default"` | `"default"`, `"catppuccin-mocha"`, `"gruvbox-dark"`, `"nord"`, `"dracula"`. Unknown names fall back to `"default"`. |
| `FFF_ICONS` | `icons` | disabled (`"1"` / `true` enables) | Enables Nerd Font icons from `IconProvider`. |
| `FFF_COLUMNS` | `columns` | enabled (`"0"` / `false` disables) | Controls size/date metadata columns in the file list. |
| `FFF_COLUMN_MODE` | `column_mode` | `"size"` | `"size"`, `"date"`, or `"both"`. Any other value falls back to `:size`. |
| `FFF_PREVIEW` | `preview` | disabled (`"1"` / `true` enables) | Enables the split-pane preview side-panel when terminal width `>= 80`. |
| `FFF_PREVIEW_WIDTH` | `preview_width` | `nil` (40%, max 50 cols) | `"40%"` (percentage of terminal width) or `"30"` (absolute columns). Explicit settings are not capped at 50 columns. |

## Example `~/.config/fff/config.json`

```json
{
  "editor": "vim",
  "opener": "xdg-open",
  "trash_dir": "/home/user/.local/share/fff/trash",
  "cd_on_exit": false,
  "cd_file": "/home/user/.cache/fff/.fff_d",
  "theme": {
    "name": "catppuccin-mocha"
  },
  "icons": true,
  "columns": true,
  "column_mode": "both",
  "preview": true,
  "preview_width": "40%",
  "favorites": {
    "1": "/home/user/Documents",
    "2": "/home/user/Projects"
  },
  "keys": {
    "up": "k",
    "down": "j",
    "help": "?"
  }
}
```

## Built-in Themes

Defined in `FFF::Theme::BUILTIN_THEMES` (`src/fff/theme.cr`):

- `default` — Dark Catppuccin-derived palette with blue accent (`#89b4fa`).
- `catppuccin-mocha` — Catppuccin Mocha palette distinguished by mauve accent (`#cba6f7`).
- `gruvbox-dark` — Warm dark Gruvbox palette with aqua/orange accents.
- `nord` — Cool Arctic Nord palette with frost cyan accent.
- `dracula` — Dracula dark palette with cyan/purple accents.

## Nerd Font Icons (`FFF::IconProvider`)

When `icons` is enabled, `IconProvider.icon_for` resolves icons in this priority order:

1. **Exact special filenames** (`SPECIAL_NAMES`, 36 entries, e.g., `Makefile`, `Dockerfile`, `shard.yml`, `package.json`, `Cargo.toml`, `LICENSE`, `README.md`).
2. **Directories** (`DIR_ICON`).
3. **Symlinks** (`SYMLINK_ICON`).
4. **Executables** (`EXEC_ICON`, checked on POSIX via `File::Info.executable?`).
5. **File extensions** (`EXTENSION_ICONS`, 100 lowercase extensions) or generic fallback (`FILE_ICON`).

## Preview Side-Panel (`FFF::PreviewPanel`)

- **Minimum terminal width:** `80` columns (`MIN_WIDTH`). Narrower terminals hide the panel automatically.
- **Directory previews:** Sorted directories-first, capped at `50` entries, cached per directory path.
- **File previews:** Shows human-readable size and `MMM DD HH:MM` timestamp, followed by text content for 33 recognized text extensions (`.txt`, `.cr`, `.sh`, `.py`, `.js`, `.ts`, `.json`, `.yaml`, `.yml`, `.md`, `.html`, `.css`, `.xml`, `.rb`, `.go`, `.rs`, `.c`, `.h`, `.cpp`, `.hpp`, `.java`, `.php`, `.swift`, `.kt`, `.toml`, `.env`, `.log`, `.csv`, `.sql`, `.lua`, `.ex`, `.exs`) up to `max_lines - 2` lines, or `[binary file]` otherwise.
- **Line cache:** Text previews use an LRU cache capped at `16` files (`MAX_CACHED_FILES`).

---

Back to [Documentation Index](../index.md) or [README](../../README.md).
