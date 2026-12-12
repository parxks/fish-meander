function __meander_state_write_children
    set -l dir (__meander_state_dir)
    set -l tmp "$dir/children.tmp.$fish_pid"

    begin
        printf '# meander children v1\n'
        set -l i 1
        while test $i -le (count $__meander_child_parent)
            printf '%s\t%s\t%s\n' \
                "$__meander_child_seen[$i]" \
                (__meander_state_encode "$__meander_child_parent[$i]") \
                (__meander_state_encode "$__meander_child_path[$i]")
            set i (math "$i + 1")
        end
    end > "$tmp"

    command mv -f -- "$tmp" "$dir/children"
end
