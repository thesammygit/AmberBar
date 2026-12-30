#!/bin/bash
source "$(dirname "$0")/env.sh"
clang "${c_flags[@]}" Tests/ResourceSample.c -o .build/resource
app=$(pgrep -x AmberBar)
helper=$(launchctl print system/local.magsafe.amber | awk '/^[[:space:]]*pid = /{print $3; exit}')
test -n "$app"
test -n "$helper"
date
.build/resource "$app" "$helper" 600 | tee .build/resources.txt
date
