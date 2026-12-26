#!/usr/bin/env bash
set -euo pipefail

log_dir="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia"
log_file="$log_dir/theme-wallpaper-hook.log"
mkdir -p "$log_dir"
exec >>"$log_file" 2>&1

log() {
    printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*"
}

log "hook started (event mode: ${NOCTALIA_THEME_MODE:-unset})"

mode="${NOCTALIA_THEME_MODE:-}"
if [[ "$mode" != "dark" && "$mode" != "light" ]]; then
    log "event mode unavailable; querying Noctalia IPC"
    mode="$(noctalia msg theme-mode-get || true)"
fi

log "resolved mode: ${mode:-unset}"

case "$mode" in
    dark|light)
        max_attempts=5
        attempt=1
        log "waiting 2 seconds before the first wallpaper request"
        sleep 2
        while (( attempt <= max_attempts )); do
            log "requesting random wallpaper for $mode mode (attempt $attempt/$max_attempts)"
            if result="$(noctalia msg wallpaper-random 2>&1)"; then
                log "wallpaper-random succeeded${result:+: $result}"
                exit 0
            else
                status=$?
                log "wallpaper-random failed (exit $status)${result:+: $result}"
            fi

            if (( attempt == max_attempts )); then
                log "giving up after $max_attempts attempts"
                exit "$status"
            fi

            log "retrying in 2 seconds"
            sleep 2
            attempt=$((attempt + 1))
        done
        ;;
    *)
        log "skipping wallpaper change: unrecognized mode"
        ;;
esac
