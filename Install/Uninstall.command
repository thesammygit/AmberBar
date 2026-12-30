#!/bin/zsh -f
set -eu
/usr/bin/osascript <<'APPLESCRIPT'
display dialog "Return the MagSafe light to Apple control and remove AmberBar and its helper? If you enabled Open at login, turn it off in AmberBar first." buttons {"Cancel", "Uninstall"} default button "Cancel" cancel button "Cancel" with title "Uninstall AmberBar"
do shell script "/bin/bash /Library/PrivilegedHelperTools/local.amberbar/remove.sh" with administrator privileges with prompt "Remove AmberBar and restore Apple control of the MagSafe light."
APPLESCRIPT
echo 'AmberBar removed. Quit any remaining AmberBar window.'
