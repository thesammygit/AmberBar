restore_previous() {
    stop || return 1
    if [[ "${fresh:-0}" == 1 ]]; then
        if [[ ! -e "$stage/helper" ]]; then mv "$helper" "$stage/helper" || return 1; fi
        if [[ ! -e "$stage/job" ]]; then mv "$job" "$stage/job" || return 1; fi
    else
        mv -f "$backup/helper" "$helper" || return 1
        mv -f "$backup/job" "$job" || return 1
    fi
    if [[ -d "$app" && ! -e "$stage/app" ]]; then mv "$app" "$stage/app" || return 1; fi
    if [[ -d "$dir" && ! -e "$stage/data" ]]; then mv "$dir" "$stage/data" || return 1; fi
    if [[ -d "$backup/data" ]]; then mv "$backup/data" "$dir" || return 1; fi
    if [[ -d "$backup/app" ]]; then mv "$backup/app" "$app" || return 1; fi
    if [[ "$wasDisabled" == 1 ]]; then disableJob || return 1; fi
    if [[ "$wasLoaded" == 1 ]]; then start || return 1; fi
}
migrate() {
    if [[ "$wasLoaded" == 1 ]]; then stop || return 1; fi
    if [[ "${updating:-0}" == 1 ]]; then
        if ! (mv "$app" "$backup/app" && mv "$dir" "$backup/data"); then
            restore_previous || return 2
            return 1
        fi
    fi
    if mv "$stage/data" "$dir" && mv "$stage/app" "$app" &&
       mv -f "$stage/helper" "$helper" && mv -f "$stage/job" "$job" &&
       enableJob && start && verify; then
        return 0
    fi
    echo "Upgrade failed. Restoring previous helper." >&2
    if ! restore_previous; then
        echo "Recovery required. Backup retained at $backup" >&2
        return 2
    fi
    return 1
}
