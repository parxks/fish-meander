function __meander_track
    set -l target (realpath -- "$argv[1]" 2>/dev/null)
    test -n "$target"; or return 0

    __meander_state_load

    set -l now (__meander_now)
    __meander_state_visit_add "$target" "$now"
    __meander_state_child_add (path dirname -- "$target") "$target" "$now"
end
