function __meander_state_save
    __meander_state_load
    test "$__meander_state_dirty" = 1; or return 0

    set -l dir (__meander_state_dir)
    command mkdir -p -- "$dir" 2>/dev/null; or return 1

    __meander_state_lock; or return 1

    # Merge anything other shells wrote since this shell loaded the state. For
    # ranking data, last-writer-wins per field is sufficient and avoids
    # resurrecting corrupted or partial records.
    __meander_state_read_visits
    __meander_state_read_children
    __meander_state_prune_visits
    __meander_state_prune_children

    set -l ok 0
    __meander_state_write_visits; and __meander_state_write_children; and set ok 1
    test "$ok" = 1; and set -g __meander_state_dirty 0

    __meander_state_unlock
end
