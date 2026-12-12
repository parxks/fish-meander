function meander_config
    set -l file $__fish_config_dir/meander/config.fish
    set -l keys \
        meander_cycle_timeout \
        meander_show_hidden \
        meander_fzf_preview \
        meander_sort_mode \
        meander_max_visits \
        meander_max_children

    switch "$argv[1]"
        case set
            set -l key $argv[2]
            set -l value $argv[3]
            contains -- "$key" $keys; or begin
                echo "meander: unknown config key '$key'" >&2
                return 2
            end
            test -n "$value"; or begin
                echo "Usage: meander config set KEY VALUE" >&2
                return 2
            end

            set -g $key $value
            set -l dir (path dirname -- "$file")
            command mkdir -p -- "$dir" 2>/dev/null; or return 1
            set -l tmp "$file.tmp.$fish_pid"

            begin
                for name in $keys
                    if set -q $name
                        printf 'set -g %s %s\n' (string escape -- $name) (string escape -- $$name)
                    end
                end
            end > "$tmp"
            command mv -f -- "$tmp" "$file"

        case path
            printf '%s\n' "$file"

        case '*'
            echo "config file: $file"
            for name in $keys
                if set -q $name
                    printf 'set -g %s %s\n' (string escape -- $name) (string escape -- $$name)
                end
            end
    end
end
