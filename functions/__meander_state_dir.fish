function __meander_state_dir
    if set -q MEANDER_STATE_DIR; and test -n "$MEANDER_STATE_DIR"
        printf '%s\n' "$MEANDER_STATE_DIR"
        return 0
    end

    set -l base $XDG_STATE_HOME
    test -n "$base"; or set base $HOME/.local/state

    printf '%s\n' "$base/fish/meander"
end
