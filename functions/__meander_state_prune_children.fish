function __meander_state_prune_children
    set -l max 500
    if set -q meander_max_children
        set max $meander_max_children
    end
    string match -qr '^[0-9]+$' -- "$max"; or set max 500
    test "$max" -gt 0; or set max 500

    while test (count $__meander_child_parent) -gt "$max"
        set -l worst 1
        set -l i 2
        while test $i -le (count $__meander_child_parent)
            if test "$__meander_child_seen[$i]" -lt "$__meander_child_seen[$worst]"
                set worst $i
            end
            set i (math "$i + 1")
        end

        set -e __meander_child_parent[$worst]
        set -e __meander_child_path[$worst]
        set -e __meander_child_seen[$worst]
    end
end
