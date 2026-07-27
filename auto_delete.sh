#!/bin/bash

# =========================================================
# Automatic Storage Cleanup
#
# Starts deleting the oldest directories when disk usage
# reaches TRIGGER_PERCENT.
#
# Stops deleting when disk usage reaches TARGET_PERCENT.
#
# Missing capture or log directories are ignored.
# =========================================================

CAPTURES_PATH="/home/smartcam/Camera/Captures"
LOGS_PATH="/home/smartcam/Logger/Master"

# Use "/" so disk usage can still be checked even if
# CAPTURES_PATH or LOGS_PATH does not exist.
CHECK_PATH="/"

TRIGGER_PERCENT=98
TARGET_PERCENT=90

# Check every 5 minutes
CHECK_INTERVAL=300

# Minimum directory depth that can be deleted
MIN_DEPTH=3


log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}


get_disk_usage() {
    df -P "$CHECK_PATH" 2>/dev/null |
        awk 'NR == 2 {
            gsub("%", "", $5)
            print $5
        }'
}


is_valid_number() {
    local value="$1"

    [[ "$value" =~ ^[0-9]+$ ]]
}


delete_oldest_directory() {
    local base_path="$1"
    local oldest_directory

    if [ ! -d "$base_path" ]; then
        log_message "Directory does not exist, skipping: $base_path"
        return 1
    fi

    oldest_directory=$(
        find "$base_path" \
            -mindepth "$MIN_DEPTH" \
            -type d \
            -printf '%T@ %p\0' 2>/dev/null |
        sort -z -n |
        head -z -n 1 |
        cut -z -d ' ' -f2- |
        tr -d '\0'
    )

    if [ -z "$oldest_directory" ]; then
        log_message "No deletable directories found in: $base_path"
        return 1
    fi

    case "$oldest_directory" in
        "$base_path"/*)
            log_message "Deleting directory: $oldest_directory"

            if rm -rf -- "$oldest_directory"; then
                log_message "Successfully deleted: $oldest_directory"
                return 0
            else
                log_message "Failed to delete: $oldest_directory"
                return 1
            fi
            ;;

        *)
            log_message "Unsafe path detected, skipping: $oldest_directory"
            return 1
            ;;
    esac
}


cleanup_storage() {
    local current_usage
    local deleted

    current_usage=$(get_disk_usage)

    if ! is_valid_number "$current_usage"; then
        log_message "Failed to read disk usage for: $CHECK_PATH"
        return
    fi

    log_message "Current disk usage: ${current_usage}%"

    if [ "$current_usage" -lt "$TRIGGER_PERCENT" ]; then
        return
    fi

    log_message "Disk usage reached ${current_usage}%."
    log_message "Starting automatic cleanup."

    while [ "$current_usage" -gt "$TARGET_PERCENT" ]; do
        deleted=0

        # Delete captures first
        if [ -d "$CAPTURES_PATH" ]; then
            if delete_oldest_directory "$CAPTURES_PATH"; then
                deleted=1
            fi
        else
            log_message "Captures directory does not exist, skipping: $CAPTURES_PATH"
        fi

        # Delete logs if no capture directory was deleted
        if [ "$deleted" -eq 0 ]; then
            if [ -d "$LOGS_PATH" ]; then
                if delete_oldest_directory "$LOGS_PATH"; then
                    deleted=1
                fi
            else
                log_message "Logs directory does not exist, skipping: $LOGS_PATH"
            fi
        fi

        if [ "$deleted" -eq 0 ]; then
            log_message "No directories are available for deletion."
            break
        fi

        sleep 1

        current_usage=$(get_disk_usage)

        if ! is_valid_number "$current_usage"; then
            log_message "Failed to read disk usage after deletion."
            break
        fi

        log_message "Disk usage after deletion: ${current_usage}%"
    done

    if is_valid_number "$current_usage" &&
       [ "$current_usage" -le "$TARGET_PERCENT" ]; then
        log_message "Cleanup completed successfully."
        log_message "Final disk usage: ${current_usage}%"
    else
        log_message "Cleanup stopped."
        log_message "Current disk usage: ${current_usage}%"
    fi
}


validate_configuration() {
    if [ "$TARGET_PERCENT" -ge "$TRIGGER_PERCENT" ]; then
        echo "TARGET_PERCENT must be lower than TRIGGER_PERCENT."
        exit 1
    fi

    if [ "$TRIGGER_PERCENT" -gt 100 ] ||
       [ "$TARGET_PERCENT" -lt 0 ]; then
        echo "Disk percentage configuration is invalid."
        exit 1
    fi

    if [ ! -d "$CAPTURES_PATH" ]; then
        log_message "Warning: captures directory not found: $CAPTURES_PATH"
    fi

    if [ ! -d "$LOGS_PATH" ]; then
        log_message "Warning: logs directory not found: $LOGS_PATH"
    fi
}


validate_configuration

log_message "Automatic storage cleanup service started."
log_message "Monitored filesystem: $CHECK_PATH"
log_message "Captures path: $CAPTURES_PATH"
log_message "Logs path: $LOGS_PATH"
log_message "Cleanup trigger: ${TRIGGER_PERCENT}%"
log_message "Cleanup target: ${TARGET_PERCENT}%"
log_message "Check interval: ${CHECK_INTERVAL} seconds"

while true; do
    cleanup_storage
    sleep "$CHECK_INTERVAL"
done
