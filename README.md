# fff.cr — Fucking Fast File Manager

[![Crystal](https://img.shields.io/badge/Crystal-1.20.1-000?labelColor=eee&logo=crystal)](https://crystal-lang.org)
[![Version](https://img.shields.io/badge/Version-0.3.3-blue)](shard.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

![FFF Main Interface with Preview Panel](assets/fff-main-with-preview-linux.png)

## About

**fff.cr** (`fff-cr`) is a keyboard-driven terminal file manager written in **Crystal** (`1.20.1`). Ported from the original Bash `fff`, it brings compiled native speed, flicker-free incremental rendering, truecolor themes, split-pane previews, and explicit subprocess/path safety checks to Linux, macOS, and Windows 11 terminals.

It is built for terminal users and developers who want minimal startup overhead, vim-style navigation, and shell/editor integration without sacrificing visual polish.

## Quickstart

### Prerequisites

- **Crystal** `1.20.1` or newer
- **Terminal:** Linux, macOS, or Windows 11 terminal (truecolor support recommended)
- **System packages (Linux):** `libreadline-dev` (Debian/Ubuntu), `readline-devel` (Fedora/RHEL), or `readline` (Arch); macOS and Windows 11 require no extra system packages
- **Optional tools:** `ripgrep` (`rg`) for `!` content search, `bat` or `less` for full-screen preview, `file` for MIME detection on POSIX, and a Nerd Font when enabling icons

### Install and Run

**Linux / macOS:**

```bash
make deps       # install Crystal shards and patch term-reader ESC hang
make build      # release build -> bin/fff-cr
sudo make install  # optional: install binary, man page, and README to /usr/local
```

**Windows 11 (PowerShell):**

```powershell
shards install
crystal run scripts/patch_shards.cr
crystal build src/fff.cr -o bin/fff-cr.exe
```

**Minimal Usage:**

```bash
./bin/fff-cr                  # open current directory
./bin/fff-cr /path/to/dir     # open specific directory
./bin/fff-cr -p               # picker mode (writes selection to ~/.cache/fff/opened_file)
./bin/fff-cr --help           # show CLI usage and key summary
./bin/fff-cr --version        # show version (fff-cr 0.3.3)
```

For a step-by-step walkthrough, see [Getting Started with fff.cr](docs/tutorials/getting-started.md).

## Features

### Core Navigation & File Management

- **Vim-style navigation & sorting:** Move with `j`/`k`/`h`/`l` or arrow keys, jump with `g`/`G`/`PgUp`/`PgDn`/`~`/`-`/`:`/`t`, toggle dotfiles with `.`, and cycle or reverse sort (`name` → `size` → `time`) with `=` / `+`.
- **Inline operations & confirmations:** Create files (`f`) and directories (`n`), rename inline (`r`), bulk rename marked items in `$EDITOR` (`b`), create `<name>.lnk` symlinks (`S`), inspect attributes (`x`), and toggle POSIX executable bits (`X`) without leaving the TUI for prompts.
- **Safe trash & bulk progress:** Copy (`y`), cut (`v`), paste (`p`), and trash (`d`) items into a configurable trash directory (`~/.local/share/fff/trash` by default), with an interactive progress bar when pasting or deleting more than 5 items.
- **Favorites & bookmark bar:** Bind `1`–`9` via `FFF_FAV1`–`FFF_FAV9` or `favorites` in `~/.config/fff/config.json` to display a top bookmark bar and jump directly to directories.

### Search & Preview

- **Three search modes (`/`):** Live fuzzy filename matching (with consecutive-character and substring scoring), deferred ripgrep content search (`!` prefix, 2-second timeout), and deferred recursive tree search (`>` prefix, depth `5`, max `200` results). Arrow keys (`↑`/`↓`) navigate results live, and `ESC` preserves your navigated selection.
- **Full-screen preview (`i`):** Tries `bat --paging=always`, then `less`, then a built-in fallback (50 lines for text files, entry list for directories).
- **Split-pane preview panel (`FFF_PREVIEW=1`):** Automatically activates when terminal width is at least `80` columns, showing sorted directory entries (up to `50`) or file metadata and text previews (with a 16-file LRU line cache). Configurable width via `FFF_PREVIEW_WIDTH` (`"40%"` or `"30"`, default 40% capped at `50` columns).

### Appearance & Integration

- **Truecolor RGB themes:** 5 built-in themes (`default`, `catppuccin-mocha`, `gruvbox-dark`, `nord`, `dracula`) plus `LS_COLORS` extension color mapping.
- **Nerd Font icons (`FFF_ICONS=1`):** Maps `100` extensions and `36` special filenames (plus directory, symlink, and executable glyphs).
- **Details columns & UI polish:** Configurable size/date columns (`FFF_COLUMN_MODE=size|date|both`, default `size`), `▌` selection marker preserving native file colors, pill-shaped status/topbar badges, empty-directory placeholder, and auto-expiring `MessageBus` toast notifications.
- **Picker & shell integration:** `-p` picker mode and `FFF_CD_ON_EXIT=1` write the selected path to `~/.cache/fff/opened_file` (`0600` on POSIX); `s` spawns a shell (`$SHELL` / `COMSPEC`) with `FFF_LEVEL` tracking.

### Performance & Security

- **Incremental rendering & caching:** Uses `DrawState` snapshots for 2-row cursor updates, caches `stat`/`lstat`, git branch/status, colors, and formatted columns per directory, and defers resize redraws out of the `SIGWINCH` trap.
- **Subprocess & path safety:** Executes all external tools via `Process.run`/`Process.new` argv arrays (no shell interpolation), passes `--` before user paths, rejects `/` and `\` in file/dir creation and `/`, `\`, `.`, `..` in inline renames, and checks POSIX directory writability before mutations.

See [CLI, Search Modes, and Keybindings Reference](docs/reference/cli-and-keybindings.md) and [Configuration Reference](docs/reference/configuration.md) for complete tables.

## Documentation

- [Documentation Home](docs/index.md)
- [Tutorial: Getting Started](docs/tutorials/getting-started.md)
- [How-To: Themes, Icons, Preview, and Shell Integration](docs/how-to/configuration.md)
- [Reference: CLI, Search Modes, and Keybindings](docs/reference/cli-and-keybindings.md)
- [Reference: Configuration, Themes, Icons, and Preview](docs/reference/configuration.md)
- [Explanation: Architecture, Rendering, Caching, and Security](docs/explanation/architecture.md)
- [Architecture Decision Records (ADRs)](docs/decisions/README.md)

## Development

```bash
make test       # run unit & integration specs (spec/)
make format     # format source with crystal tool format
make lint       # run Ameba static analysis (src/ & spec/)
make debug      # unoptimized debug build -> bin/fff-cr
make clean      # remove bin/ and build artifacts
```

The test suite lives under [spec/](spec/) (`16` unit spec files in `spec/fff/` and `4` integration spec files in `spec/integration/` using a headless `MockTerminal`).

`make deps` automatically runs [scripts/patch_shards.cr](scripts/patch_shards.cr) after `shards install` to patch the `term-reader` non-blocking ESC read hang; on Windows, run `crystal run scripts/patch_shards.cr` after `shards install`. See [ADR-0001](docs/decisions/0001-crystal-term-workarounds-and-patches.md) and [AGENTS.md](AGENTS.md) for details.

## License

MIT. See [LICENSE](LICENSE).
