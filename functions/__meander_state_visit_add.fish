function __meander_state_visit_add
    set -l path $argv[1]
    set -l now $argv[2]

    test -n "$path"; or return 1
    string match -qr '^[0-9]+$' -- "$now"; or set now (__meander_now)

    set -l i 1
    while test $i -le (count $__meander_visit_path)
        if test "$__meander_visit_path[$i]" = "$path"
            set -g __meander_visit_count[$i] (math "$__meander_visit_count[$i] + 1")
            set -g __meander_visit_seen[$i] $now
            set -g __meander_state_dirty 1
            return 0
        end
        set i (math "$i + 1")
    end

    set -g __meander_visit_path $__meander_visit_path "$path"
    set -g __meander_visit_count $__meander_visit_count 1
    set -g __meander_visit_seen $__meander_visit_seen "$now"
    set -g __meander_state_dirty 1
end
