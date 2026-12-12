function __meander_state_migrate_config
    set -l config_dir $__fish_config_dir/meander
    set -l file "$config_dir/config.fish"
    set -l keys \
        meander_cycle_timeout \
        meander_show_hidden \
        meander_fzf_preview \
        meander_sort_mode \
        meander_max_visits \
        meander_max_children

    set -l lines
    for key in $keys
        set -qU $key; or continue
        set -l value (__meander_state_universal_value $key)
        test -n "$value"; or continue

        # An existing config file is authoritative. Only append keys it does not
        # already set; never let a stale universal value override the file.
        if test -e "$file"; and command grep -qE -- "^[[:space:]]*set[[:space:]].*[[:space:]]$key([[:space:]]|\$)" "$file"
            continue
        end

        set -g $key $value
        set lines $lines "set -g "(string escape -- $key)" "(string escape -- $value)
    end

    test (count $lines) -gt 0; or return 0

    command mkdir -p -- "$config_dir" 2>/dev/null; or return 1
    set -l tmp "$file.tmp.$fish_pid"
    begin
        if test -e "$file"
            command cat -- "$file"
        end
        printf '%s\n' $lines
    end > "$tmp"
    command mv -f -- "$tmp" "$file"
end
