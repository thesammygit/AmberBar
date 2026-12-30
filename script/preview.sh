#!/bin/bash
source "$(dirname "$0")/env.sh"
d="$PWD/.build/preview"
if [[ ${1:-build} == build ]]; then
  ./script/service.sh preview
  swiftc "${swift_flags[@]}" -D PREVIEW -O Shared/*.swift Services/LightClient.swift "$d/Identity.swift" Tests/Integration/main.swift -o "$d/client"
  codesign -s - -f --timestamp=none -o runtime -i local.amberbar.client "$d/client"
  cp "$d/client" "$d/alternate"
  codesign -s - -f --timestamp=none -o runtime -i local.amberbar.alternate "$d/alternate"
  exit 0
fi
apphash=$(codesign -dvvv "$d/client" 2>&1 | sed -n 's/^CDHash=//p')
[[ ${#apphash} == 40 && $UID -ne 0 ]]
name=local.amberbar.preview
target="gui/$UID"
cat > "$d/test.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Label</key><string>$name</string>
<key>MachServices</key><dict><key>$name</key><true/></dict>
<key>ProgramArguments</key><array><string>$d/helper</string><string>$UID</string><string>$apphash</string><string>$d/choice</string></array>
<key>RunAtLoad</key><true/>
<key>StandardErrorPath</key><string>$d/errors</string>
</dict></plist>
PLIST
launchctl bootstrap "$target" "$d/test.plist"
trap 'launchctl bootout "$target/$name"' EXIT
"$d/client" apple
"$d/client" night
"$d/client" apple
"$d/alternate" refused
launchctl kickstart -k "$target/$name"
"$d/client" night
"$d/client" apple
