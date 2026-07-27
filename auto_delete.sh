#!/bin/bash

# =========================================================
# Automatic Storage Cleanup
#
# Starts deleting the oldest directories when disk usage
# reaches TRIGGER_PERCENT.
#
# Stops deleting when disk usage reaches TARGET_PERCENT.
# =========================================================

CAPTURES_PATH="/home/smartcam/Camera/Captures"
LOGS_PATH="/home/smartcam/Logger/Master"

# Filesystem to monitor
CHECK_PATH="$CAPTURES_PATH"

# Start cleanup at 98%
TRIGGER_PERCENT=98

# Stop cleanup at 90%
TARGET_PERCENT=90

# Check disk usage every 5 minutes
CHECK_INTERVAL=300

# Minimum directory depth that may be deleted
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


validate_number() {
    local value="$1"

    if ! [[ "$value" =~ ^[0-9]+$ ]]; then
        return 1
    fi

    return 0
}


delete_oldest_directory() {
    local base_path="$1"
    local oldest_directory

    if [ ! -d "$base_path" ]; then
        log_message "Directory not found: $base_path"
        return 1
    fi

    oldest_directory=$(
        find "$base_path" \
            -mindepth "$MIN_DEPTH" \
            -type d \
            -printf '%T@ %p\0' 2>/dev/null |
        sort -z -n |
        head -z -n 1 |
        cut -z -d ' ' -f 2- |
        tr -d '\0'
    )

    if [ -z "$oldest_directory" ]; then
        log_message "No deletable directories found in: $base_path"
        return 1
    fi

    # Safety check: only delete directories inside the configured base path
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
            log_message "Unsafe path detected. Deletion cancelled: $oldest_directory"
            return 1
            ;;
    esac
}


cleanup_storage() {
    local current_usage
    local deleted

    current_usage=$(get_disk_usage)

    if ! validate_number "$current_usage"; then
        log_message "Failed to read disk usage for: $CHECK_PATH"
        return 1
    fi

    log_message "Current disk usage: ${current_usage}%"

    if [ "$current_usage" -lt "$TRIGGER_PERCENT" ]; then
        log_message "Disk usage is below ${TRIGGER_PERCENT}%. No cleanup required."
        return 0
    fi

    log_message "Disk usage reached ${current_usage}%."
    log_message "Starting automatic cleanup."

    while [ "$current_usage" -gt "$TARGET_PERCENT" ]; do
        deleted=0

        # Delete captures first
        if delete_oldest_directory "$CAPTURES_PATH"; then
            deleted=1

        # If no capture directory is available, delete logs
        elif delete_oldest_directory "$LOGS_PATH"; then
            deleted=1
        fi

        if [ "$deleted" -eq 0 ]; then
            log_message "No more directories can be deleted."
            break
        fi

        sleep 1

        current_usage=$(get_disk_usage)

        if ! validate_number "$current_usage"; then
            log_message "Failed to read disk usage after deletion."
            break
        fi

        log_message "Disk usage after deletion: ${current_usage}%"
    done

    if [ "$current_usage" -le "$TARGET_PERCENT" ]; then
        log_message "Cleanup completed successfully."
        log_message "Final disk usage: ${current_usage}%"
    else
        log_message "Cleanup stopped."
        log_message "Disk usage is still ${current_usage}%"
    fi
}


validate_configuration() {
    if [ ! -d "$CAPTURES_PATH" ]; then
        echo "Captures directory not found:"
        echo "$CAPTURES_PATH"
        exit 1
    fi

    if [ ! -d "$LOGS_PATH" ]; then
        echo "Logs directory not found:"
        echo "$LOGS_PATH"
        exit 1
    fi

    if [ "$TARGET_PERCENT" -ge "$TRIGGER_PERCENT" ]; then
        echo "TARGET_PERCENT must be lower than TRIGGER_PERCENT."
        exit 1
    fi
}


validate_configuration

log_message "Automatic storage cleanup started."
log_message "Monitored path: $CHECK_PATH"
log_message "Cleanup trigger: ${TRIGGER_PERCENT}%"
log_message "Cleanup target: ${TARGET_PERCENT}%"
log_message "Check interval: ${CHECK_INTERVAL} seconds"

while true; do
    cleanup_storage
    sleep "$CHECK_INTERVAL"
done
