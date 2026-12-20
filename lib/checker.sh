#!/bin/bash

RESULT_STATUS=""
RESULT_REASON=""
RESULT_ID="-"

is_allowed_ext() {
    local ext="$1"
    local e
    for e in $ALLOWED_EXT; do
        if [ "$e" = "$ext" ]; then
            return 0
        fi
    done
    return 1
}

evaluate_file() {
    local path="$1"
    local file ext_lc id name_part course ext size_bytes size_kb mtime deadline_ts diff registered_name

    file=$(basename "$path")
    RESULT_STATUS="INVALID"
    RESULT_REASON=""
    RESULT_ID="-"

    if [[ ! "$file" =~ ^([0-9]+)_([A-Za-z][A-Za-z.-]*)_([A-Za-z0-9]+)\.([A-Za-z0-9]+)$ ]]; then
        RESULT_REASON="Wrong file name format (use ID_Name_Course.ext)"
        return
    fi

    id="${BASH_REMATCH[1]}"
    name_part="${BASH_REMATCH[2]}"
    course="${BASH_REMATCH[3]}"
    ext="${BASH_REMATCH[4]}"
    ext_lc=$(echo "$ext" | tr '[:upper:]' '[:lower:]')
    RESULT_ID="$id"

    if [ "${course,,}" != "${COURSE_CODE,,}" ]; then
        RESULT_REASON="Course code '$course' does not match $COURSE_CODE"
        return
    fi

    if ! is_allowed_ext "$ext_lc"; then
        RESULT_REASON="File type .$ext_lc is not allowed (allowed: $ALLOWED_EXT)"
        return
    fi

    if ! student_exists "$id"; then
        RESULT_REASON="Student ID is not in the student list"
        return
    fi

    registered_name=$(get_student_name "$id")
    if [ "$(normalize_name "$registered_name")" != "$(normalize_name "$name_part")" ]; then
        RESULT_REASON="Name in file does not match registered name ($registered_name)"
        return
    fi

    size_bytes=$(stat -c %s "$path")
    size_kb=$(((size_bytes + 1023) / 1024))
    if [ "$size_bytes" -eq 0 ]; then
        RESULT_REASON="File is empty"
        return
    fi
    if [ "$size_kb" -gt "$MAX_SIZE_KB" ]; then
        RESULT_REASON="File is too large (${size_kb} KB, limit ${MAX_SIZE_KB} KB)"
        return
    fi

    if [ -n "${SEEN_IDS[$id]}" ]; then
        RESULT_REASON="Duplicate submission (already accepted: ${SEEN_IDS[$id]})"
        return
    fi
    SEEN_IDS[$id]="$file"

    mtime=$(stat -c %Y "$path")
    deadline_ts=$(date -d "$DEADLINE" +%s)
    if [ "$mtime" -gt "$deadline_ts" ]; then
        diff=$((mtime - deadline_ts))
        RESULT_STATUS="LATE"
        RESULT_REASON="Submitted $(format_duration "$diff") after the deadline"
    else
        RESULT_STATUS="VALID"
        RESULT_REASON="Submitted on time"
    fi
}

status_color() {
    case "$1" in
        VALID) echo "$GREEN" ;;
        LATE) echo "$YELLOW" ;;
        *) echo "$RED" ;;
    esac
}

scan_submissions() {
    local files path file size_kb stamp color total=0
    declare -gA SEEN_IDS=()

    if [ ! -d "$SUBMISSION_PATH" ]; then
        error "Submission folder not found: $SUBMISSION_PATH"
        return 1
    fi

    files=$(find "$SUBMISSION_PATH" -maxdepth 1 -type f ! -name '.*' -printf '%T@ %p\n' | sort -n | cut -d' ' -f2-)
    : > "$SCAN_PATH"

    if [ -z "$files" ]; then
        warn "No files found in $SUBMISSION_PATH"
        log_event "WARN" "Scan run but submission folder was empty"
        return 1
    fi

    print_title "SCANNING SUBMISSIONS  (Deadline: $DEADLINE)"
    printf "${BOLD}%-42s %-8s %s${NC}\n" "File" "Status" "Details"
    printf '%*s\n' 100 '' | tr ' ' '-'

    while IFS= read -r path; do
        file=$(basename "$path")
        evaluate_file "$path"
        size_kb=$((($(stat -c %s "$path") + 1023) / 1024))
        stamp=$(date -d "@$(stat -c %Y "$path")" '+%Y-%m-%d %H:%M')
        echo "$file|$RESULT_ID|$RESULT_STATUS|$RESULT_REASON|$size_kb|$stamp" >> "$SCAN_PATH"
        color=$(status_color "$RESULT_STATUS")
        printf "%-42s ${color}%-8s${NC} %s\n" "${file:0:41}" "$RESULT_STATUS" "$RESULT_REASON"
        total=$((total + 1))
    done <<< "$files"

    echo
    success "Scan complete. $total file(s) checked."
    log_event "INFO" "Scan completed: $total file(s) checked"
}
