function __meander_state_write_favorites
    set -l dir (__meander_state_dir)
    set -l tmp "$dir/favorites.tmp.$fish_pid"

    begin
        printf '# meander favorites v1\n'
        for favorite in $__meander_favorites
            printf '%s\n' (__meander_state_encode "$favorite")
        end
    end > "$tmp"

    command mv -f -- "$tmp" "$dir/favorites"
end
