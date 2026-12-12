function __meander_state_migrate
    set -l dir (__meander_state_dir)
    command mkdir -p -- "$dir" 2>/dev/null; or return 1

    set -l now (__meander_now)

    # Legacy visit frequency/recently-used state.
    if set -q __meander_legacy_visit_path
        set -l i 1
        while test $i -le (count $__meander_legacy_visit_path)
            set -l count 1
            if set -q __meander_legacy_visit_count[$i]
                set count $__meander_legacy_visit_count[$i]
            end
            __meander_state_visit_upsert \
                "$__meander_legacy_visit_path[$i]" \
                "$count" \
                (math "$now - $i")
            set i (math "$i + 1")
        end
    end

    if set -q __meander_legacy_recent_dirs
        set -l i 1
        while test $i -le (count $__meander_legacy_recent_dirs)
            __meander_state_visit_upsert \
                "$__meander_legacy_recent_dirs[$i]" \
                1 \
                (math "$now - $i")
            set i (math "$i + 1")
        end
    end

    if set -q __meander_legacy_favorites
        for favorite in $__meander_legacy_favorites
            test -n "$favorite"; or continue
            if not contains -- "$favorite" $__meander_favorites
                set -g __meander_favorites $__meander_favorites "$favorite"
            end
        end
    end

    if set -q __meander_legacy_last_child; and test -n "$__meander_legacy_last_child"
        __meander_state_child_upsert \
            (path dirname -- "$__meander_legacy_last_child") \
            "$__meander_legacy_last_child" \
            "$now"
    end

    set -l config_ok 1
    __meander_state_migrate_config; or set config_ok 0

    __meander_state_lock; or return 1
    __meander_state_prune_visits
    __meander_state_prune_children
    __meander_state_write_all
    printf '' > "$dir/.migrated"
    __meander_state_unlock

    # Now that the data lives in Meander's own files, remove the old universal
    # variables. This is the only Meander-triggered fish_variables rewrite.
    set -eU \
        __meander_visit_path \
        __meander_visit_count \
        __meander_visit_seen \
        __meander_recent_dirs \
        __meander_favorites \
        __meander_last_child \
        __meander_cycle_active \
        __meander_cycle_parent \
        __meander_cycle_children \
        __meander_cycle_index \
        __meander_cycle_expires \
        meander_history_back \
        meander_history_forward \
        meander_recent_children \
        meander_loaded \
        meander_max_history \
        meander_smart_mode \
        meander_auto_track \
        2>/dev/null

    # Only erase universal configuration if it was successfully written to the
    # persistent config file (or there was nothing to migrate).
    if test "$config_ok" = 1
        set -eU \
            meander_cycle_timeout \
            meander_show_hidden \
            meander_fzf_preview \
            meander_sort_mode \
            meander_max_visits \
            meander_max_children \
            2>/dev/null
    end

    set -e \
        __meander_legacy_visit_path \
        __meander_legacy_visit_count \
        __meander_legacy_recent_dirs \
        __meander_legacy_favorites \
        __meander_legacy_last_child
end
