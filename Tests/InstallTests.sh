#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
for failure in replace bootstrap verify success; do
(
    d=$(mktemp -d "$PWD/.build/fixture.XXXXXX")
    trap 'rm -rf "$d"' EXIT
    mkdir -p "$d/bundle" "$d/backup"
    app="$d/installed.app"; helper="$d/helper"; job="$d/job"; dir="$d/state"; stage="$d/bundle"; backup="$d/backup"
    echo original > "$helper"; echo old > "$job"
    cp "$helper" "$backup/helper"; cp "$job" "$backup/job"
    echo new > "$stage/helper"; echo new > "$stage/job"
    mkdir "$stage/app" "$stage/data"
    wasLoaded=1; wasDisabled=0
    start(){ if [[ "$failure" == "bootstrap" && "$(cat "$helper")" == "new" ]]; then return 1; fi; echo running > "$d/status"; }
    stop(){ echo stopped > "$d/status"; }
    verify(){ [[ "$failure" != "verify" ]]; }
    enableJob(){ :; }
    disableJob(){ :; }
    if [[ "$failure" == replace ]]; then mv "$stage/job" "$stage/missing"; fi
    source Install/transaction.sh
    if migrate 2>"$d/output"; then
        test "$failure" = success
        test "$(cat "$helper")" = new && test -d "$app"
    else
        test "$failure" != success
        test "$(cat "$helper")" = original
        test "$(cat "$job")" = old
        test ! -e "$dir"
        test ! -e "$app"
    fi
    test "$(cat "$d/status")" = running
    echo "PASS $failure"
)
done
for failure in verify success; do
(
    d=$(mktemp -d "$PWD/.build/fixture.XXXXXX")
    trap 'rm -rf "$d"' EXIT
    app="$d/app"; helper="$d/helper"; job="$d/job"; dir="$d/state"; stage="$d/bundle"; backup="$d/backup"
    mkdir -p "$app" "$dir" "$stage/app" "$stage/data" "$backup"
    touch "$helper" "$job" "$stage/helper" "$stage/job" "$backup/helper" "$backup/job"
    echo 'previous' > "$app/version"
    echo 'current' > "$stage/app/version"
    echo night > "$dir/state"
    echo night > "$stage/data/state"
    wasLoaded=1; wasDisabled=0; updating=1
    start(){ echo running > "$d/status"; }
    stop(){ echo stopped > "$d/status"; }
    verify(){ test "$failure" != verify; }
    enableJob(){ :; }
    source Install/transaction.sh
    if migrate 2>"$d/output"; then
        test "$failure" = success
        test "$(cat "$app/version")" = current
    else
        test "$failure" = verify
        test "$(cat "$app/version")" = previous
    fi
    test "$(cat "$dir/state")" = night
    test "$(cat "$d/status")" = running
    echo "PASS update $failure"
)
done
for failure in verify success; do
(
    d=$(mktemp -d "$PWD/.build/fixture.XXXXXX")
    trap 'rm -rf "$d"' EXIT
    app="$d/app"; helper="$d/helper"; job="$d/job"; dir="$d/state"; stage="$d/bundle"; backup="$d/backup"
    mkdir -p "$stage/app" "$stage/data" "$backup"
    touch "$stage/helper" "$stage/job"
    echo apple > "$stage/data/state"
    wasLoaded=0; wasDisabled=0; updating=0; fresh=1
    start(){ echo running > "$d/status"; }
    stop(){ echo stopped > "$d/status"; }
    verify(){ test "$failure" != verify; }
    enableJob(){ :; }
    source Install/transaction.sh
    if migrate 2>"$d/output"; then
        test "$failure" = success
        test "$(cat "$dir/state")" = apple
        test -f "$helper" && test -f "$job" && test -d "$app"
    else
        test "$failure" = verify
        test ! -e "$helper"
        test ! -e "$job"
        test ! -e "$app"
        test ! -e "$dir"
    fi
    echo "PASS fresh install $failure"
)
done
