#!/bin/sh
set -eu

options=/data/options.json
if ! jq -e 'type == "object"' "$options" >/dev/null; then
    echo "Expected a Home Assistant options object in $options." >&2
    exit 1
fi

option() {
    jq -r --arg name "$1" --arg default "$2" \
        'if .[$name] == null then $default else .[$name] end' "$options"
}

username=$(option ICLOUD_USERNAME '')
if [ -z "$username" ]; then
    echo "Set ICLOUD_USERNAME in the add-on configuration." >&2
    exit 1
fi

directory=$(option ICLOUD_DIRECTORY /media/photos)
if [ -z "$directory" ]; then
    directory=/media/photos
fi
album=$(option ICLOUD_ALBUM '')
watch_interval=$(option ICLOUD_WATCH_INTERVAL_SECONDS 3600)
auto_discovery=$(option ICLOUD_AUTO_DISCOVERY_ALBUM true)
password_provider=$(option PASSWORD_PROVIDER webui)
mfa_provider=$(option MFA_PROVIDER webui)
log_level=$(option ICLOUD_LOG_LEVEL info)
cookie_directory=/data/icloudpd-cookies

if [ "$(option DEBUG false)" = true ]; then
    log_level=debug
fi

mkdir -p -m 700 "$cookie_directory"
set -- --username "$username" \
    --directory "$directory" \
    --cookie-directory "$cookie_directory" \
    --password-provider "$password_provider" \
    --mfa-provider "$mfa_provider" \
    --webui-host 127.0.0.1 \
    --log-level "$log_level"

if [ "$password_provider" = parameter ]; then
    password=$(option ICLOUD_PASSWORD '')
    if [ -n "$password" ]; then
        set -- "$@" --password="$password"
    fi
fi

if [ "$(option ICLOUD_AUTH_ONLY false)" = true ]; then
    set -- "$@" --auth-only
else
    case "$watch_interval" in
        0) ;;
        ''|*[!0-9]*)
            echo "ICLOUD_WATCH_INTERVAL_SECONDS must be a non-negative integer." >&2
            exit 1
            ;;
        *) set -- "$@" --watch-with-interval "$watch_interval" ;;
    esac

    if [ -n "$album" ]; then
        set -- "$@" --album="$album"
    elif [ "$auto_discovery" = true ]; then
        set -- "$@" --auto-discovery-album
    fi

    folder_structure=$(option ICLOUD_FOLDER_STRUCTURE '{:%Y/%m}')
    if [ -n "$folder_structure" ]; then
        set -- "$@" --folder-structure="$folder_structure"
    fi
    if [ "$(option ICLOUD_SKIP_VIDEOS false)" = true ]; then
        set -- "$@" --skip-videos
    fi
    if [ "$(option ICLOUD_SKIP_LIVE_PHOTOS false)" = true ]; then
        set -- "$@" --skip-live-photos
    fi
    if [ "$(option ICLOUD_SET_EXIF_DATETIME false)" = true ]; then
        set -- "$@" --set-exif-datetime
    fi
    if [ "$(option ICLOUD_DELETE_AFTER_DOWNLOAD false)" = true ]; then
        set -- "$@" --delete-after-download
    fi
fi

if [ "$(option ICLOUD_NO_PROGRESS_BAR true)" = true ]; then
    set -- "$@" --no-progress-bar
fi
if [ "$(option DRY_RUN false)" = true ]; then
    set -- "$@" --dry-run
fi

if [ "$password_provider" = webui ] || [ "$mfa_provider" = webui ]; then
    nginx -c /opt/ha-icloudpd/nginx.conf
fi

exec icloudpd "$@"
