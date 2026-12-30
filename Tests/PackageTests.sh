#!/bin/bash
# Inspect the final native installer. This never invokes an administrator prompt.
source "$(dirname "$0")/../script/env.sh"
pkg="${1:-$PWD/dist/AmberBar.pkg}"
if [[ ! -s "$pkg" ]]; then echo "FAIL: no standalone AmberBar installer"; exit 1; fi
scratch=$(mktemp -d "$PWD/.build/package-test.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
/usr/sbin/pkgutil --expand-full "$pkg" "$scratch/full"
scripts="$scratch/full/AmberBarCore.pkg/Scripts"
# The component archive can include a local account in its table of contents.
xar -f "$pkg" --dump-toc="$scratch/toc.xml"
if grep -E '<(user|uid|group|gid|inode|deviceno|ea)[ >]' "$scratch/toc.xml" |
    grep -vE '<(uid|gid|inode|deviceno)>0<|<user>root<|<group>wheel<' >/dev/null; then
    echo "FAIL installer contains machine-specific archive metadata"; exit 1
fi
mkdir "$scratch/archive"
xar -xf "$pkg" -C "$scratch/archive" AmberBarCore.pkg/Scripts
gzip -dc "$scratch/archive/AmberBarCore.pkg/Scripts" | cpio -itnv 2>/dev/null |
    awk '$3 != 0 || $4 != 0 || $NF ~ /\/\._/ {bad=1} END {exit bad || NR==0}'
grep -q 'auth="root"' "$scratch/full/AmberBarCore.pkg/PackageInfo"
cmp "$scripts/preinstall" Install/Package/preinstall.sh
for page in Welcome Finish; do cmp "$scratch/full/Resources/$page.html" "Install/Package/$page.html"; done
test -x "$scripts/postinstall"
test -x "$scripts/preinstall"
test -f "$scratch/full/Distribution"
grep -q 'hostArchitectures="arm64"' "$scratch/full/Distribution"
grep -q 'min="14.0"' "$scratch/full/Distribution"
for f in preinstall postinstall; do
    /bin/bash -n "$scripts/$f"
    if grep -Ew 'xcrun|xcodebuild|xcode-select|swiftc|swift|clang|make|git|curl|wget|python3|osascript|Terminal' "$scripts/$f"; then
        echo "Unexpected setup dependency in $f"; exit 1
    fi
done
for file in helper AmberBar.app/Contents/MacOS/AmberBar; do
    bin="$scripts/build/$file"
    test -x "$bin"
    cmp "$bin" ".build/release/$file"
    /usr/bin/codesign --verify --strict "$bin"
    [[ "$(lipo -archs "$bin")" == arm64 ]]
    if otool -L "$bin" | tail -n+2 | awk '{print $1}' | grep -vE '^(/usr/lib/|/System/Library/)'; then
        echo "Unexpected non-system dependency"; exit 1
    fi
    otool -l "$bin" | awk '$1=="minos" && $2=="14.0" {ok=1} END {exit !ok}'
    if /usr/bin/strings "$bin" | grep -E '/(Users|Volumes|private/var|opt/homebrew)/|[.]codex/' >/dev/null; then exit 1; fi
done
codesign --verify --strict "$scripts/build/AmberBar.app"
for binary in "$scripts/build/AmberBar.app" "$scripts/build/helper"; do
    hash=$(codesign -dvvv "$binary" 2>&1 | sed -n 's/^CDHash=//p')
    [[ ${#hash} == 40 ]]
    grep -F "$hash" "$scripts/postinstall" >/dev/null
done
for file in remove.sh local.magsafe.amber.plist; do
    cmp "Install/$file" "$scripts/Install/$file"
    hash=$(shasum -a 256 "$scripts/Install/$file" | awk '{print $1}')
    grep -F "$hash" "$scripts/postinstall" >/dev/null
done
(
    cd "$scratch/full"
    find . ! -type d | LC_ALL=C sort > "$scratch/files"
    diff -u - "$scratch/files" <<'FILES'
./AmberBarCore.pkg/PackageInfo
./AmberBarCore.pkg/Scripts/Install/local.magsafe.amber.plist
./AmberBarCore.pkg/Scripts/Install/remove.sh
./AmberBarCore.pkg/Scripts/build/AmberBar.app/Contents/Info.plist
./AmberBarCore.pkg/Scripts/build/AmberBar.app/Contents/MacOS/AmberBar
./AmberBarCore.pkg/Scripts/build/AmberBar.app/Contents/Resources/AmberBar.icns
./AmberBarCore.pkg/Scripts/build/AmberBar.app/Contents/_CodeSignature/CodeResources
./AmberBarCore.pkg/Scripts/build/helper
./AmberBarCore.pkg/Scripts/postinstall
./AmberBarCore.pkg/Scripts/preinstall
./Distribution
./Resources/Finish.html
./Resources/Welcome.html
FILES
    test -z "$(find . -type l)"
)
echo "PASS installer structure, signatures, target architecture, dependency and privacy checks"
if [[ $# == 2 ]]; then
    bash Tests/PackageInstallTests.sh "$scripts" "$2"
fi
