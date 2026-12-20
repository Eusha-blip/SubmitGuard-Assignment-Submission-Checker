#!/bin/bash

scan_available() {
    if [ ! -s "$SCAN_PATH" ]; then
        warn "No scan results found. Please scan the submissions first."
        return 1
    fi
    return 0
}

count_status() {
    awk -F'|' -v s="$1" '$3 == s' "$SCAN_PATH" | wc -l
}

submitted_ids() {
    awk -F'|' '$3 == "VALID" || $3 == "LATE" { print $2 }' "$SCAN_PATH" | sort -u
}

missing_list() {
    local ids id name
    ids=$(submitted_ids)
    while IFS=',' read -r id name; do
        [ -z "$id" ] && continue
        if ! echo "$ids" | grep -qx "$id"; then
            echo "$id,$name"
        fi
    done < <(sort -t',' -k1,1 "$STUDENT_PATH")
}

show_summary() {
    scan_available || return 1
    local total valid late invalid submitted missing rate

    total=$(count_students)
    valid=$(count_status VALID)
    late=$(count_status LATE)
    invalid=$(count_status INVALID)
    submitted=$((valid + late))
    missing=$((total - submitted))
    if [ "$total" -gt 0 ]; then
        rate=$(awk -v s="$submitted" -v t="$total" 'BEGIN { printf "%.1f", (s / t) * 100 }')
    else
        rate="0.0"
    fi

    print_title "SUBMISSION SUMMARY  ($COURSE_CODE)"
    printf "  %-34s %s\n" "Deadline:" "$DEADLINE"
    printf "  %-34s %s\n" "Registered students:" "$total"
    printf "  %-34s ${GREEN}%s${NC}\n" "Valid (on time):" "$valid"
    printf "  %-34s ${YELLOW}%s${NC}\n" "Late submissions:" "$late"
    printf "  %-34s ${RED}%s${NC}\n" "Rejected files (invalid):" "$invalid"
    printf "  %-34s ${RED}%s${NC}\n" "Students with no valid submission:" "$missing"
    printf "  %-34s %s%%\n" "Submission rate:" "$rate"
    print_line 70
}

show_missing() {
    scan_available || return 1
    local list count
    list=$(missing_list)
    print_title "STUDENTS WITH NO VALID SUBMISSION"
    if [ -z "$list" ]; then
        success "Everyone has submitted."
        return 0
    fi
    printf "${BOLD}%-5s %-15s %s${NC}\n" "No." "Student ID" "Name"
    echo "$list" | awk -F',' '{ printf "%-5s %-15s %s\n", NR, $1, $2 }'
    count=$(echo "$list" | grep -c .)
    echo
    warn "$count student(s) have not submitted a valid file."
}

show_problem_files() {
    scan_available || return 1
    local late_rows bad_rows
    late_rows=$(awk -F'|' '$3 == "LATE"' "$SCAN_PATH")
    bad_rows=$(awk -F'|' '$3 == "INVALID"' "$SCAN_PATH")

    print_title "LATE SUBMISSIONS"
    if [ -z "$late_rows" ]; then
        success "No late submissions."
    else
        echo "$late_rows" | awk -F'|' '{ printf "  %-40s %s | %s\n", $1, $6, $4 }'
    fi

    print_title "REJECTED FILES"
    if [ -z "$bad_rows" ]; then
        success "No rejected files."
    else
        echo "$bad_rows" | awk -F'|' '{ printf "  %-40s %s\n", $1, $4 }'
    fi
}

check_student_status() {
    local id="$1"
    local name row
    if [ -z "$id" ]; then
        read -rp "Enter student ID: " id
        id=$(trim "$id")
    fi
    if ! is_valid_id "$id"; then
        error "Invalid ID. Only 8 to 12 digits are allowed."
        return 1
    fi
    if ! student_exists "$id"; then
        error "No student found with ID $id."
        return 1
    fi
    scan_available || return 1

    name=$(get_student_name "$id")
    print_title "STATUS OF $name ($id)"
    row=$(awk -F'|' -v id="$id" '$2 == id && ($3 == "VALID" || $3 == "LATE")' "$SCAN_PATH" | head -1)
    if [ -n "$row" ]; then
        echo "$row" | awk -F'|' '{ printf "  File       : %s\n  Status     : %s\n  Details    : %s\n  Size       : %s KB\n  Modified   : %s\n", $1, $3, $4, $5, $6 }'
        return 0
    fi
    row=$(awk -F'|' -v id="$id" '$2 == id && $3 == "INVALID"' "$SCAN_PATH")
    if [ -n "$row" ]; then
        warn "Files found for this student, but all were rejected:"
        echo "$row" | awk -F'|' '{ printf "  %s -> %s\n", $1, $4 }'
    else
        warn "No file has been submitted by this student."
    fi
}

export_report() {
    scan_available || return 1
    local out id name row status file detail

    out="$REPORT_PATH/report_$(date '+%Y%m%d_%H%M%S').csv"
    echo "StudentID,Name,Status,File,Details" > "$out"

    while IFS=',' read -r id name; do
        [ -z "$id" ] && continue
        row=$(awk -F'|' -v id="$id" '$2 == id && ($3 == "VALID" || $3 == "LATE")' "$SCAN_PATH" | head -1)
        if [ -n "$row" ]; then
            status=$(echo "$row" | cut -d'|' -f3)
            file=$(echo "$row" | cut -d'|' -f1)
            detail=$(echo "$row" | cut -d'|' -f4)
        else
            status="MISSING"
            file="-"
            detail="No valid submission"
        fi
        echo "$id,$name,$status,$file,$detail" >> "$out"
    done < <(sort -t',' -k1,1 "$STUDENT_PATH")

    awk -F'|' '$3 == "INVALID" { printf "%s,-,REJECTED,%s,%s\n", $2, $1, $4 }' "$SCAN_PATH" >> "$out"

    success "Report exported to $out"
    log_event "INFO" "Report exported: $out"
}

view_log() {
    print_title "ACTIVITY LOG (last 20 entries)"
    if [ ! -s "$LOG_PATH" ]; then
        warn "Log is empty."
        return 0
    fi
    tail -n 20 "$LOG_PATH"
}
