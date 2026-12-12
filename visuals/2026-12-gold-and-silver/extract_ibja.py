"""Extract the IBJA 999 PM history from the retained first-party PDF snapshots."""
from collections import defaultdict
from datetime import date, datetime
from pathlib import Path
import csv
import re

import pymupdf

LOCAL = Path(__file__).resolve().parent / "data" / "local"
START, END = date(2026, 1, 1), date(2026, 12, 11)
LONG_DATE = r"(\d{1,2})\s*(?:st|nd|rd|th)?\s+([A-Za-z]{3,9})\s*(20\d{2})"
RATE = r"([\d,]{5,7})"
BASE = "https://www.ibja.co/Upload/IBJA_Bullion%20Daily%20Report%20-%20"
ARCHIVE = "https://www.ibjarates.com/UploadedFiles/30DaysPdf/"
ARCHIVE_SUFFIX = "_Daily%20Opening%20and%20Closing%20Market%20Rate.pdf"
MONTHLY = {
    "ibja-june-25-30day.pdf": ARCHIVE + "Pdf_8359_20260625134429025" + ARCHIVE_SUFFIX,
    "ibja-november-13-30day.pdf": ARCHIVE + "Pdf_1633_20261113124802509" + ARCHIVE_SUFFIX,
    "ibja-december-11-30day.pdf": ARCHIVE + "Pdf_4582_20261211123909982" + ARCHIVE_SUFFIX,
}


def date_parts(day, month, year):
    return datetime.strptime(f"{day} {month[:3]} {year}", "%d %b %Y").date()


def first_page(path):
    with pymupdf.open(path) as document:
        return document[0].get_text()


def add(sources, day, value, priority, url):
    if START <= day <= END and day.weekday() < 5:
        sources[day][priority].add((int(value.replace(",", "")), url))


def extract_reports(sources):
    for path in sorted((LOCAL / "ibja-reports").glob("*.pdf")):
        report = date.fromisoformat(path.stem[:10])
        url = BASE + report.strftime("%d-%m-%Y") + path.stem[10:] + ".pdf"
        text = first_page(path)
        header = re.search(r"Date:\s+" + LONG_DATE, text)
        if not header or date_parts(*header.groups()) != report:
            print(f"Ignored {path.name}: printed report date differs from filename")
            continue
        units = re.search(r"as of\s+" + LONG_DATE + r"\s+Gold is Rs\s*/\s*10\s*Gm", text, re.I)
        pm = re.search(r"Gold\s+999\s+" + RATE + r"\s+([\d,]{5,7}|-)", text)
        if not units or not pm:
            raise ValueError(f"Could not verify gold units or the PM field in {path.name}")
        dated = date_parts(*units.groups())
        watch = re.search(r"SILVER\*\s+(.*?)Gold and Silver 999 Watch", text, re.S | re.I)
        rows = []
        if watch:
            for day, month, year, value, _ in re.findall(LONG_DATE + r"\s+" + RATE + r"\s+" + RATE, watch[1]):
                observed = date_parts(day, month, year)
                # Some reports have stale month labels in their four-day watch tables.
                if 0 < (report - observed).days <= 12:
                    rows.append((observed, value))
                    add(sources, observed, value, 1, url)
        primary_value = pm[2].replace(",", "")
        stale = any(day > dated and value.replace(",", "") == primary_value for day, value in rows)
        if primary_value != "-" and 0 < (report - dated).days <= 7 and not stale:
            add(sources, dated, primary_value, 2, url)


def extract_month(sources, name, url):
    text = first_page(LOCAL / name)
    if "10 Gms" not in text or not re.search(r"Gold 999\s*\(PM\s+Price\)", text):
        raise ValueError("IBJA monthly PDF column units could not be verified")
    for row in re.split(r"(?=\b\d{1,2}-[A-Za-z]{3}-26\b)", text)[1:]:
        fields = row.split()
        observed = datetime.strptime(fields[0], "%d-%b-%y").date()
        if len(fields) >= 3 and fields[1].isdigit() and fields[2].isdigit():
            add(sources, observed, fields[2], 3, url)


def main():
    sources = defaultdict(lambda: defaultdict(set))
    extract_reports(sources)
    for name, url in MONTHLY.items():
        extract_month(sources, name, url)
    rows = []
    for day, levels in sorted(sources.items()):
        priority = max(levels)
        best = sorted(levels[priority])
        if len({rate for rate, _ in best}) > 1:
            raise ValueError(f"Conflicting same-priority IBJA prices for {day}: {best}")
        rate, url = best[0]
        if any(value != rate for alternatives in levels.values() for value, _ in alternatives):
            print(f"IBJA {day}: retained {rate} from {url}")
        rows.append((day, rate, url))
    with (LOCAL / "ibja-gold-999-pm.csv").open("w", newline="", encoding="utf-8") as output:
        writer = csv.writer(output)
        writer.writerow(("date", "inr_per_10g", "source_url"))
        writer.writerows(rows)
    print(f"{len(rows)} IBJA PM rates, {rows[0][0]} through {rows[-1][0]}")


if __name__ == "__main__":
    main()
