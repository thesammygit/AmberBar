on run argv
    return do shell script "/bin/bash -c " & quoted form of (item 1 of argv) with administrator privileges with prompt "Install AmberBar and its MagSafe light helper. Routine light switches require no password. Charging settings stay unchanged."
end run
