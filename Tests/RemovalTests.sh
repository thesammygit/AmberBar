#!/bin/bash
# Create a throwaway layout and stand in for launchd and real hardware.
set -eu
cd "$(dirname "$0")/.."
dir=$(mktemp -d /private/tmp/amberbar-uninstall.XXXXXX)
trap 'rm -rf "$dir"' EXIT
mkdir -p "$dir/Applications" "$dir/Library/PrivilegedHelperTools/local.amberbar" "$dir/Library/LaunchDaemons"
cp -R .build/release/AmberBar.app "$dir/Applications/"
d="$dir/Library/PrivilegedHelperTools/local.amberbar"
codesign -dvvv "$dir/Applications/AmberBar.app" 2>&1 | sed -n 's/^CDHash=//p' > "$d/client"
touch "$d/state" "$d/remove.sh" "$d/Uninstall AmberBar.command" "$dir/Library/LaunchDaemons/local.magsafe.amber.plist"
cat > "$dir/Library/PrivilegedHelperTools/local.magsafe.amber" <<'RESTORE'
#!/bin/bash
test "$1" == restore || exit 1
echo restored
RESTORE
chmod +x "$dir/Library/PrivilegedHelperTools/local.magsafe.amber"
{ echo 'launchctl(){ echo "test launchctl $1"; }'
  sed -e "s|=/Applications/|=$dir/Applications/|g" -e "s|=/Library/|=$dir/Library/|g" -e '/^test "\$UID" -eq 0$/d' Install/remove.sh
} > "$dir/test.sh"
! grep -E '^\w+=/(Library|Applications)/' "$dir/test.sh" || exit 1
bash "$dir/test.sh"
test ! -e "$d"
test ! -e "$dir/Applications/AmberBar.app"
test ! -e "$dir/Library/PrivilegedHelperTools/local.magsafe.amber"
test ! -e "$dir/Library/LaunchDaemons/local.magsafe.amber.plist"
echo 'PASS disposable uninstall'
