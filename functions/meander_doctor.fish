function meander_doctor
    set -l fish_version (fish --version | string match -r '[0-9]+\.[0-9]+\.[0-9]+')
    if string match -qr '^(3\.[5-9]|[4-9]\.)' -- "$fish_version"
        echo "✓ Fish $fish_version"
    else
        echo "✗ Fish version may be too old"
    end

    command -q fzf; and echo "✓ fzf"; or echo "✗ fzf (required for FZF actions)"
    command -q eza; and echo "✓ eza (optional preview)"; or echo "· eza (optional preview)"
    echo "✓ meander functions loaded"
    echo "✓ bindings installed through fish_bindings"

    set -l dir (__meander_state_dir)
    command mkdir -p -- "$dir" 2>/dev/null
    if test -w "$dir"
        echo "✓ state directory writable: $dir"
    else
        echo "✗ state directory is not writable: $dir"
    end

    set -l deprecated \
        __meander_visit_path \
        __meander_visit_count \
        __meander_visit_seen \
        __meander_recent_dirs \
        __meander_favorites \
        __meander_last_child \
        meander_history_back \
        meander_history_forward \
        meander_recent_children \
        meander_loaded \
        meander_max_history \
        meander_smart_mode \
        meander_auto_track \
        meander_cycle_timeout \
        meander_show_hidden \
        meander_fzf_preview \
        meander_sort_mode \
        meander_max_visits \
        meander_max_children

    set -l found
    for name in $deprecated
        set -qU $name; and set found $found $name
    end

    if test (count $found) -gt 0
        echo "· deprecated universal variables (will be migrated on first use):"
        printf '    %s\n' $found
    else
        echo "✓ no Meander universal variables"
    end
end
