function __meander_state_write_visits
    set -l dir (__meander_state_dir)
    set -l tmp "$dir/visits.tmp.$fish_pid"

    begin
        printf '# meander visits v1\n'
        set -l i 1
        while test $i -le (count $__meander_visit_path)
            printf '%s\t%s\t%s\n' \
                "$__meander_visit_count[$i]" \
                "$__meander_visit_seen[$i]" \
                (__meander_state_encode "$__meander_visit_path[$i]")
            set i (math "$i + 1")
        end
    end > "$tmp"

    command mv -f -- "$tmp" "$dir/visits"
end
