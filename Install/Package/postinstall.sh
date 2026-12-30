#!/bin/bash
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
test "$UID" -eq 0
test "$3" = /
owner=$(stat -f %u /dev/console)
test "$owner" -ge 501
base=$(cd "$(dirname "$0")" && pwd)
build="$base/build"
source="$base/Install"
