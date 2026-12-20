#!/bin/bash

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SG_CONFIG:-$BASE_DIR/config/config.conf}"

source "$BASE_DIR/lib/utils.sh"
source "$BASE_DIR/lib/students.sh"
source "$BASE_DIR/lib/checker.sh"
source "$BASE_DIR/lib/report.sh"
source "$BASE_DIR/lib/settings.sh"

load_config

show_help() {
    cat <<EOF
SubmitGuard - Assignment Submission Checker

Usage: ./submitguard.sh [option]

Options:
  (no option)        Start the interactive menu
  -s, --scan         Scan the submission folder and check every file
  -r, --report       Show the submission summary
  -m, --missing      List students who have not submitted a valid file
  -p, --problems     List late submissions and rejected files
  -c, --check ID     Show the submission status of one student
  -e, --export       Export the full report as a CSV file
  -l, --log          Show the recent activity log
  -h, --help         Show this help message
EOF
}

show_banner() {
    print_title "SUBMITGUARD - ASSIGNMENT SUBMISSION CHECKER"
    echo -e "  Course: ${BOLD}$COURSE_CODE${NC}    Deadline: ${BOLD}$DEADLINE${NC}"
}

main_menu() {
    local choice
    while true; do
        show_banner
        echo
        echo "  1. Manage students"
        echo "  2. Scan submissions"
        echo "  3. View summary report"
        echo "  4. List students with no submission"
        echo "  5. List late and rejected files"
        echo "  6. Check one student"
        echo "  7. Export report to CSV"
        echo "  8. Settings"
        echo "  9. View activity log"
        echo "  0. Exit"
        echo
        read -rp "Enter your choice: " choice
        case "$choice" in
            1) student_menu ;;
            2) scan_submissions; pause_screen ;;
            3) show_summary; pause_screen ;;
            4) show_missing; pause_screen ;;
            5) show_problem_files; pause_screen ;;
            6) check_student_status ""; pause_screen ;;
            7) export_report; pause_screen ;;
            8) settings_menu ;;
            9) view_log; pause_screen ;;
            0) echo "Goodbye!"; exit 0 ;;
            *) error "Invalid choice. Please enter a number from 0 to 9." ;;
        esac
    done
}

case "$1" in
    "") main_menu ;;
    -s|--scan) scan_submissions ;;
    -r|--report) show_summary ;;
    -m|--missing) show_missing ;;
    -p|--problems) show_problem_files ;;
    -c|--check) check_student_status "$2" ;;
    -e|--export) export_report ;;
    -l|--log) view_log ;;
    -h|--help) show_help ;;
    *)
        error "Unknown option: $1"
        show_help
        exit 1
        ;;
esac
