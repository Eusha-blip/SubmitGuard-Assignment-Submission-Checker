#!/bin/bash

show_settings() {
    print_title "CURRENT SETTINGS"
    printf "  %-24s %s\n" "Course code:" "$COURSE_CODE"
    printf "  %-24s %s\n" "Deadline:" "$DEADLINE"
    printf "  %-24s %s\n" "Allowed file types:" "$ALLOWED_EXT"
    printf "  %-24s %s KB\n" "Maximum file size:" "$MAX_SIZE_KB"
    printf "  %-24s %s\n" "Submission folder:" "$SUBMISSION_PATH"
}

change_course() {
    local value
    read -rp "Enter new course code (letters and digits only, e.g. CSE210): " value
    value=$(trim "$value")
    if [[ ! "$value" =~ ^[A-Za-z0-9]+$ ]]; then
        error "Invalid course code."
        return 1
    fi
    update_config "COURSE_CODE" "$value"
    log_event "INFO" "Course code changed to $value"
    success "Course code updated to $value."
}

change_deadline() {
    local value
    read -rp "Enter new deadline (YYYY-MM-DD HH:MM): " value
    value=$(trim "$value")
    if ! is_valid_datetime "$value"; then
        error "Invalid date or time. Example: 2026-12-25 23:59"
        return 1
    fi
    update_config "DEADLINE" "$value"
    log_event "INFO" "Deadline changed to $value"
    success "Deadline updated to $value."
}

change_extensions() {
    local value ext cleaned=""
    read -rp "Enter allowed file types separated by spaces (e.g. pdf docx zip): " value
    value=$(trim "$value" | tr '[:upper:]' '[:lower:]')
    if [ -z "$value" ]; then
        error "At least one file type is required."
        return 1
    fi
    for ext in $value; do
        if [[ ! "$ext" =~ ^[a-z0-9]+$ ]]; then
            error "Invalid file type: $ext"
            return 1
        fi
        cleaned="$cleaned $ext"
    done
    cleaned=$(trim "$cleaned")
    update_config "ALLOWED_EXT" "$cleaned"
    log_event "INFO" "Allowed file types changed to $cleaned"
    success "Allowed file types updated to: $cleaned"
}

change_max_size() {
    local value
    read -rp "Enter maximum file size in KB: " value
    value=$(trim "$value")
    if ! is_number "$value"; then
        error "Please enter a positive whole number."
        return 1
    fi
    update_config "MAX_SIZE_KB" "$value"
    log_event "INFO" "Maximum file size changed to $value KB"
    success "Maximum file size updated to $value KB."
}

settings_menu() {
    local choice
    while true; do
        show_settings
        echo
        echo "  1. Change course code"
        echo "  2. Change deadline"
        echo "  3. Change allowed file types"
        echo "  4. Change maximum file size"
        echo "  0. Back to main menu"
        echo
        read -rp "Enter your choice: " choice
        case "$choice" in
            1) change_course ;;
            2) change_deadline ;;
            3) change_extensions ;;
            4) change_max_size ;;
            0) return ;;
            *) error "Invalid choice. Please enter a number from 0 to 4." ;;
        esac
    done
}
