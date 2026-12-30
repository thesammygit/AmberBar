#!/bin/bash
source "$(dirname "$0")/env.sh"
d="$PWD/.build/release"
test "$UID" -ne 0
cdhash() { codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p'; }
hash() { shasum -a 256 "$1" | awk '{print $1}'; }
clientHash=$(cdhash "$d/AmberBar.app")
serviceHash=$(cdhash "$d/helper")
[[ "$clientHash" =~ ^[0-9a-f]{40}$ && "$serviceHash" =~ ^[0-9a-f]{40}$ ]]
grep -F "$serviceHash" "$d/Identity.swift" >/dev/null
codesign --verify --strict "$d/helper"
codesign --verify --strict "$d/AmberBar.app"
plutil -lint Install/local.magsafe.amber.plist
if [[ ${1:-} != --check ]]; then
    if pgrep -x AmberBar >/dev/null; then echo 'Quit AmberBar before installing an update.' >&2; exit 1; fi
    "$d/AmberBar.app/Contents/MacOS/AmberBar" --check-device
fi
bundle=$(
    printf 'owner=%s\nbuild=%q\nsource=%q\n' "$UID" "$d" "$PWD/Install"
    printf 'clientHash=%s\nserviceHash=%s\n' "$clientHash" "$serviceHash"
    printf 'uninstallHash=%s\nremoveHash=%s\nplistHash=%s\n' "$(hash Install/Uninstall.command)" "$(hash Install/remove.sh)" "$(hash Install/local.magsafe.amber.plist)"
    cat Install/transaction.sh Install/Upgrade.sh
)
bash -n <<<"$bundle"
if [[ ${1:-} == --check ]]; then echo "Install preflight passed"; exit; fi
/usr/bin/osascript Install/authorize.applescript "$bundle"
open /Applications/AmberBar.app --args --panel
