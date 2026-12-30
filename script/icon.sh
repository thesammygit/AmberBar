#!/bin/bash
source "$(dirname "$0")/env.sh"
mkdir -p .build/AmberBar.iconset
swiftc "${swift_flags[@]}" script/Icon.swift -o .build/icon
.build/icon .build/AmberBar.iconset
iconutil -c icns .build/AmberBar.iconset -o .build/AmberBar.icns
