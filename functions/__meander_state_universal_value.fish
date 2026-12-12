function __meander_state_universal_value
    set -l name $argv[1]
    test -n "$name"; or return 1

    set -l in_universal 0
    for line in (set --show "$name")
        if string match -q '*set in universal scope*' -- "$line"
            set in_universal 1
            continue
        end

        if test "$in_universal" = 1
            set -l value (string replace -r '^\$[^:]+\[[0-9]+\]: \|(.*)\|$' '$1' -- "$line")
            printf '%s\n' "$value"
            return 0
        end
    end

    return 1
end
