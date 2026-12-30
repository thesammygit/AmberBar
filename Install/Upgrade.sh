#!/bin/bash
# Read as text by the local setup tool, with the signed build identifiers pinned
# in the invocation. Run with administrator privileges only for this transaction.
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
umask 022
test "$UID" = 0
test "$owner" -gt 0
name=local.magsafe.amber
app=/Applications/AmberBar.app
dir=/Library/PrivilegedHelperTools/local.amberbar
helper=/Library/PrivilegedHelperTools/$name
job=/Library/LaunchDaemons/$name.plist
updating=0
fresh=0
if [[ -d "$app" && -d "$dir" && ! -L "$dir" && ! -L "$app" ]]; then
    for f in "$dir" "$dir/state" "$dir/client" "$job" "$helper" "$app"; do
        test ! -L "$f"
        test "$(stat -f %u "$f")" = 0
    done
    oldHash=$(cat "$dir/client")
    [[ "$oldHash" =~ ^[0-9a-f]{40}$ ]]
    codesign --verify --strict -R="cdhash H\"$oldHash\"" "$app"
    codesign --verify --strict -R='identifier "local.magsafe.amber"' "$helper"
    test "$(plutil -extract ProgramArguments.1 raw "$job")" = "$owner"
    test "$(plutil -extract ProgramArguments.2 raw "$job")" = "$oldHash"
    test -f "$dir/state"
    updating=1
else
    for each in "$app" "$dir" "$job" "$helper"; do
        if [[ -L "$each" || -e "$each" ]]; then echo "Already present: $each" >&2; exit 1; fi
    done
    fresh=1
fi
digest() {
    local actual
    actual=$(shasum -a 256 "$1" | awk '{print $1}')
    if [[ "$actual" != "$2" ]]; then echo "Unexpected file: $1" >&2; return 1; fi
}
if [[ ! -d /Library/PrivilegedHelperTools ]]; then
    install -d -o root -g wheel -m 755 /Library/PrivilegedHelperTools
fi
work=$(mktemp -d /Library/PrivilegedHelperTools/.amberbar.XXXXXXXX)
stage="$work/stage"
backup="$work/backup"
keep=0
trap 'if [[ "$keep" == 0 ]]; then rm -rf "$work"; fi' EXIT
mkdir "$stage" "$backup"
mkdir -p "$stage/data" "$stage/app/Contents/"{MacOS,Resources,_CodeSignature}
if [[ "$updating" == 1 ]]; then
    cp -p "$helper" "$backup/helper"
    cp -p "$job" "$backup/job"
fi
install -m 755 "$build/helper" "$stage/helper"
codesign --verify --strict -R="cdhash H\"$serviceHash\"" "$stage/helper"
for f in Info.plist Resources/AmberBar.icns _CodeSignature/CodeResources; do
    install -m 644 "$build/AmberBar.app/Contents/$f" "$stage/app/Contents/$f"
done
install -m 755 "$build/AmberBar.app/Contents/MacOS/AmberBar" "$stage/app/Contents/MacOS/AmberBar"
mv "$stage/app" "$stage/AmberBar.app"
codesign --verify --strict -R="cdhash H\"$clientHash\"" "$stage/AmberBar.app"
mv "$stage/AmberBar.app" "$stage/app"
install -m 755 "$source/Uninstall.command" "$stage/data/Uninstall AmberBar.command"
install -m 700 "$source/remove.sh" "$stage/data/remove.sh"
digest "$stage/data/Uninstall AmberBar.command" "$uninstallHash"
digest "$stage/data/remove.sh" "$removeHash"
install -m 644 "$source/$name.plist" "$stage/job"
digest "$stage/job" "$plistHash"
sed -i '' -e "s/OWNER_UID/$owner/" -e "s/CLIENT_HASH/$clientHash/" "$stage/job"
plutil -lint "$stage/job"
printf '%s\n' "$clientHash" > "$stage/data/client"
wasLoaded=0; wasDisabled=0
if launchctl print "system/$name" >/dev/null 2>&1; then wasLoaded=1; fi
if launchctl print-disabled system | grep -F '"local.magsafe.amber" => disabled' >/dev/null; then wasDisabled=1; fi
if [[ "$updating" == 1 ]]; then
    test "$wasLoaded" == 1
    mode=$(cat "$dir/state")
    case "$mode" in night|apple|solid|off) ;; *) exit 1;; esac
else
    test "$wasLoaded" == 0
    mode=apple
fi
printf '%s\n' "$mode" > "$stage/data/state"
chmod 600 "$stage/data/state"
start(){ launchctl bootstrap system "$job"; }
stop(){
    if launchctl print "system/$name" >/dev/null 2>&1; then launchctl bootout "system/$name" || return 1; fi
}
enableJob(){ if [[ "$wasDisabled" == 1 ]]; then launchctl enable "system/$name"; fi; }
disableJob(){ launchctl disable "system/$name"; }
verify(){
    local check
    sleep 1
    for retry in 1 2 3; do
        if check=$(/usr/bin/sudo -n -H -u "#$owner" "$app/Contents/MacOS/AmberBar" --status); then
            echo "$check"
            if [[ "$check" == "mode=$mode "* ]]; then return 0; fi
        fi
        sleep 2
    done
    return 1
}
keep=1
if migrate; then
    keep=0
    echo "AmberBar installed. Verified connection as the signed-in user."
else
    result=$?
    if [[ "$result" == 1 ]]; then keep=0; fi
    exit "$result"
fi
