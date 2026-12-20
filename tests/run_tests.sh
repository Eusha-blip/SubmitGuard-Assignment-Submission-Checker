#!/bin/bash

TEST_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/submissions" "$WORK/data" "$WORK/reports" "$WORK/logs" "$WORK/config"

cat > "$WORK/config/config.conf" <<EOF
COURSE_CODE="CSE210"
DEADLINE="2026-12-10 23:59"
ALLOWED_EXT="pdf docx zip"
MAX_SIZE_KB="100"
SUBMISSION_DIR="$WORK/submissions"
STUDENT_FILE="$WORK/data/students.csv"
REPORT_DIR="$WORK/reports"
LOG_FILE="$WORK/logs/test.log"
SCAN_FILE="$WORK/data/last_scan.csv"
EOF

cat > "$WORK/data/students.csv" <<EOF
20255103001,Rahim Uddin
20255103005,Nusrat Jahan
20255103012,Tanvir Ahmed
20255103018,Sadia Islam
20255103021,Mehedi Hasan
20255103027,Farhana Akter
EOF

export SG_CONFIG="$WORK/config/config.conf"
APP="$TEST_ROOT/submitguard.sh"
SUB="$WORK/submissions"

PASSED=0
FAILED=0
CASE_NO=0

make_file() {
    printf 'test content\n' > "$SUB/$1"
    touch -d "$2" "$SUB/$1"
}

status_of() {
    awk -F'|' -v f="$1" '$1 == f { print $3 }' "$WORK/data/last_scan.csv"
}

reason_of() {
    awk -F'|' -v f="$1" '$1 == f { print $4 }' "$WORK/data/last_scan.csv"
}

check() {
    local title="$1"
    local expected="$2"
    local actual="$3"
    CASE_NO=$((CASE_NO + 1))
    if [ "$expected" = "$actual" ]; then
        PASSED=$((PASSED + 1))
        printf "TC%02d  %-48s %-12s %-12s PASS\n" "$CASE_NO" "$title" "$expected" "$actual"
    else
        FAILED=$((FAILED + 1))
        printf "TC%02d  %-48s %-12s %-12s FAIL\n" "$CASE_NO" "$title" "$expected" "$actual"
    fi
}

echo "SubmitGuard Test Suite"
printf '%*s\n' 100 '' | tr ' ' '='
printf "%-5s %-48s %-12s %-12s %s\n" "ID" "Test case" "Expected" "Actual" "Result"
printf '%*s\n' 100 '' | tr ' ' '-'

"$APP" --scan >/dev/null 2>&1
check "Scan on an empty submission folder" "0" "$(wc -l < "$WORK/data/last_scan.csv")"

make_file "20255103001_RahimUddin_CSE210.pdf" "2026-12-09 10:00"
make_file "20255103005_NusratJahan_CSE210.docx" "2026-12-11 08:00"
make_file "assignment_final.pdf" "2026-12-09 10:00"
make_file "20255103012_TanvirAhmed_CSE210.exe" "2026-12-09 10:00"
make_file "20255103999_GhostStudent_CSE210.pdf" "2026-12-09 10:00"
make_file "20255103018_WrongName_CSE210.pdf" "2026-12-09 10:00"
make_file "20255103021_MehediHasan_CSE101.pdf" "2026-12-09 10:00"
make_file "20255103027_FarhanaAkter_CSE210.pdf" "2026-12-09 10:00"
: > "$SUB/20255103012_TanvirAhmed_CSE210.zip"
touch -d "2026-12-09 10:00" "$SUB/20255103012_TanvirAhmed_CSE210.zip"
head -c 204800 /dev/zero > "$SUB/20255103018_SadiaIslam_CSE210.pdf"
touch -d "2026-12-09 10:00" "$SUB/20255103018_SadiaIslam_CSE210.pdf"
make_file "20255103001_RahimUddin_CSE210.zip" "2026-12-10 09:00"

"$APP" --scan >/dev/null 2>&1

check "Correct file before deadline" "VALID" "$(status_of 20255103001_RahimUddin_CSE210.pdf)"
check "Correct file after deadline" "LATE" "$(status_of 20255103005_NusratJahan_CSE210.docx)"
check "File name in wrong format" "INVALID" "$(status_of assignment_final.pdf)"
check "Extension not allowed (.exe)" "INVALID" "$(status_of 20255103012_TanvirAhmed_CSE210.exe)"
check "Student ID not registered" "INVALID" "$(status_of 20255103999_GhostStudent_CSE210.pdf)"
check "Name does not match registered name" "INVALID" "$(status_of 20255103018_WrongName_CSE210.pdf)"
check "Wrong course code in file name" "INVALID" "$(status_of 20255103021_MehediHasan_CSE101.pdf)"
check "Empty file rejected" "1" "$(reason_of 20255103012_TanvirAhmed_CSE210.zip | grep -c 'empty')"
check "File larger than the size limit" "INVALID" "$(status_of 20255103018_SadiaIslam_CSE210.pdf)"
check "Second file from same student (duplicate)" "INVALID" "$(status_of 20255103001_RahimUddin_CSE210.zip)"
check "Total files recorded in scan" "11" "$(wc -l < "$WORK/data/last_scan.csv")"

check "Valid file count in summary" "2" "$("$APP" --report | sed 's/\x1b\[[0-9;]*m//g' | awk '/Valid \(on time\)/ { print $4 }')"
check "Missing students count" "3" "$("$APP" --missing | grep -Ec '^[0-9]+ ')"

"$APP" --export >/dev/null 2>&1
check "CSV report file created" "1" "$(ls "$WORK/reports"/report_*.csv 2>/dev/null | wc -l)"

"$APP" --check 20255103027 | sed 's/\x1b\[[0-9;]*m//g' | grep -q "Status     : VALID"
check "Check one student status" "0" "$?"

"$APP" --check abc >/dev/null 2>&1
check "Check with invalid ID returns error" "1" "$?"

"$APP" --wrongoption >/dev/null 2>&1
check "Unknown option exits with error code" "1" "$?"

export BASE_DIR="$TEST_ROOT"
export CONFIG_FILE="$SG_CONFIG"
source "$TEST_ROOT/lib/utils.sh"
source "$TEST_ROOT/lib/students.sh"
load_config

printf 'abc123\n' | add_student >/dev/null 2>&1
check "Add student with letters in ID rejected" "1" "$?"

printf '20255103001\n' | add_student >/dev/null 2>&1
check "Add student with existing ID rejected" "1" "$?"

printf '20255103060\nName123\n' | add_student >/dev/null 2>&1
check "Add student with digits in name rejected" "1" "$?"

printf '20255103060\nKarim Mia\n' | add_student >/dev/null 2>&1
check "Add valid student accepted" "0" "$?"

check "Student count after adding one" "7" "$(count_students)"

printf '20255103060\ny\n' | remove_student >/dev/null 2>&1
check "Remove existing student" "6" "$(count_students)"

printf '20255103070\nMd. Rahim\n' | add_student >/dev/null 2>&1
check "Add name with a dot accepted" "0" "$?"

printf '20255103071\nAbdul-Karim\n' | add_student >/dev/null 2>&1
check "Add name with a hyphen accepted" "0" "$?"

printf '20255103072\n-Karim\n' | add_student >/dev/null 2>&1
check "Add name starting with a hyphen rejected" "1" "$?"

make_file "20255103070_Md.Rahim_CSE210.pdf" "2026-12-09 10:00"
make_file "20255103071_Abdul-Karim_CSE210.pdf" "2026-12-09 10:00"
"$APP" --scan >/dev/null 2>&1
check "File name with a dot matches registered name" "VALID" "$(status_of 20255103070_Md.Rahim_CSE210.pdf)"
check "File name with a hyphen matches registered name" "VALID" "$(status_of 20255103071_Abdul-Karim_CSE210.pdf)"

is_valid_datetime "2026-13-45 99:99"
check "Invalid deadline format rejected" "1" "$?"

is_valid_datetime "2026-12-25 23:59"
check "Valid deadline format accepted" "0" "$?"

printf '%*s\n' 100 '' | tr ' ' '-'
echo "Total: $CASE_NO   Passed: $PASSED   Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
    exit 1
fi
