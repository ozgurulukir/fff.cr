# fff.cr Documentation

Welcome to the documentation for **fff.cr** — a terminal file manager written in Crystal and ported from the original Bash `fff`.

This documentation follows the [Diátaxis](https://diataxis.fr/) structure so you can quickly find the right guide for your task.

## Tutorials

Learn by doing:

- [Getting Started with fff.cr](tutorials/getting-started.md) — Install, build, launch, navigate directories, manage files, and search.

## How-To Guides

Solve specific tasks:

- [Configure UI, Themes, Keybindings, and Shell Integration](how-to/configuration.md) — Customize themes, Nerd Font icons, columns, the preview side-panel, keybindings, favorites, and picker/cd-on-exit integration.

## Reference

Exact technical details verified against the source code:

- [CLI, Search Modes, and Keybindings Reference](reference/cli-and-keybindings.md) — Command-line flags, search prefixes, normal-mode keys, and inline editing keys.
- [Configuration, Themes, Icons, and Preview Reference](reference/configuration.md) — Environment variables, `~/.config/fff/config.json` schema, built-in themes, `LS_COLORS`, icon counts, and preview limits.

## Explanation & Architecture

Understand how `fff.cr` works and why key design choices were made:

- [Architecture, Rendering, Caching, and Security](explanation/architecture.md) — Module layout, `DrawState` incremental rendering, caching strategy, search guards, and cross-platform design.
- [Architecture Decision Records (ADRs)](decisions/README.md) — Recorded rationale for shard patches, process execution safety, and rendering/cache design.

---

Back to the [project README](../README.md).
