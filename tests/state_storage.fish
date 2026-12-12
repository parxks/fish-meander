#!/usr/bin/env fish

set -g root (realpath (path dirname (path dirname (status filename))))
set -g tmp (mktemp -d /tmp/meander-tests.XXXXXX)
set -g MEANDER_STATE_DIR $tmp/state
set -g failures 0

for file in $root/functions/*.fish
    source $file
end

set -g meander_cycle_timeout 15
set -g meander_show_hidden false
set -g meander_fzf_preview true
set -g meander_sort_mode intelligent

function cleanup --on-event fish_exit
    command rm -rf -- $tmp
end

function check --argument-names label actual expected
    if test "$actual" = "$expected"
        echo "ok: $label"
    else
        echo "FAIL: $label (expected [$expected], got [$actual])"
        set -g failures (math "$failures + 1")
    end
end

function clear_memory
    set -g __meander_visit_path
    set -g __meander_visit_count
    set -g __meander_visit_seen
    set -g __meander_child_parent
    set -g __meander_child_path
    set -g __meander_child_seen
    set -g __meander_favorites
    set -e __meander_state_loaded
    set -g __meander_state_dirty 0
end

function reset_state
    command rm -rf -- $MEANDER_STATE_DIR
    clear_memory
end

function visit_count_for --argument-names path
    set -l i 1
    while test $i -le (count $__meander_visit_path)
        if test "$__meander_visit_path[$i]" = "$path"
            echo $__meander_visit_count[$i]
            return 0
        end
        set i (math "$i + 1")
    end
    echo 0
end

# Tracking, batching, saving, and reloading.
reset_state
command mkdir -p -- $tmp/d1 $tmp/d2
__meander_track $tmp/d1
__meander_track $tmp/d1
__meander_track $tmp/d2
check "tracking marks state dirty" "$__meander_state_dirty" 1
__meander_state_save
check "save clears dirty flag" "$__meander_state_dirty" 0
clear_memory
__meander_state_load
check "reloads visit records" (count $__meander_visit_path) 2
check "reloads visit count" (visit_count_for $tmp/d1) 2

# Paths that need reversible encoding.
reset_state
set -l space_dir "$tmp/space dir"
set -l percent_dir "$tmp/percent%20dir"
set -l tab_dir "$tmp/tab"(printf '\t')"dir"
command mkdir -p -- "$space_dir" "$percent_dir" "$tab_dir"
__meander_track "$space_dir"
__meander_track "$percent_dir"
__meander_track "$tab_dir"
__meander_state_save
clear_memory
__meander_state_load
check "round-trips spaces" (contains -- "$space_dir" $__meander_visit_path; and echo yes; or echo no) yes
check "round-trips percent" (contains -- "$percent_dir" $__meander_visit_path; and echo yes; or echo no) yes
check "round-trips tabs" (contains -- "$tab_dir" $__meander_visit_path; and echo yes; or echo no) yes

# Favorites are file-backed and de-duplicated.
reset_state
command mkdir -p -- $tmp/fav1 $tmp/fav2
meander_favorite add $tmp/fav1 >/dev/null
meander_favorite add $tmp/fav2 >/dev/null
meander_favorite add $tmp/fav1 >/dev/null
check "favorites de-duplicate" (count $__meander_favorites) 2
meander_favorite remove $tmp/fav1 >/dev/null
check "favorites remove" (count $__meander_favorites) 1

# Ordering: last child, then favorite, then frequency.
reset_state
set -l parent $tmp/parent
command mkdir -p -- $parent/alpha $parent/beta $parent/gamma
__meander_track $parent/alpha
__meander_track $parent/alpha
__meander_track $parent/beta
__meander_state_save
meander_favorite add $parent/gamma >/dev/null
set -l ordered (cd $parent; __meander_sort_children alpha beta gamma)
check "last child sorts first" $ordered[1] beta
check "favorite sorts next" $ordered[2] gamma

# Pruning keeps the store bounded and keeps the newest records.
reset_state
set -g meander_max_visits 3
command mkdir -p -- $tmp/prune1 $tmp/prune2 $tmp/prune3 $tmp/prune4 $tmp/prune5
for i in 1 2 3 4 5
    __meander_track $tmp/prune$i
end
__meander_state_save
clear_memory
__meander_state_load
check "prunes to configured maximum" (count $__meander_visit_path) 3
check "prune keeps newest" (contains -- $tmp/prune5 $__meander_visit_path; and echo yes; or echo no) yes
check "prune drops oldest" (contains -- $tmp/prune1 $__meander_visit_path; and echo yes; or echo no) no

# Migration from the old universal-variable layout.
reset_state
command mkdir -p -- $tmp/legacy_a $tmp/legacy_b $tmp/legacy_c
set -g __meander_visit_path $tmp/legacy_a $tmp/legacy_b
set -g __meander_visit_count 4 2
set -g __meander_recent_dirs $tmp/legacy_b $tmp/legacy_c
set -g __meander_favorites $tmp/legacy_a
set -g meander_cycle_timeout 42
__meander_state_load
check "migrates visit paths" (count $__meander_visit_path) 3
check "migrates visit counts" (visit_count_for $tmp/legacy_a) 4
check "migrates recent-only path" (visit_count_for $tmp/legacy_c) 1
check "migrates favorites" (count $__meander_favorites) 1
check "migrates config value" $meander_cycle_timeout 42
set -g meander_cycle_timeout 15

# Concurrent writers must leave a parseable file with no duplicate paths.
set -l concurrent_state $tmp/concurrent
command rm -rf -- $concurrent_state
for i in (seq 1 8)
    command mkdir -p -- $tmp/concurrent_dirs/d$i
end
for worker in (seq 1 6)
    env \
        HOME=$tmp/home \
        XDG_CONFIG_HOME=$tmp/home/.config \
        XDG_STATE_HOME=$tmp/home/.local/state \
        XDG_DATA_HOME=$tmp/home/.local/share \
        MEANDER_STATE_DIR=$concurrent_state \
        MEANDER_TEST_ROOT=$root \
        MEANDER_TEST_DIRS=$tmp/concurrent_dirs \
        fish -c '
            for file in $MEANDER_TEST_ROOT/functions/*.fish
                source $file
            end
            __meander_state_load
            for i in (seq 1 8)
                __meander_track $MEANDER_TEST_DIRS/d$i
            end
            __meander_state_save
        ' &
end
wait
set -l concurrent_rows (command grep -vc '^#' $concurrent_state/visits)
set -l concurrent_dupes (command grep -v '^#' $concurrent_state/visits | command cut -f3 | command sort | command uniq -d | command wc -l)
check "concurrent writes remain parseable" $concurrent_rows 8
check "concurrent writes have no duplicate paths" $concurrent_dupes 0

if test $failures -eq 0
    echo "all tests passed"
    exit 0
end

echo "$failures test(s) failed"
exit 1
