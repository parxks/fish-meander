function __meander_state_visit_upsert
    set -l path $argv[1]
    set -l count $argv[2]
    set -l seen $argv[3]

    test -n "$path"; or return 1
    string match -qr '^[0-9]+$' -- "$count"; or set count 0
    string match -qr '^[0-9]+$' -- "$seen"; or set seen (__meander_now)

    set -l i 1
    while test $i -le (count $__meander_visit_path)
        if test "$__meander_visit_path[$i]" = "$path"
            if test "$count" -gt "$__meander_visit_count[$i]"
                set -g __meander_visit_count[$i] $count
            end
            if test "$seen" -gt "$__meander_visit_seen[$i]"
                set -g __meander_visit_seen[$i] $seen
            end
            return 0
        end
        set i (math "$i + 1")
    end

    set -g __meander_visit_path $__meander_visit_path "$path"
    set -g __meander_visit_count $__meander_visit_count "$count"
    set -g __meander_visit_seen $__meander_visit_seen "$seen"
end
