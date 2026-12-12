# fish-meander

Fish-native directory navigation with intelligent child ordering.

## Requirements

- Fish 3.5+
- `fzf` for `Alt+Shift+Down`
- `eza` is optional; it is used for the FZF preview when available

## Install with Fisher

```fish
fisher install <your-user>/fish-meander
```

For local development:

```fish
fisher install ~/development/fish-plugins/fish-meander
```

## Default bindings

| Binding | Action |
|---|---|
| `Alt+Up` | Parent directory, unless a Meander child-cycle session is active; then previous child |
| `Alt+Down` | Next intelligently ordered child; one child is entered immediately |
| `Alt+Shift+Down` | FZF child-directory picker |
| `Alt+Left` | Fish `prevd` |
| `Alt+Right` | Fish `nextd` |

## Child-cycle context

After `Alt+Down`, Meander enters a temporary sibling-navigation context.

`Alt+Up` then moves backward through the same child list instead of going to the parent.

The context ends when:

- 15 seconds pass without another Meander navigation keypress
- the commandline is cleared
- the selected directory is actually entered
- the current directory changes outside the cycle

The timeout is an inactivity timeout and is refreshed by each Meander navigation action.

Configure it with:

```fish
meander config set meander_cycle_timeout 15
```

## Intelligent ordering

Children are ordered using:

1. last-selected child for this parent
2. favorite directories
3. visit frequency
4. recent visits
5. project-root markers
6. alphabetical path order as the deterministic fallback

The same ordering is used by cycling and FZF.

## Favorites

Add the current directory:

```fish
meander favorite add
```

Add an explicit path:

```fish
meander favorite add ~/Projects
```

List:

```fish
meander favorite list
```

Remove:

```fish
meander favorite remove ~/Projects
```

Jump with FZF:

```fish
meander favorite jump
```

## Commands

```text
meander --help
meander status
meander clear
meander favorite add [PATH]
meander favorite remove [PATH]
meander favorite list
meander favorite jump
meander root
meander config
meander config set KEY VALUE
meander config path
meander doctor
```

## Configuration

Meander no longer stores configuration or navigation history in Fish universal
variables. Defaults are global variables, and user settings live in:

```text
~/.config/fish/meander/config.fish
```

Set a value with:

```fish
meander config set meander_cycle_timeout 15
meander config set meander_show_hidden false
meander config set meander_fzf_preview true
meander config set meander_sort_mode intelligent
```

`meander_show_hidden` controls whether hidden child directories are included.

`meander_fzf_preview` controls the FZF preview.

`meander_sort_mode` currently accepts `intelligent` or `alphabetical`.

`meander_max_visits` and `meander_max_children` cap the persistent state files
(default: 500 each).

## State storage

Persistent navigation state is stored under:

```text
$XDG_STATE_HOME/fish/meander/
```

with a fallback of `~/.local/state/fish/meander/`. The directory contains
`visits`, `children`, and `favorites` files. Writes are batched at prompt,
command, and shell-exit boundaries instead of happening on every keypress.
State files are merged and compacted before each write, and writes use a
temporary file plus rename.

Older Meander versions stored state in universal variables. On first use,
Meander imports those values into the new files, migrates any universal
configuration into `~/.config/fish/meander/config.fish`, and then removes the
old universal variables. After that, Meander navigation never rewrites
`fish_variables`.

## Development

Run the state-storage tests with:

```fish
fish tests/state_storage.fish
```

## Notes

Meander does not wrap or replace `cd`, does not maintain a replacement for Fish directory history, and does not use `ls`/`find` parsing.
