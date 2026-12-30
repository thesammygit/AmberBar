#!/bin/bash
source "$(dirname "$0")/env.sh"
kind=${1:-release}
flags=(-O)
if [[ "$kind" == preview ]]; then flags+=(-D PREVIEW); fi
dest=".build/$kind"
mkdir -p "$dest"
clang "${c_flags[@]}" -DAMBER_SERVICE -c Shared/Hardware.c -o "$dest/light.o"
swiftc "${swift_flags[@]}" "${flags[@]}" -import-objc-header Shared/Hardware.h -Xcc -DAMBER_SERVICE Shared/*.swift Helper/*.swift "$dest/light.o" -framework IOKit -o "$dest/helper"
codesign -s - -f --timestamp=none -o runtime -i local.magsafe.amber "$dest/helper"
hash=$(codesign -dvvv "$dest/helper" 2>&1 | sed -n 's/^CDHash=//p')
[[ ${#hash} == 40 ]]
echo "let helperHash = \"$hash\"" > "$dest/Identity.swift"
