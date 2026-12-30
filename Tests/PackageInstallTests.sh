#!/bin/bash
# Test a freshly built postinstall in a disposable tree as a normal user.
# Launch services, administrator checks and the GUI are simulated here only.
set -euo pipefail
test "$UID" -ne 0
scripts=$1
cmp "$scripts/postinstall" "$2/postinstall"
root=$(mktemp -d "$PWD/.build/Install Test.XXXXXX")
trap 'rm -rf "$root"' EXIT
export root
mkdir -p "$root/Applications" "$root/Library/LaunchDaemons"
app="$root/Applications/AmberBar.app"
tools="$root/Library/PrivilegedHelperTools"
state="$tools/local.amberbar/state"
job="$root/Library/LaunchDaemons/local.magsafe.amber.plist"
{
    cat <<'STUBS'
sleep(){ :; }
launchctl(){
    case "$1" in
        print) test -f "$root/loaded";;
        print-disabled) :;;
        bootstrap) test -f "$3" && touch "$root/loaded";;
        bootout) rm "$root/loaded";;
        asuser)
            shift
            test "$1" == "$UID" && shift
            "$@"
            ;;
        *) return 1;;
    esac
}
fake_sudo(){
    test "$*" != "" && test "$4" == "#$UID" || return 1
    if [[ "$5" == fake_open ]]; then
        test "$6" == "$app" && test "$7" == --args && test "$8" == --panel && touch "$root/opened"
    else
        test "$5" == "$app/Contents/MacOS/AmberBar" && test "$6" == --status || return 1
        test -x "$5" && test -f "$root/loaded" && test ! -f "$root/fail" || return 1
        echo "mode=$(cat "$dir/state") state=active"
    fi
}
STUBS
    sed -e 's@/Library/@"$root"/Library/@g' -e 's@/Applications/@"$root"/Applications/@g' \
        -e 's@-o root -g wheel @@g' -e 's@stat -f %u /dev/console@echo "$UID"@g' \
        -e '/^test "\$UID"/d' -e '/stat -f %u/s/= 0$/= "$UID"/' \
        -e 's@/bin/launchctl@launchctl@g' -e 's@/usr/bin/sudo@fake_sudo@g' -e 's@/usr/bin/open @fake_open @g' \
        "$scripts/postinstall"
} > "$scripts/fixture"
if grep -E '(^|[= ])/(Applications|Library)/|/bin/(sudo|open|launchctl) |/dev/console' "$scripts/fixture"; then exit 1; fi
run_fixture(){ /bin/bash "$scripts/fixture" package / / >"$root/output" 2>&1; }
touch "$root/fail"
if run_fixture; then exit 1; fi
grep -q 'Restoring previous helper' "$root/output" || { cat "$root/output"; exit 1; }
test ! -e "$state" && test ! -e "$app" && test ! -e "$job" && test ! -e "$root/opened" || exit 1
rm "$root/fail"
run_fixture || { cat "$root/output"; exit 1; }
test "$(cat "$state")" = apple
test -f "$root/opened"
test "$(plutil -extract ProgramArguments.1 raw "$job")" = "$UID"
test "$(plutil -extract ProgramArguments.2 raw "$job")" = "$(cat "$tools/local.amberbar/client")"
cmp "$scripts/build/helper" "$tools/local.magsafe.amber"
cmp "$scripts/Install/remove.sh" "$tools/local.amberbar/remove.sh"
codesign --verify --strict "$app"
codesign --verify --strict "$tools/local.magsafe.amber"
echo night > "$state"
rm "$root/opened"
run_fixture || { cat "$root/output"; exit 1; }
test "$(cat "$state")" = night
test -f "$root/opened"
echo "PASS packaged rollback, first launch request, file verification and update with retained mode (simulated services)"
