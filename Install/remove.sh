#!/bin/bash
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
name=local.magsafe.amber
app=/Applications/AmberBar.app
dir=/Library/PrivilegedHelperTools/local.amberbar
job=/Library/LaunchDaemons/$name.plist
helper=/Library/PrivilegedHelperTools/$name
test "$UID" -eq 0
test -f "$dir/state"
test ! -L "$app"
if [[ -d "$app" ]]; then
    codesign --verify --strict -R="cdhash H\"$(cat "$dir/client")\"" "$app"
fi
if launchctl print "system/$name" >/dev/null 2>&1; then
    launchctl bootout "system/$name"
fi
if ! "$helper" restore; then
    launchctl bootstrap system "$job"
    echo 'Could not confirm handoff. The helper is still installed.' >&2
    exit 1
fi
rm -f "$helper" "$job" "$dir/state" "$dir/client" "$dir/remove.sh" "$dir/Uninstall AmberBar.command"
if [[ -d "$app" ]]; then rm -rf "$app"; fi
rmdir "$dir"
