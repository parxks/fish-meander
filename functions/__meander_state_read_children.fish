function __meander_state_read_children
    set -l file (__meander_state_dir)/children
    test -r "$file"; or return 0

    while read -l line
        test -z "$line"; and continue
        string match -q '#*' -- "$line"; and continue

        set -l fields (string split \t -- "$line")
        test (count $fields) -ge 3; or continue

        set -l parent (__meander_state_decode "$fields[2]")
        set -l path (__meander_state_decode "$fields[3]")
        __meander_state_child_upsert "$parent" "$path" "$fields[1]"
    end < "$file"
end
