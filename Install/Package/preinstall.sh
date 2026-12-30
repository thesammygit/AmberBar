#!/bin/bash
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
test "$UID" -eq 0
test "$3" = /
test "$(uname -m)" = arm64
test "$(sw_vers -productVersion | cut -d. -f1)" -ge 14
owner=$(stat -f %u /dev/console)
if [[ "$owner" -lt 501 ]]; then echo 'Install while logged in to the account that will use AmberBar.' >&2; exit 1; fi
if pgrep -x AmberBar >/dev/null; then echo 'Quit AmberBar before installing.' >&2; exit 1; fi
base=$(cd "$(dirname "$0")" && pwd)
# Confirm the controller exists without writing any hardware setting.
"$base/build/AmberBar.app/Contents/MacOS/AmberBar" --check-device
