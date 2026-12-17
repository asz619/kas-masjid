#!/usr/bin/env bash
# Menjalankan satu perintah. Bila gagal, 80 baris terakhir keluarannya ditulis ke ringkasan build
# (halaman run di tab Actions) agar penyebabnya terbaca tanpa membuka log lengkap.
set -o pipefail
"$@" 2>&1 | tee /tmp/keluaran.txt
kode=$?
if [ $kode -ne 0 ]; then
  {
    echo "### Gagal: \`$*\`"
    echo '```'
    grep -E "error|Error|ERROR|because|FAILURE|What went wrong" /tmp/keluaran.txt | head -40
    echo '--- 80 baris terakhir ---'
    tail -80 /tmp/keluaran.txt
    echo '```'
  } >> "$GITHUB_STEP_SUMMARY"
fi
exit $kode
