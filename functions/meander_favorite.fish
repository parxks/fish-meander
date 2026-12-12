function meander_favorite
    set -l action $argv[1]
    __meander_state_load

    switch "$action"
        case add
            set -l target $argv[2]
            test -n "$target"; or set target (pwd)
            set target (realpath -- "$target" 2>/dev/null)
            test -d "$target"; or begin
                echo "meander: not a directory: $target" >&2
                return 1
            end

            set -l dir (__meander_state_dir)
            command mkdir -p -- "$dir" 2>/dev/null; or begin
                echo "meander: cannot create state directory: $dir" >&2
                return 1
            end
            __meander_state_lock; or begin
                echo "meander: could not lock favorites state" >&2
                return 1
            end

            set -g __meander_favorites
            __meander_state_read_favorites
            if not contains -- "$target" $__meander_favorites
                set -g __meander_favorites $__meander_favorites "$target"
                __meander_state_write_favorites
                echo "Added favorite: $target"
            end

            __meander_state_unlock

        case remove
            set -l target $argv[2]
            test -n "$target"; or set target (pwd)
            set target (realpath -- "$target" 2>/dev/null)

            set -l dir (__meander_state_dir)
            command mkdir -p -- "$dir" 2>/dev/null; or return 1
            __meander_state_lock; or begin
                echo "meander: could not lock favorites state" >&2
                return 1
            end

            set -g __meander_favorites
            __meander_state_read_favorites
            set -l result
            for favorite in $__meander_favorites
                test "$favorite" = "$target"; or set result $result $favorite
            end
            set -g __meander_favorites $result
            __meander_state_write_favorites

            __meander_state_unlock

        case list
            set -g __meander_favorites
            __meander_state_read_favorites
            printf '%s\n' $__meander_favorites

        case jump
            command -q fzf; or begin
                echo "meander: fzf is required for favorite jump"
                return 1
            end

            set -g __meander_favorites
            __meander_state_read_favorites
            set -l selected (printf '%s\n' $__meander_favorites | fzf --prompt="Favorite > " --reverse)
            test -n "$selected"; or return 0
            cd -- "$selected"
            __meander_track (pwd)

        case '*'
            echo "Usage: meander favorite {add|remove|list|jump} [PATH]" >&2
            return 2
    end
end
