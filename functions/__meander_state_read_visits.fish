function __meander_state_read_visits
    set -l file (__meander_state_dir)/visits
    test -r "$file"; or return 0

    while read -l line
        test -z "$line"; and continue
        string match -q '#*' -- "$line"; and continue

        set -l fields (string split \t -- "$line")
        test (count $fields) -ge 3; or continue

        set -l path (__meander_state_decode "$fields[3]")
        __meander_state_visit_upsert "$path" "$fields[1]" "$fields[2]"
    end < "$file"
end
