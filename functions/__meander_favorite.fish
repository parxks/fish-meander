function __meander_favorite
    set -l target (realpath -- "$argv[1]" 2>/dev/null)
    test -n "$target"; or return 1

    __meander_state_load
    contains -- "$target" $__meander_favorites
end
