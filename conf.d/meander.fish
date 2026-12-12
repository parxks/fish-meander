# fish-meander
# Configuration and key bindings.

if not set -q meander_cycle_timeout
    set -g meander_cycle_timeout 15
end

if not set -q meander_show_hidden
    set -g meander_show_hidden false
end

if not set -q meander_fzf_preview
    set -g meander_fzf_preview true
end

if not set -q meander_sort_mode
    set -g meander_sort_mode intelligent
end

# Optional user configuration. This replaces the universal variables used by
# older Meander versions. Migration writes this file automatically when needed.
set -l __meander_config_file $__fish_config_dir/meander/config.fish
test -r "$__meander_config_file"; and source "$__meander_config_file"

# Fish calls this event when the commandline is accepted.
function __meander_accept --on-event fish_preexec
    meander_clear
end

# Reset Meander state whenever the user returns to a prompt after execution.
function __meander_postexec_reset --on-event fish_postexec
    meander_clear
end

# Persist batched navigation changes at safe boundaries, not on every keypress.
function __meander_flush_state --on-event fish_prompt
    __meander_state_save
end

function __meander_flush_state_exit --on-event fish_exit
    __meander_state_save
end

function __meander_install_bindings --on-event fish_bindings
    bind alt-up meander_up
    bind alt-down meander_down
    bind alt-shift-down meander_fzf_down
    bind alt-left prevd
    bind alt-right nextd
end

__meander_install_bindings
