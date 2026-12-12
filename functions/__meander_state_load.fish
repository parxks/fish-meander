function __meander_state_load
    set -q __meander_state_loaded; and return 0

    # Capture legacy universal values before creating globals of the same name,
    # otherwise the globals would shadow the universals during migration.
    set -g __meander_legacy_visit_path $__meander_visit_path
    set -g __meander_legacy_visit_count $__meander_visit_count
    set -g __meander_legacy_recent_dirs $__meander_recent_dirs
    set -g __meander_legacy_favorites $__meander_favorites
    set -g __meander_legacy_last_child $__meander_last_child

    set -g __meander_visit_path
    set -g __meander_visit_count
    set -g __meander_visit_seen
    set -g __meander_child_parent
    set -g __meander_child_path
    set -g __meander_child_seen
    set -g __meander_favorites

    __meander_state_read_visits
    __meander_state_read_children
    __meander_state_read_favorites

    set -g __meander_state_loaded 1
    set -g __meander_state_dirty 0

    if not test -e (__meander_state_dir)/.migrated
        __meander_state_migrate
    end
end
