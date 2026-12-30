#!/bin/bash
source "$(dirname "$0")/env.sh"
kind=${1:-release}
dest=".build/$kind"
app="$dest/AmberBar.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Resources/Info.plist "$app/Contents/"
if [[ -e .build/AmberBar.icns ]]; then cp .build/AmberBar.icns "$app/Contents/Resources/"; fi
flags=(-O)
if [[ "$kind" == preview ]]; then
    flags=(-Onone -D PREVIEW Tests/Integration/Preview.swift)
    /usr/bin/plutil -replace CFBundleIdentifier -string local.amberbar.previewapp "$app/Contents/Info.plist"
fi
if [[ ! -f $dest/Identity.swift ]]; then ./script/service.sh "$kind"; fi
clang "${c_flags[@]}" -c Shared/Hardware.c -o "$dest/read.o"
swiftc "${swift_flags[@]}" "${flags[@]}" -import-objc-header Shared/Hardware.h Shared/*.swift App/*.swift Models/*.swift Stores/*.swift Services/*.swift Views/*.swift "$dest/Identity.swift" "$dest/read.o" -framework IOKit -o "$app/Contents/MacOS/AmberBar"
codesign -f -s - --timestamp=none -o runtime "$app"
codesign --verify --strict "$app"
