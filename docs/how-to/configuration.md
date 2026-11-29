# Configure UI, Themes, Keybindings, and Shell Integration

`fff.cr` reads configuration from **environment variables first**, then falls back to `~/.config/fff/config.json`, and finally uses built-in defaults.

## Enable Themes, Nerd Font Icons, and Details Columns

### Via environment variables

Add these to your shell profile (`~/.bashrc`, `~/.zshrc`, etc.):

```bash
export FFF_THEME="catppuccin-mocha"
export FFF_ICONS="1"
export FFF_COLUMNS="1"
export FFF_COLUMN_MODE="both"
```

### Via `~/.config/fff/config.json`

Create `~/.config/fff/config.json`:

```json
{
  "theme": {
    "name": "catppuccin-mocha"
  },
  "icons": true,
  "columns": true,
  "column_mode": "both"
}
```

Supported themes are `default`, `catppuccin-mocha`, `gruvbox-dark`, `nord`, and `dracula`. Supported `column_mode` values are `size` (default), `date`, and `both`.

## Enable the Split-Pane Preview Panel

Turn on the side preview panel (active automatically whenever terminal width is at least 80 columns):

```bash
export FFF_PREVIEW="1"
export FFF_PREVIEW_WIDTH="40%"
```

Or in `~/.config/fff/config.json`:

```json
{
  "preview": true,
  "preview_width": "40%"
}
```

- Percentage values such as `"40%"` scale with terminal width.
- Integer strings such as `"30"` set an exact column count.
- When `preview_width` is unset, `fff-cr` defaults to 40% of terminal width capped at `50` columns. Explicit `preview_width` values are applied directly without the 50-column cap.

## Customize Keybindings and Favorites

Rebind keys via `FFF_KEY_*` environment variables or the `"keys"` object in `config.json`:

```json
{
  "keys": {
    "up": "k",
    "down": "j",
    "search": "/",
    "help": "?"
  },
  "favorites": {
    "1": "/home/user/Documents",
    "2": "/home/user/Projects"
  }
}
```

When favorites `1`–`9` are configured (via `FFF_FAV1`–`FFF_FAV9` or `favorites` in JSON), a bookmark bar appears under the top bar and pressing `1`–`9` jumps directly to that directory.

## Use Picker Mode (`-p`) and Exit Directory Tracking

### Picker mode

Pass `-p` when launching `fff-cr` from another tool or script:

```bash
fff-cr -p
```

When you quit, `fff-cr` writes the absolute path of the highlighted item to `~/.cache/fff/opened_file` (with `0600` permissions on POSIX).

```bash
selected=$(cat ~/.cache/fff/opened_file)
```

### Change directory on exit (`FFF_CD_ON_EXIT`)

Set `FFF_CD_ON_EXIT=1` (or `"cd_on_exit": true` in `config.json`) so quitting `fff-cr` writes the final working directory to `~/.cache/fff/opened_file` (ignored when `-p` picker mode is active):

```bash
f() {
  FFF_CD_ON_EXIT=1 fff-cr "$@"
  if [ -f "$HOME/.cache/fff/opened_file" ]; then
    cd "$(cat "$HOME/.cache/fff/opened_file")" || return
  fi
}
```

> [!NOTE]
> `Config` also reads `FFF_CD_FILE` / `cd_file` (default `~/.cache/fff/.fff_d`), while the current exit-writer implementation in `FileManager` writes both `save_cd_on_exit` and `write_picker_file` to `~/.cache/fff/opened_file`.

## See Also

- [Configuration, Themes, Icons, and Preview Reference](../reference/configuration.md)
- [CLI, Search Modes, and Keybindings Reference](../reference/cli-and-keybindings.md)
- Back to [Documentation Index](../index.md) or [README](../../README.md)
