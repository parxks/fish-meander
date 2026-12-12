# Meander state storage: investigation and redesign plan

> Status: implemented. The file-backed state layer lives in
> `functions/__meander_state_*.fish`; the isolation and concurrency checks are
> in `tests/state_storage.fish`.

## Summary

Meander currently uses Fish **universal variables** as a small database for
navigation history. That is the root cause of the `fish_variables` churn:

- every `set -U` makes Fish rewrite and atomically replace the entire
  `fish_variables` file
- `__meander_track` does this **four times per tracked navigation**
- navigation is a high-frequency action
- multiple Fish sessions also contend for the same file

The fix is to stop using universal variables for mutable state. Keep only
ordinary session state in globals, and store persistent history/config in a
small, bounded, file-backed store under `$XDG_STATE_HOME`.

## What the plugin stored before this change

| Data | Volatility | Current storage |
|---|---|---|
| `meander_cycle_timeout`, `meander_show_hidden`, `meander_fzf_preview`, `meander_sort_mode` | low | universal, set from `conf.d` |
| `__meander_favorites` | low (user command only) | universal |
| `__meander_visit_path`, `__meander_visit_count` | high (every navigation) | universal |
| `__meander_recent_dirs` | high (every navigation) | universal |
| `__meander_cycle_*` | per-session, transient | global (correct) |

## Root cause

Fish's universal variable file is a whole-file store, not an append-only log or
a database. Setting one universal variable rewrites the complete file. This was
confirmed locally in an isolated config: each `set -U` changed the inode of
`fish_variables`, i.e. Fish wrote a new file and renamed it into place.

The hot path is `functions/__meander_track.fish`:

```fish
set -U __meander_visit_path $visit_path
set -U __meander_visit_count $visit_count
set -U __meander_recent_dirs $target $__meander_recent_dirs
set -U __meander_recent_dirs $__meander_recent_dirs[1..100]
```

That is four full-file replacements for one navigation action. `conf.d` also
writes universal defaults, and `meander_favorite` writes the universal favorites
list.

Consequences:

1. `fish_variables` is rewritten on nearly every Meander keypress/navigation.
2. Every Fish instance is notified of the change.
3. File sync/backup/watcher tools see a new version of the file each time, which
   matches the observed "multiple versions" behavior. Fish's safe-save also uses
   a temporary file plus rename, so interrupted or concurrent writes can leave
   artifacts.
4. Concurrent shells can lose updates or desynchronise the paired
   `__meander_visit_path` / `__meander_visit_count` lists.
5. The hard-coded `[1..200]` and `[1..100]` slices bound each list, but they do
   not make the storage model efficient, transactional, or clean. Stale entries
   are never compacted, and old universal variables from earlier Meander
   versions remain in `fish_variables` forever.
6. Fish explicitly warns against growing universal variables from startup/config
   code. Mutable navigation history belongs in a state file, not in the shell's
   configuration store.

## Design goals

- Zero universal-variable writes on the navigation hot path.
- Per-session cycle state stays in global variables (already correct).
- Persistent state is bounded, compacted, and atomically written.
- Updates from multiple shells must not corrupt the store.
- Keep Fish 3.5+ compatibility and avoid new mandatory dependencies.
- Migrate and then remove the existing `__meander_*` universal variables.
- Preserve current ordering behavior: last child, favorites, frequency, recency,
  project markers, alphabetical fallback.

## Proposed storage layout

Use:

```text
$XDG_STATE_HOME/fish/meander/
```

with fallback:

```text
~/.local/state/fish/meander/
```

Files:

```text
visits        # visit frequency + last-seen time, one record per path
children      # last selected child per parent (optional; see below)
favorites     # user-curated favorites, one path per record
state.lock/   # atomic lock directory, only while writing
```

A single `visits` record can replace both the old
`__meander_visit_path`/`__meander_visit_count` pair and
`__meander_recent_dirs`:

```text
# meander visits v1
count<TAB>last_seen_epoch<TAB>url_escaped_path
```

- `count` is the visit frequency.
- `last_seen_epoch` supplies recency directly, so the separate MRU list is no
  longer needed.
- Use `string escape --style=url` / `string unescape --style=url` (or another
  reversible encoding) so paths containing tabs, newlines, or Unicode round-trip
  safely.
- Load the file once per shell into in-memory global arrays.
- On write, merge duplicate paths, sum counts, keep the newest timestamp, and
  compact to a configurable maximum (for example 500 records or the top N by
  score). Evict the lowest-frequency/oldest entries.
- Optional `children` file: `parent_path<TAB>child_path<TAB>last_seen_epoch`.
  This is only needed if the currently dead `__meander_last_child` scoring branch
  is kept. Otherwise remove that branch instead of adding another file.

### Read/write rules

- `__meander_track` only updates in-memory globals and sets a dirty flag.
- Flush at prompt/command boundaries, not on every keypress:
  - `fish_preexec` / `fish_postexec`
  - `fish_prompt`
  - `fish_exit`
  - `meander_clear`
- A flush reads the on-disk file if it changed since the last load, merges the
  session's pending updates, then writes once. This keeps cross-shell updates
  reasonably correct and keeps normal navigation write-free.
- Writes go to a temporary file in the same directory, then `mv` into place, so
  readers never see a partial file.
- Use an atomic `mkdir state.lock` (or `flock` when available) around
  read-modify-write. If the lock cannot be acquired, skip the flush and keep the
  dirty flag; do not block the shell. Clean up stale locks by age.
- If the state directory is missing or unwritable, degrade to in-memory behavior
  without printing errors.

### Favorites

Favorites change only on explicit `meander favorite add/remove`, so they can use
the same file-backed store with the same lock/atomic-write rules. Do not keep
them in universal variables.

### Configuration

Move defaults out of universal scope:

```fish
# conf.d/meander.fish
set -q meander_cycle_timeout; or set -g meander_cycle_timeout 15
set -q meander_show_hidden;    or set -g meander_show_hidden false
set -q meander_fzf_preview;    or set -g meander_fzf_preview true
set -q meander_sort_mode;      or set -g meander_sort_mode intelligent
```

If persistent user configuration is wanted, source an optional file such as
`$__fish_config_dir/meander/config.fish`, or have `meander config set` write it.
Configuration should never require a universal variable.

## Function changes

Add:

- `__meander_state_dir`
- `__meander_state_load`
- `__meander_state_save` / `__meander_state_flush`
- `__meander_state_lock` / `__meander_state_unlock`
- `__meander_state_encode` / `__meander_state_decode`
- `__meander_state_migrate`

Rewrite:

- `__meander_track`: update in-memory state, mark dirty, never `set -U`
- `__meander_sort_children`: read loaded in-memory state; recency comes from
  `last_seen_epoch`
- `meander_favorite`: add/remove/list/jump against the favorites file
- `conf.d/meander.fish`: global defaults; add prompt/exit flush hooks; remove
  universal writes
- `meander_status`: show state directory, record count, and dirty/pending state
- `meander_doctor`: check state-directory writability and report deprecated
  universal variables
- `meander_clear`: flush pending state, then reset cycle globals

Remove or implement:

- `__meander_last_child` is currently read but never set. Either track last child
  per parent in the new store or delete the dead scoring branch.

## Migration

Run once, from `__meander_state_migrate` on first load:

1. If universal `__meander_visit_path` / `__meander_visit_count` exist, pair them
   by index and import into `visits`; merge duplicates and keep the largest count.
2. Import `__meander_recent_dirs` as recency timestamps (for example
   `now - index`) for paths that are not already present.
3. Import `__meander_favorites` into `favorites`.
4. Erase all Meander universal variables once:
   `set -eU __meander_visit_path __meander_visit_count __meander_recent_dirs __meander_favorites`
   plus old names such as `meander_history_back`, `meander_history_forward`,
   `meander_recent_children`, `meander_loaded`, and any legacy
   `meander_*` settings that are now file/config-backed.
5. Write a marker in the state file header so migration is not repeated.

The one-time erase causes one legitimate rewrite of `fish_variables`; after that
Meander should never touch it.

## Testing plan

Use isolated `XDG_CONFIG_HOME` and `XDG_STATE_HOME` in tests.

- Navigate 1,000 times: `fish_variables` inode/mtime/size must remain unchanged;
  state file stays bounded.
- Eight concurrent shells tracking different paths: state file remains parseable,
  counts are not corrupted, favorites survive.
- Paths with spaces, tabs, newlines, `%`, and Unicode round-trip correctly.
- Migration fixture with old `__meander_*` universal variables imports correctly
  and removes the variables afterwards.
- Missing/unwritable state directory: plugin still navigates without errors.
- Cycle timeout, Alt+Up/Alt+Down/FZF behavior, and child ordering unchanged.
- Manual check: `inotifywait` (or stat mtime) on `fish_variables` while using
  Meander shows no writes during navigation.

## Rollout

1. Replace universal writes with in-memory tracking and a file-backed store.
2. Add flush hooks and remove `set -U` from `conf.d`.
3. Add migration and one-time universal cleanup.
4. Update README/config docs and `meander doctor`/`meander status`.
5. Add the isolation and concurrency tests.

After this, `fish_variables` is only touched by Fish and other plugins, not by
Meander navigation. The state store grows only to its configured bound and is
rewritten once per prompt/command at most, instead of four times per navigation.
