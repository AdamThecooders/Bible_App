"""Build the bundled read-only Tagalog (Ang Dating Biblia 1905) SQLite + FTS5 asset database.

Usage:
    python scripts/build_tagalog_db.py --input <path-to-tagalog.json> --output assets/db/tagalog.db
"""

from __future__ import annotations

import argparse
import json
import re
import sqlite3
from pathlib import Path

TAGALOG_ABBREVS: list[str] = [
    "Gen", "Exo", "Lev", "Bil", "Deut", "Jos", "Huk", "Ruth",
    "1 Sam", "2 Sam", "1 Har", "2 Har", "1 Cro", "2 Cro", "Ezr", "Neh",
    "Est", "Job", "Awit", "Kaw", "Mang", "Awit S", "Isa", "Jer",
    "Pan", "Eze", "Dan", "Ose", "Joel", "Amos", "Oba", "Jon",
    "Mik", "Nah", "Hab", "Zef", "Hag", "Zac", "Mal",
    "Mat", "Mar", "Luc", "Juan", "Gawa", "Rom", "1 Cor", "2 Cor",
    "Gal", "Efe", "Fil", "Col", "1 Tes", "2 Tes", "1 Tim", "2 Tim",
    "Tito", "Flm", "Heb", "San", "1 Ped", "2 Ped", "1 Juan", "2 Juan",
    "3 Juan", "Jud", "Pah",
]


def _clean_text(text: str) -> str:
    # Normalize any stray whitespace while keeping authentic 1905 punctuation.
    return re.sub(r"\s+", " ", text).strip()


def build_database(input_path: Path, output_path: Path) -> None:
    raw_payload = json.loads(input_path.read_text(encoding="utf-8-sig"))
    raw_books = raw_payload["books"] if isinstance(raw_payload, dict) else raw_payload
    if len(raw_books) != 66:
        raise ValueError(f"Expected 66 books, found {len(raw_books)}")

    output_path.parent.mkdir(parents=True, exist_ok=True)
    if output_path.exists():
        output_path.unlink()

    conn = sqlite3.connect(output_path)
    try:
        cur = conn.cursor()
        cur.executescript(
            """
            PRAGMA journal_mode = OFF;
            PRAGMA synchronous = OFF;

            CREATE TABLE metadata (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );

            CREATE TABLE books (
                id INTEGER PRIMARY KEY,
                name TEXT NOT NULL,
                abbrev TEXT NOT NULL,
                testament TEXT NOT NULL CHECK (testament IN ('OT', 'NT')),
                chapter_count INTEGER NOT NULL,
                verse_count INTEGER NOT NULL
            );

            CREATE TABLE verses (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                book_id INTEGER NOT NULL REFERENCES books(id),
                chapter INTEGER NOT NULL,
                verse INTEGER NOT NULL,
                text TEXT NOT NULL,
                UNIQUE(book_id, chapter, verse)
            );

            CREATE INDEX idx_verses_book_chapter ON verses(book_id, chapter, verse);

            CREATE VIRTUAL TABLE verses_fts USING fts5(
                text,
                content='verses',
                content_rowid='id',
                tokenize='unicode61'
            );
            """
        )

        total_verses = 0
        for idx, book in enumerate(raw_books):
            book_id = int(book.get("nr", idx + 1))
            if book_id != idx + 1:
                raise ValueError(f"Unexpected book number {book_id} at index {idx}")
            name = book["name"].strip()
            abbrev = TAGALOG_ABBREVS[idx]
            testament = "OT" if book_id <= 39 else "NT"
            chapters = book["chapters"]
            book_verse_count = sum(len(ch["verses"]) for ch in chapters)

            cur.execute(
                """
                INSERT INTO books (id, name, abbrev, testament, chapter_count, verse_count)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (book_id, name, abbrev, testament, len(chapters), book_verse_count),
            )

            verse_rows = []
            for ch in chapters:
                chapter_num = int(ch["chapter"])
                for v in ch["verses"]:
                    verse_num = int(v["verse"])
                    verse_rows.append(
                        (book_id, chapter_num, verse_num, _clean_text(v["text"]))
                    )
                    total_verses += 1

            cur.executemany(
                "INSERT INTO verses (book_id, chapter, verse, text) VALUES (?, ?, ?, ?)",
                verse_rows,
            )

        cur.execute("INSERT INTO verses_fts(verses_fts) VALUES('rebuild');")
        cur.execute("INSERT INTO verses_fts(verses_fts) VALUES('optimize');")

        cur.executemany(
            "INSERT INTO metadata (key, value) VALUES (?, ?)",
            [
                ("translation", "Ang Dating Biblia (1905)"),
                ("language", "tl"),
                ("schema_version", "1"),
                ("book_count", "66"),
                ("verse_count", str(total_verses)),
            ],
        )

        conn.commit()
        cur.execute("VACUUM;")
        conn.commit()
    finally:
        conn.close()


def verify_database(db_path: Path) -> None:
    conn = sqlite3.connect(db_path)
    try:
        cur = conn.cursor()
        book_count = cur.execute("SELECT COUNT(*) FROM books").fetchone()[0]
        ot_count = cur.execute("SELECT COUNT(*) FROM books WHERE testament='OT'").fetchone()[0]
        nt_count = cur.execute("SELECT COUNT(*) FROM books WHERE testament='NT'").fetchone()[0]
        verse_count = cur.execute("SELECT COUNT(*) FROM verses").fetchone()[0]
        phrase_hits = cur.execute(
            """
            SELECT b.name, v.chapter, v.verse, v.text
            FROM verses_fts f
            JOIN verses v ON v.id = f.rowid
            JOIN books b ON b.id = v.book_id
            WHERE verses_fts MATCH '"Nang pasimula"'
            ORDER BY v.id
            """
        ).fetchall()
        john_3_16 = cur.execute(
            """
            SELECT v.text FROM verses v
            JOIN books b ON b.id = v.book_id
            WHERE b.id = 43 AND v.chapter = 3 AND v.verse = 16
            """
        ).fetchone()
        html_count = cur.execute(
            "SELECT COUNT(*) FROM verses WHERE text LIKE '%<%' OR text LIKE '%>%'"
        ).fetchone()[0]

        print(f"Books: {book_count} (OT={ot_count}, NT={nt_count})")
        print(f"Verses: {verse_count}")
        print(f"HTML-tag verses: {html_count}")
        print(f"FTS5 phrase hits for '\"Nang pasimula\"': {len(phrase_hits)}")
        print(f"Juan 3:16: {john_3_16[0] if john_3_16 else 'MISSING'}")

        assert book_count == 66, f"Expected 66 books, got {book_count}"
        assert ot_count == 39 and nt_count == 27
        assert verse_count == 31102, f"Expected 31102 verses, got {verse_count}"
        assert len(phrase_hits) >= 2
        assert john_3_16 and "pagsinta ng Dios" in john_3_16[0]
    finally:
        conn.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Build bundled Tagalog SQLite database.")
    parser.add_argument(
        "--input",
        type=Path,
        default=Path("tagalog.json"),
        help="Path to raw Tagalog Bible JSON file.",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("assets/db/tagalog.db"),
        help="Output SQLite database path.",
    )
    args = parser.parse_args()
    build_database(args.input, args.output)
    verify_database(args.output)


if __name__ == "__main__":
    main()
