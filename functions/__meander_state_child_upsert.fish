function __meander_state_child_upsert
    set -l parent $argv[1]
    set -l path $argv[2]
    set -l seen $argv[3]

    test -n "$parent"; or return 1
    test -n "$path"; or return 1
    string match -qr '^[0-9]+$' -- "$seen"; or set seen (__meander_now)

    set -l new_parent
    set -l new_path
    set -l new_seen

    set -l i 1
    while test $i -le (count $__meander_child_parent)
        if test "$__meander_child_parent[$i]" = "$parent"
            # There is only one remembered child per parent. Keep the newest.
            if test "$__meander_child_path[$i]" = "$path"
                if test "$seen" -lt "$__meander_child_seen[$i]"
                    set seen $__meander_child_seen[$i]
                end
            else
                if test "$__meander_child_seen[$i]" -gt "$seen"
                    set seen $__meander_child_seen[$i]
                    set path $__meander_child_path[$i]
                end
            end
        else
            set new_parent $new_parent "$__meander_child_parent[$i]"
            set new_path $new_path "$__meander_child_path[$i]"
            set new_seen $new_seen "$__meander_child_seen[$i]"
        end
        set i (math "$i + 1")
    end

    set -g __meander_child_parent $new_parent "$parent"
    set -g __meander_child_path $new_path "$path"
    set -g __meander_child_seen $new_seen "$seen"
end
