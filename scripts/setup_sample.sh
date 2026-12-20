#!/bin/bash

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="$BASE_DIR/submissions"

mkdir -p "$TARGET"
find "$TARGET" -maxdepth 1 -type f ! -name '.gitkeep' -delete

SAMPLE_DIR="$BASE_DIR/scripts/sample_files"

make_file() {
    local name="$1"
    local when="$2"
    if [ -f "$SAMPLE_DIR/$name" ]; then
        cp "$SAMPLE_DIR/$name" "$TARGET/$name"
    else
        printf 'Sample assignment content for %s\n' "$name" > "$TARGET/$name"
        for i in 1 2 3 4 5; do
            printf 'Line %s of the sample submission.\n' "$i" >> "$TARGET/$name"
        done
    fi
    touch -d "$when" "$TARGET/$name"
}

make_file "20255103001_RahimUddin_CSE210.pdf" "2026-12-08 10:15"
make_file "20255103005_NusratJahan_CSE210.docx" "2026-12-09 21:40"
make_file "20255103012_TanvirAhmed_CSE210.zip" "2026-12-11 09:30"
make_file "20255103018_SadiaIslam_CSE210.pdf" "2026-12-10 18:05"
make_file "20255103021_MehediHasan_CSE210.pdf" "2026-12-07 14:20"
make_file "20255103033_ImranHossain_CSE210.exe" "2026-12-09 11:00"
make_file "20255103038_UmmeHabiba_CSE210.pdf" "2026-12-09 16:45"
make_file "20255103038_UmmeHabiba_CSE210.docx" "2026-12-10 08:10"
make_file "20255103099_UnknownStudent_CSE210.pdf" "2026-12-08 12:00"
make_file "assignment_final.pdf" "2026-12-09 22:30"

: > "$TARGET/20255103049_MimChowdhury_CSE210.pdf"
touch -d "2026-12-10 20:00" "$TARGET/20255103049_MimChowdhury_CSE210.pdf"

echo "Sample submission files created in $TARGET"
ls -l "$TARGET"
