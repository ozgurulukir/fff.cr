# ADR-0002: Subprocess Execution and Path Safety Guards

## Status
Accepted

## Date
2026-11-29

## Context
A file manager operates directly on arbitrary user filenames and paths, which may contain spaces, shell metacharacters, leading dashes (`-` / `--help`), or path traversal sequences (`../`, `/`, `\`). Early code paths (such as backtick execution in `default_opener` and shell-style assumptions) posed command-injection, argument-injection, and path-traversal risks.

## Decision
Enforce explicit process and path boundaries across the codebase:

1. **Direct argv execution:** Replace all backticks and shell strings with `Process.run` or `Process.new` taking explicit `Array(String)` arguments. Parse `$EDITOR` strings with `FFF.split_shell_words` (supporting quotes and backslash escapes without invoking a shell or expanding variables).
2. **Argument-injection separator (`--`):** Pass `--` before user-supplied paths for `rg`, `file`, `bat`, `less`, the editor (`open_in_editor`), and the POSIX file opener (`open_with_opener`). On Windows, invoke `explorer.exe` directly with `[path]` instead of `cmd.exe /c start`.
3. **Path-traversal rejection:** Reject `/` and `\` in `FileOperations#new_file` and `#new_directory`, and reject `/`, `\`, `.`, and `..` in `InputMode#apply_rename`.
4. **POSIX filesystem & cache protections:** Check directory writability in `FileService` before mutating files on POSIX, and write `~/.cache/fff/opened_file` with `0o600` permissions on POSIX.

## Alternatives Considered

### Invoke commands via `sh -c` with shell quoting
- **Pros:** Supports shell features inside `EDITOR` or `FFF_OPENER` (pipes, env expansion, tilde).
- **Cons:** Reintroduces shell-escaping bugs and command-injection risks on untrusted filenames, and diverges between POSIX shells and Windows `cmd.exe`.
- **Rejected:** Explicit argv execution is safer and predictable across platforms.

### Allow relative paths in inline rename (`r`)
- **Pros:** Lets rename move files across directories.
- **Cons:** Makes `r` overlap with cut/paste (`v`/`p`) and risks accidental overwrites outside the visible directory.
- **Rejected:** Inline rename stays strictly scoped to a bare filename inside the current directory.

## Consequences
- Filenames containing spaces, quotes, `$()`, or leading `-` are handled safely by subprocess invocations.
- Users relying on shell expansions (`~`, `$VAR`, pipes) in `EDITOR` or `FFF_OPENER` must wrap them in a small executable script rather than inline shell syntax.
- `FileOperations` and `InputMode` reject directory separators cleanly with inline error messages rather than crashing the TUI.
