# Start in the logged-in user's GUI session after successful verification.
if [[ "$(stat -f %u /dev/console)" == "$owner" ]]; then
    /bin/launchctl asuser "$owner" /usr/bin/sudo -n -H -u "#$owner" /usr/bin/open "$app" --args --panel ||
        echo "AmberBar is installed. Open it from Applications."
fi
