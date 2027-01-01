# Embedded by install.py in the Automator action.
progress_start() {
    local helper owner=${2:-$$}
    progress_file=
    helper=$(/usr/bin/osascript -l JavaScript <<'JXA'
ObjC.import('AppKit')
const id = '__BUNDLE_ID__'
const apps = $.NSRunningApplication.runningApplicationsWithBundleIdentifier(id)
const url = apps.count ? apps.firstObject.bundleURL : $.NSWorkspace.sharedWorkspace.URLForApplicationWithBundleIdentifier(id)
ObjC.unwrap(url.path) + '/Contents/Helpers/FinderProgress'
JXA
    ) || return 0
    [ -x "$helper" ] || return 0
    progress_file=$(mktemp "${TMPDIR:-/tmp}/FinderProgress.XXXXXXXX") || return 0
    (
        "$helper" "$1" "$progress_file" "$owner"
        rm -f "$progress_file"
    ) </dev/null >/dev/null 2>&1 3>&- &
}

progress() {
    if [ -f "$progress_file" ]; then
        printf '%s\0%s\0%s\0' "$1" "$2" "$3" >> "$progress_file"
    fi
    return 0
}
