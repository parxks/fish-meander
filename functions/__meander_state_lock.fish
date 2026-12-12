function __meander_state_lock
    set -l dir (__meander_state_dir)
    command mkdir -p -- "$dir" 2>/dev/null; or return 1

    set -l lock "$dir/state.lock"
    set -l attempts 0

    while true
        if command mkdir -- "$lock" 2>/dev/null
            return 0
        end

        set attempts (math "$attempts + 1")

        # A writer should hold the lock for only a few milliseconds. If it has
        # been around longer than this, it was almost certainly left by a
        # killed shell; reclaim it once instead of blocking the prompt forever.
        if test "$attempts" -ge 50
            command rmdir -- "$lock" 2>/dev/null
            command mkdir -- "$lock" 2>/dev/null; and return 0
            return 1
        end

        command sleep 0.01
    end
end
