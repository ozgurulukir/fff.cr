# Getting Started with fff.cr

This tutorial walks you through building `fff-cr`, launching it in a directory, navigating files, performing basic file operations, and searching.

## Prerequisites

- **Crystal** `1.20.1` or newer
- **POSIX (Linux/macOS):** `make`, `git`, and the system `readline` development package (`libreadline-dev` on Debian/Ubuntu, `readline-devel` on Fedora/RHEL, `readline` on Arch; built-in on macOS)
- **Windows 11:** Crystal toolchain in PowerShell
- **Optional runtime tools:** `ripgrep` (`rg`) for `!` content search, `bat` or `less` for full-screen file previews, `file` for MIME type detection on POSIX, and a Nerd Font for icons

## 1. Build from Source

On Linux or macOS:

```bash
make deps
make build
```

This installs Crystal shard dependencies, runs `scripts/patch_shards.cr` to patch a known `term-reader` escape-sequence hang, and produces the release binary at `bin/fff-cr`.

On Windows 11 (PowerShell):

```powershell
shards install
crystal run scripts/patch_shards.cr
crystal build src/fff.cr -o bin/fff-cr.exe
```

Verify the build works:

```bash
./bin/fff-cr --version
```

You should see `fff-cr 0.3.3` (matching `FFF::VERSION` in `src/fff.cr`).

## 2. Launch and Navigate

Start `fff-cr` in the current directory (or pass a directory path):

```bash
./bin/fff-cr .
```

Try moving around:

1. Press `j` / `k` (or `↓` / `↑`) to move the selection indicator (`▌`) down and up.
2. Press `l` (or `→`) on a directory to enter it, and `h` (or `←`) to go back to the parent directory.
3. Press `.` to toggle hidden dotfiles on and off.
4. Press `=` to cycle sort order (`name` → `size` → `time`), and `+` to reverse the sort order.
5. Press `?` at any time to open the built-in help overlay, then press any key to dismiss it.

## 3. Create, Mark, Copy, and Trash a File

1. Press `f` to open the inline prompt `New file name:`, type `hello.txt`, and press `Enter`.
2. Press `SPACE` on `hello.txt` to mark it (marking automatically moves the cursor down).
3. Press `y` to yank (copy) the marked item to the clipboard, navigate to another folder, and press `p` to paste.
4. Press `d` on a file you want to remove, then confirm with `y` at the inline `[y/N]` prompt. Deleted files move to your trash directory (default `~/.local/share/fff/trash`) instead of being permanently unlinked.
5. Press `t` to jump directly to the trash directory if you want to inspect trashed files.

## 4. Search and Preview

1. Press `/` to enter search mode and start typing part of a filename — the list filters live as you type.
2. Use `↑` / `↓` to move inside the filtered list, then press `Enter` to keep the filtered view or `ESC` to cancel (if you navigated the results, `ESC` lands your cursor on that item in the full list).
3. Press `i` on a file for full-screen preview (`bat` → `less` → built-in fallback).
4. Press `q` to exit `fff-cr`.

## Next Steps

- Customize themes, icons, and the split-pane preview in [Configure UI, Themes, Keybindings, and Shell Integration](../how-to/configuration.md).
- Look up every flag and binding in [CLI, Search Modes, and Keybindings Reference](../reference/cli-and-keybindings.md).
- Back to [Documentation Index](../index.md) or [README](../../README.md).
