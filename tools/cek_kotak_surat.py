#!/usr/bin/env python3
"""Cek status kotak surat Icol <-> Antigravity.

Baca ANTIGRAVITY_INBOX.md + ANTIGRAVITY_OUTBOX.md di akar repo,
tampilkan jumlah tugas per status dan daftar tugas aktif.
Tanpa kredensial, tanpa jaringan. Jalankan dari folder repo:
    python3 tools/cek_kotak_surat.py
"""
import re
import sys
from collections import Counter
from pathlib import Path

STATUSES = ["BARU", "Dikerjakan", "Laporan", "Cek Icol"]


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    inbox = root / "ANTIGRAVITY_INBOX.md"
    outbox = root / "ANTIGRAVITY_OUTBOX.md"
    if not inbox.exists():
        print("ANTIGRAVITY_INBOX.md tidak ditemukan di", root)
        return 1

    text = inbox.read_text(encoding="utf-8")
    tasks = re.findall(
        r"^###\s+(T-\d+)\s+·\s+(.+?)\n- Status:\s*(\S.*?)\s*$",
        text,
        flags=re.MULTILINE,
    )
    counts = Counter(status for _, _, status in tasks)

    print("Kotak surat Icol <-> Antigravity")
    print("Tugas aktif:", len(tasks))
    for status in STATUSES:
        print(f"  {status}: {counts.get(status, 0)}")
    unknown = [s for s in counts if s not in STATUSES]
    for status in unknown:
        print(f"  {status} (status tidak dikenal!): {counts[status]}")
    for code, title, status in tasks:
        print(f"  [{status}] {code} {title}")
    if not tasks:
        print("  INBOX kosong = NIHIL, semua terbukti selesai.")

    if outbox.exists():
        reports = re.findall(
            r"^###\s+Laporan\s+(T-\d+)", outbox.read_text(encoding="utf-8"),
            flags=re.MULTILINE,
        )
        print("Laporan di OUTBOX:", len(reports), reports or "")
    return 0


if __name__ == "__main__":
    sys.exit(main())
