function __meander_sort_children
    __meander_state_load

    set -l children $argv
    test (count $children) -gt 1; or begin
        test (count $children) -gt 0; and printf '%s\n' $children
        return 0
    end

    if test "$meander_sort_mode" = alphabetical
        printf '%s\n' $children | sort
        return 0
    end

    set -l current (realpath -- . 2>/dev/null)
    test -n "$current"; or set current (pwd)
    set -l now (__meander_now)
    set -l scored

    for child in $children
        set -l score 0
        set -l absolute (realpath -- "$child" 2>/dev/null)

        # Last selected child for this parent gets the strongest preference.
        set -l i 1
        while test $i -le (count $__meander_child_parent)
            if test "$__meander_child_parent[$i]" = "$current"; and test "$__meander_child_path[$i]" = "$absolute"
                set score (math "$score + 10000")
                break
            end
            set i (math "$i + 1")
        end

        # Favorites receive a substantial but not absolute preference.
        contains -- "$absolute" $__meander_favorites; and set score (math "$score + 5000")

        # Visit frequency and recency are stored together in the visits file.
        set i 1
        while test $i -le (count $__meander_visit_path)
            if test "$__meander_visit_path[$i]" = "$absolute"
                set score (math "$score + $__meander_visit_count[$i] * 10")

                set -l age (math "$now - $__meander_visit_seen[$i]")
                if test "$age" -lt 0
                    set age 0
                end
                set -l recent_bonus (math "100 - ($age / 60)")
                if test "$recent_bonus" -lt 0
                    set recent_bonus 0
                end
                set score (math "$score + $recent_bonus")
                break
            end
            set i (math "$i + 1")
        end

        # Small project bonus.
        if __meander_project_marker "$child"
            set score (math "$score + 100")
        end

        # NUL-safe sortable record: score + path. Numeric score is fixed width.
        printf '%010d\t%s\0' $score "$child"
    end | sort -z -r | string split0 | string replace -r '^[0-9]+\t' ''
end
