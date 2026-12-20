# SubmitGuard - Assignment Submission Checker

SubmitGuard is a command-line tool written in Bash. It helps a teacher or class representative check student assignment submissions quickly and without mistakes. Instead of opening every file by hand, you put all the submitted files in one folder and let SubmitGuard check them.

This project was made for CSE 210 (Operating Systems Lab) at BUBT.

## The Problem

When 50 or 60 students send their assignments, many of them make small mistakes: wrong file name, wrong file type, empty file, late submission, or two files from the same student. Checking all of this manually takes a lot of time and some mistakes are always missed.

## Features

- Student list management (add, view, search, remove)
- Checks every file name against the format `ID_Name_Course.ext`
- Checks the student ID and name against the registered student list
- Checks the course code, allowed file types, empty files and maximum file size
- Detects duplicate submissions from the same student
- Detects late submissions and tells how late they are
- Summary report with submission rate
- Lists the students who did not submit anything valid
- Lists late files and rejected files with the exact reason
- Check the status of one student by ID
- Export the full report as a CSV file
- Change the deadline, course code, file types and size limit from inside the program
- Activity log of everything done
- Menu mode and direct command line options

## Requirements

- Linux (tested on Ubuntu) with Bash 4 or newer
- Standard tools: `grep`, `sed`, `awk`, `find`, `stat`, `date`, `sort`, `cut`

No extra package is needed.

## How to Set Up

Open a Linux terminal (or WSL) before running these commands.

```bash
git clone https://github.com/Eusha-blip/SubmitGuard-Assignment-Submission-Checker.git
cd SubmitGuard-Assignment-Submission-Checker
chmod +x submitguard.sh scripts/setup_sample.sh tests/run_tests.sh
bash scripts/setup_sample.sh
```

The last command creates some sample submission files so you can try the tool at once.

**Important:** SubmitGuard decides "late" from the last modified time of each file. A `git clone`, copy or zip can change that time, so always run `bash scripts/setup_sample.sh` before a demo. The script deletes everything inside `submissions/` and restores the sample files (from `scripts/sample_files/`) with their original times. Do not run it on a folder that holds real submissions.

## How to Run

Menu mode:

```bash
./submitguard.sh
```

Direct options:

| Option | What it does |
|--------|--------------|
| `./submitguard.sh -s` or `--scan` | Scan the submission folder and check every file |
| `./submitguard.sh -r` or `--report` | Show the summary |
| `./submitguard.sh -m` or `--missing` | List students with no valid submission |
| `./submitguard.sh -p` or `--problems` | List late and rejected files |
| `./submitguard.sh -c 20255103038` | Show the status of one student |
| `./submitguard.sh -e` or `--export` | Export the report to a CSV file |
| `./submitguard.sh -l` or `--log` | Show the recent log |
| `./submitguard.sh -h` or `--help` | Show help |

Run the test suite:

```bash
bash tests/run_tests.sh
```

## Required File Name Format

```
StudentID_StudentName_CourseCode.extension
```

Example: `20255103038_UmmeHabiba_CSE210.pdf`

The name part has no spaces. It may contain English letters, dots and hyphens (for example `Md.Rahim` or `Abdul-Karim`) and must start with a letter. Upper and lower case, spaces, dots and hyphens are ignored when matching the registered name, so the registered name `Md. Rahim` matches the file name `Md.Rahim`.

## Validation Rules

| Check | Result if it fails |
|-------|--------------------|
| File name follows the format | INVALID |
| Course code matches the configured course | INVALID |
| File type is in the allowed list | INVALID |
| Student ID is in the student list | INVALID |
| Name in the file matches the registered name | INVALID |
| File is not empty | INVALID |
| File size is within the limit | INVALID |
| Student has no earlier accepted file | INVALID (duplicate) |
| File was modified before the deadline | VALID, otherwise LATE |

### Limitations

- Only the file name, type, size and modified time are checked. The content of the file is not opened, so a file of the wrong kind with a correct name and extension (for example an `.exe` renamed to `.pdf`) is accepted.
- File names and student names accept English letters only (plus dots and hyphens in names).

## Directory Structure

```
SubmitGuard/
├── submitguard.sh          Main script with the menu and command line options
├── config/
│   └── config.conf         Course code, deadline, allowed types, size limit, paths
├── lib/
│   ├── utils.sh            Colors, messages, validation and helper functions
│   ├── students.sh         Student management functions
│   ├── checker.sh          File checking and scanning logic
│   ├── report.sh           Summary, missing list, status check and CSV export
│   └── settings.sh         Settings menu functions
├── data/
│   ├── students.csv        Sample student list (ID,Name)
│   └── last_scan.csv       Result of the last scan (created when you scan)
├── submissions/            Put the submitted files here
├── reports/                Exported CSV reports are saved here
├── logs/                   Activity log is saved here
├── scripts/
│   ├── setup_sample.sh     Restores the sample submission files with their original times
│   └── sample_files/       The sample files that setup_sample.sh copies
└── tests/
    └── run_tests.sh        Automated test cases
```

## Configuration

All settings are in `config/config.conf`. You can edit the file or use option 8 in the menu.

```
COURSE_CODE="CSE210"
DEADLINE="2026-12-10 23:59"
ALLOWED_EXT="pdf docx zip"
MAX_SIZE_KB="5120"
```

## Team

| Member | Name / ID |
|--------|-----------|
| 1 | Umme Habiba / 20255103038 |
| 2 | Nurani Akter Mim / 20255103009 |
| 3 | Nowrin Ahmed Tasnim / 20255103024 |
| 4 | Shariya Islam Eyana / 20255103004 |
