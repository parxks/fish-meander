function __meander_state_unlock
    command rmdir -- (__meander_state_dir)/state.lock 2>/dev/null
end
