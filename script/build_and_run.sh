#!/bin/bash
source "$(dirname "$0")/env.sh"
mode=${1:-run}
case "$mode" in run|--debug|--logs|--telemetry|--verify) ;; *) echo "Choose run, --debug, --logs, --telemetry or --verify"; exit 2;; esac
app="$PWD/.build/release/AmberBar.app"
if [[ -d /Applications/AmberBar.app ]]; then
    app=/Applications/AmberBar.app
    echo 'Using the approved installed build. Rebuilding with a different signature needs a new helper approval.'
else
    ./script/icon.sh
    ./script/service.sh
    ./script/app.sh
fi
if [[ "$mode" == --debug ]]; then exec lldb -- "$app/Contents/MacOS/AmberBar"; fi
if pgrep -x AmberBar >/dev/null; then
    open "$app"
else
    open -n "$app" --args --panel
fi
case "$mode" in
    --logs) /usr/bin/log stream --level info --predicate 'process == "AmberBar"' ;;
    --telemetry) /usr/bin/log stream --level info --predicate 'subsystem == "local.amberbar.monitor"' ;;
    --verify)
        sleep 2
        pgrep -x AmberBar
        if [[ "$app" == /Applications/* ]]; then "$app/Contents/MacOS/AmberBar" --status; fi
        ;;
esac
