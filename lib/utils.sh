#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

resolve_path() {
    case "$1" in
        /*) echo "$1" ;;
        *) echo "$BASE_DIR/$1" ;;
    esac
}

load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        echo -e "${RED}Error: config file not found at $CONFIG_FILE${NC}"
        exit 1
    fi
    source "$CONFIG_FILE"
    SUBMISSION_PATH=$(resolve_path "$SUBMISSION_DIR")
    STUDENT_PATH=$(resolve_path "$STUDENT_FILE")
    REPORT_PATH=$(resolve_path "$REPORT_DIR")
    LOG_PATH=$(resolve_path "$LOG_FILE")
    SCAN_PATH=$(resolve_path "$SCAN_FILE")
    mkdir -p "$SUBMISSION_PATH" "$REPORT_PATH" "$(dirname "$STUDENT_PATH")" "$(dirname "$LOG_PATH")" "$(dirname "$SCAN_PATH")"
    touch "$STUDENT_PATH" "$LOG_PATH"
}

success() { echo -e "${GREEN}[OK] $1${NC}"; }
error() { echo -e "${RED}[ERROR] $1${NC}"; }
warn() { echo -e "${YELLOW}[WARNING] $1${NC}"; }
info() { echo -e "${CYAN}[INFO] $1${NC}"; }

log_event() {
    local level="$1"
    local message="$2"
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$level] $message" >> "$LOG_PATH"
}

print_line() {
    printf '%*s\n' "${1:-70}" '' | tr ' ' '='
}

print_title() {
    echo
    print_line 70
    echo -e "${BOLD}${BLUE}  $1${NC}"
    print_line 70
}

pause_screen() {
    echo
    read -rp "Press Enter to continue..." _
}

confirm() {
    local answer
    read -rp "$1 (y/n): " answer
    case "$answer" in
        y|Y|yes|YES) return 0 ;;
        *) return 1 ;;
    esac
}

trim() {
    echo "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

is_valid_id() {
    [[ "$1" =~ ^[0-9]{8,12}$ ]]
}

is_valid_name() {
    [[ "$1" =~ ^[A-Za-z][A-Za-z.-]*([[:space:]][A-Za-z][A-Za-z.-]*)*$ ]]
}

is_number() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -gt 0 ]
}

is_valid_datetime() {
    [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]][0-9]{2}:[0-9]{2}$ ]] && date -d "$1" >/dev/null 2>&1
}

normalize_name() {
    echo "$1" | tr -d ' .-' | tr '[:upper:]' '[:lower:]'
}

format_duration() {
    local total="$1"
    local days=$((total / 86400))
    local hours=$(((total % 86400) / 3600))
    local mins=$(((total % 3600) / 60))
    if [ "$days" -gt 0 ]; then
        echo "${days}d ${hours}h"
    elif [ "$hours" -gt 0 ]; then
        echo "${hours}h ${mins}m"
    else
        echo "${mins}m"
    fi
}

update_config() {
    local key="$1"
    local value="$2"
    sed -i "s|^${key}=.*|${key}=\"${value}\"|" "$CONFIG_FILE"
    source "$CONFIG_FILE"
}
