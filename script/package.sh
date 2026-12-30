#!/bin/bash
# Build a self-contained installer on the developer Mac.
source "$(dirname "$0")/env.sh"
if [[ $# == 0 ]]; then
    ./script/icon.sh
    ./script/service.sh
    ./script/app.sh
elif [[ $# != 1 || "$1" != --reuse-build ]]; then
    echo 'Usage: script/package.sh [--reuse-build]' >&2
    exit 2
fi
./script/install.sh --check
export COPYFILE_DISABLE=1
work=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$work"' EXIT
scripts="$work/Scripts"
d="$PWD/.build/release"
mkdir -p "$scripts/build" "$scripts/Install" "$work/resources" dist
ditto --norsrc --noextattr --noacl "$d/AmberBar.app" "$scripts/build/AmberBar.app"
install -m 755 "$d/helper" "$scripts/build/helper"
install -m 644 Install/remove.sh Install/local.magsafe.amber.plist "$scripts/Install/"
install -m 755 Install/Package/preinstall.sh "$scripts/preinstall"
cdhash() { codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p'; }
hash() { shasum -a 256 "$1" | awk '{print $1}'; }
{
    cat Install/Package/postinstall.sh
    printf '\nclientHash=%s\nserviceHash=%s\n' "$(cdhash "$d/AmberBar.app")" "$(cdhash "$d/helper")"
    printf 'removeHash=%s\nplistHash=%s\n' "$(hash Install/remove.sh)" "$(hash Install/local.magsafe.amber.plist)"
    cat Install/transaction.sh Install/Upgrade.sh Install/Package/launch.sh
} > "$scripts/postinstall"
chmod 755 "$scripts/postinstall"
version=$(plutil -extract CFBundleShortVersionString raw "$d/AmberBar.app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
sed "s/APP_VERSION/$version/" Install/Package/Distribution.xml > "$work/Distribution.xml"
install -m 644 Install/Package/{Welcome,Finish}.html "$work/resources/"
pkgbuild --nopayload --scripts "$scripts" --identifier local.amberbar.installer \
    --version "$version" --install-location / "$work/component.pkg"
# pkgbuild otherwise records the developer's username on the Scripts entry.
# Keep the generated PackageInfo and give all embedded files generic ownership.
mkdir "$work/component"
xar -xf "$work/component.pkg" -C "$work/component" PackageInfo
(
    cd "$scripts"
    /usr/bin/tar --format=odc --uid 0 --gid 0 --no-xattrs --no-mac-metadata \
        --no-acls --no-fflags -cf - . | gzip -n > "$work/component/Scripts"
)
(
    cd "$work/component"
    xar -cf "$work/AmberBarCore.pkg" --distribution --compression none PackageInfo Scripts
)
productbuild --distribution "$work/Distribution.xml" --resources "$work/resources" \
    --package-path "$work" "$work/AmberBar.pkg"
bash Tests/PackageTests.sh "$work/AmberBar.pkg" "$scripts"
install -m 644 "$work/AmberBar.pkg" dist/AmberBar.pkg
echo "Built dist/AmberBar.pkg ($version) for local sharing. No Developer ID signature or notarization."
