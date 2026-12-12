function __meander_state_prune_visits
    set -l max 500
    if set -q meander_max_visits
        set max $meander_max_visits
    end
    string match -qr '^[0-9]+$' -- "$max"; or set max 500
    test "$max" -gt 0; or set max 500

    while test (count $__meander_visit_path) -gt "$max"
        set -l worst 1
        set -l worst_score (math "$__meander_visit_count[1] * 1000000000 + $__meander_visit_seen[1]")

        set -l i 2
        while test $i -le (count $__meander_visit_path)
            set -l score (math "$__meander_visit_count[$i] * 1000000000 + $__meander_visit_seen[$i]")
            if test "$score" -lt "$worst_score"
                set worst $i
                set worst_score $score
            end
            set i (math "$i + 1")
        end

        set -e __meander_visit_path[$worst]
        set -e __meander_visit_count[$worst]
        set -e __meander_visit_seen[$worst]
    end
end
