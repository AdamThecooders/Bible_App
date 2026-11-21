"""Build the bundled read-only KJV SQLite + FTS5 asset database.

Usage:
    python scripts/build_kjv_db.py --input <path-to-en_kjv.json> --output assets/db/kjv.db
"""

from __future__ import annotations

import argparse
import json
import sqlite3
from pathlib import Path

ENGLISH_ABBREVS: list[str] = [
    "Gen", "Exod", "Lev", "Num", "Deut", "Josh", "Judg", "Ruth",
    "1 Sam", "2 Sam", "1 Kgs", "2 Kgs", "1 Chr", "2 Chr", "Ezra", "Neh",
    "Esth", "Job", "Ps", "Prov", "Eccl", "Song", "Isa", "Jer",
    "Lam", "Ezek", "Dan", "Hos", "Joel", "Amos", "Obad", "Jonah",
    "Mic", "Nah", "Hab", "Zeph", "Hag", "Zech", "Mal",
    "Matt", "Mark", "Luke", "John", "Acts", "Rom", "1 Cor", "2 Cor",
    "Gal", "Eph", "Phil", "Col", "1 Thess", "2 Thess", "1 Tim", "2 Tim",
    "Titus", "Phlm", "Heb", "Jas", "1 Pet", "2 Pet", "1 John", "2 John",
    "3 John", "Jude", "Rev",
]


def build_database(input_path: Path, output_path: Path) -> None:
    raw_books = json.loads(input_path.read_text(encoding="utf-8-sig"))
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
            book_id = idx + 1
            name = book["name"].strip()
            abbrev = ENGLISH_ABBREVS[idx]
            testament = "OT" if book_id <= 39 else "NT"
            chapters = book["chapters"]
            book_verse_count = sum(len(ch) for ch in chapters)

            cur.execute(
                """
                INSERT INTO books (id, name, abbrev, testament, chapter_count, verse_count)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (book_id, name, abbrev, testament, len(chapters), book_verse_count),
            )

            verse_rows = []
            for ch_idx, verses in enumerate(chapters):
                chapter_num = ch_idx + 1
                for v_idx, verse_text in enumerate(verses):
                    verse_num = v_idx + 1
                    verse_rows.append((book_id, chapter_num, verse_num, verse_text.strip()))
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
                ("translation", "KJV (1769)"),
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
            WHERE verses_fts MATCH '"In the beginning"'
            ORDER BY v.id
            """
        ).fetchall()
        john_3_16 = cur.execute(
            """
            SELECT v.text FROM verses v
            JOIN books b ON b.id = v.book_id
            WHERE b.name = 'John' AND v.chapter = 3 AND v.verse = 16
            """
        ).fetchone()

        print(f"Books: {book_count} (OT={ot_count}, NT={nt_count})")
        print(f"Verses: {verse_count}")
        print(f"FTS5 phrase hits for '\"In the beginning\"': {len(phrase_hits)}")
        print(f"John 3:16: {john_3_16[0] if john_3_16 else 'MISSING'}")

        assert book_count == 66, f"Expected 66 books, got {book_count}"
        assert ot_count == 39 and nt_count == 27
        assert verse_count == 31102, f"Expected 31102 verses, got {verse_count}"
        assert len(phrase_hits) >= 2
        assert john_3_16 and "For God so loved the world" in john_3_16[0]
    finally:
        conn.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Build bundled KJV SQLite database.")
    parser.add_argument(
        "--input",
        type=Path,
        default=Path("en_kjv.json"),
        help="Path to raw KJV JSON file.",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("assets/db/kjv.db"),
        help="Output SQLite database path.",
    )
    args = parser.parse_args()
    build_database(args.input, args.output)
    verify_database(args.output)


if __name__ == "__main__":
    main()
