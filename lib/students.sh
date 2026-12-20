#!/bin/bash

student_exists() {
    grep -q "^$1," "$STUDENT_PATH"
}

get_student_name() {
    grep "^$1," "$STUDENT_PATH" | head -1 | cut -d',' -f2
}

count_students() {
    grep -c . "$STUDENT_PATH"
}

add_student() {
    local id name
    read -rp "Enter student ID (8-12 digits): " id
    id=$(trim "$id")
    if ! is_valid_id "$id"; then
        error "Invalid ID. Only 8 to 12 digits are allowed."
        return 1
    fi
    if student_exists "$id"; then
        error "A student with ID $id already exists."
        return 1
    fi
    read -rp "Enter student full name: " name
    name=$(trim "$name")
    if ! is_valid_name "$name"; then
        error "Invalid name. Use only English letters, spaces, dots and hyphens."
        return 1
    fi
    echo "$id,$name" >> "$STUDENT_PATH"
    log_event "INFO" "Student added: $id $name"
    success "Student $name ($id) added successfully."
}

list_students() {
    if [ "$(count_students)" -eq 0 ]; then
        warn "No students registered yet."
        return 1
    fi
    printf "${BOLD}%-5s %-15s %s${NC}\n" "No." "Student ID" "Name"
    sort -t',' -k1,1 "$STUDENT_PATH" | awk -F',' '{ printf "%-5s %-15s %s\n", NR, $1, $2 }'
    echo
    info "Total students: $(count_students)"
}

search_student() {
    local keyword result
    read -rp "Enter ID or name to search: " keyword
    keyword=$(trim "$keyword")
    if [ -z "$keyword" ]; then
        error "Search keyword cannot be empty."
        return 1
    fi
    result=$(grep -i -F -- "$keyword" "$STUDENT_PATH")
    if [ -z "$result" ]; then
        warn "No student found for '$keyword'."
        return 1
    fi
    printf "${BOLD}%-15s %s${NC}\n" "Student ID" "Name"
    echo "$result" | awk -F',' '{ printf "%-15s %s\n", $1, $2 }'
}

remove_student() {
    local id
    read -rp "Enter student ID to remove: " id
    id=$(trim "$id")
    if ! is_valid_id "$id"; then
        error "Invalid ID format."
        return 1
    fi
    if ! student_exists "$id"; then
        error "No student found with ID $id."
        return 1
    fi
    if confirm "Remove $(get_student_name "$id") ($id)?"; then
        sed -i "/^$id,/d" "$STUDENT_PATH"
        log_event "INFO" "Student removed: $id"
        success "Student removed."
    else
        info "Removal cancelled."
    fi
}

student_menu() {
    local choice
    while true; do
        print_title "STUDENT MANAGEMENT"
        echo "  1. Add a student"
        echo "  2. View all students"
        echo "  3. Search a student"
        echo "  4. Remove a student"
        echo "  0. Back to main menu"
        echo
        read -rp "Enter your choice: " choice
        case "$choice" in
            1) add_student; pause_screen ;;
            2) list_students; pause_screen ;;
            3) search_student; pause_screen ;;
            4) remove_student; pause_screen ;;
            0) return ;;
            *) error "Invalid choice. Please enter a number from 0 to 4." ;;
        esac
    done
}
