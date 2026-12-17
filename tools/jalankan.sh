#!/usr/bin/env bash
# Menjalankan satu perintah. Bila gagal, baris error ditampilkan sebagai anotasi di halaman run
# (tab Actions) agar penyebabnya terbaca tanpa membuka log lengkap.
set -o pipefail
"$@" 2>&1 | tee /tmp/keluaran.txt
kode=$?
if [ $kode -ne 0 ]; then
  ringkas() { sed 's/%/%25/g' | sed ':a;N;$!ba;s/\n/%0A/g'; }
  penting=$(grep -E "error|Error|ERROR|because|FAILURE|What went wrong|Could not|version solving" /tmp/keluaran.txt | head -40 | ringkas)
  akhir=$(tail -40 /tmp/keluaran.txt | ringkas)
  echo "::error title=Gagal: $1 $2::${penting}"
  echo "::error title=40 baris terakhir::${akhir}"
fi
exit $kode
