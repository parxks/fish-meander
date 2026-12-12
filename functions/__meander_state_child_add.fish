function __meander_state_child_add
    __meander_state_child_upsert $argv[1] $argv[2] $argv[3]
    set -g __meander_state_dirty 1
end
