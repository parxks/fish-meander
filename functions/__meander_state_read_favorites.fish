function __meander_state_read_favorites
    set -l file (__meander_state_dir)/favorites
    test -r "$file"; or return 0

    while read -l line
        test -z "$line"; and continue
        string match -q '#*' -- "$line"; and continue

        set -l path (__meander_state_decode "$line")
        test -n "$path"; or continue
        if not contains -- "$path" $__meander_favorites
            set -g __meander_favorites $__meander_favorites "$path"
        end
    end < "$file"
end
