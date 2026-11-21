import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/verse_link/reference_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late KjvDatabase kjvDb;

  setUpAll(() {
    kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
  });

  tearDownAll(() {
    kjvDb.close();
  });

  group('KjvDatabase', () {
    test('contains all 66 canonical books (39 OT, 27 NT)', () {
      final all = kjvDb.getBooks();
      final ot = kjvDb.getBooks(testament: 'OT');
      final nt = kjvDb.getBooks(testament: 'NT');
      final alpha = kjvDb.getBooks(alphabetical: true);

      expect(all.length, 66);
      expect(ot.length, 39);
      expect(nt.length, 27);
      expect(all.first.name, 'Genesis');
      expect(all.last.name, 'Revelation');
      expect(alpha.first.name, '1 Chronicles');
    });

    test('loads authentic KJV verses', () {
      final gen1 = kjvDb.getChapterVerses(1, 1);
      expect(gen1.length, 31);
      expect(
        gen1.first.text,
        'In the beginning God created the heaven and the earth.',
      );

      final john3 = kjvDb.getChapterVerses(43, 3);
      final john316 = john3.firstWhere((v) => v.verse == 16);
      expect(
        john316.text,
        startsWith('For God so loved the world'),
      );
    });

    test('FTS5 supports exact word, exact phrase, testament filter, and safe escaping', () {
      final phraseHits = kjvDb.searchVerses(
        'For God so loved the world',
        exactPhrase: true,
      );
      expect(phraseHits.length, 1);
      expect(phraseHits.first.bookName, 'John');
      expect(phraseHits.first.chapter, 3);
      expect(phraseHits.first.verse, 16);

      final otOnly = kjvDb.searchVerses('shepherd', testament: 'OT');
      expect(otOnly, isNotEmpty);
      expect(otOnly.every((r) => r.bookId <= 39), isTrue);

      // Punctuation and FTS operators should never crash FTS5 MATCH.
      expect(() => kjvDb.searchVerses('Lord?!*:()'), returnsNormally);
    });
  });

  group('ReferenceParser', () {
    test('parses single verse, verse range, chapter, and abbreviations', () {
      final books = kjvDb.getBooks();

      final john316 = ReferenceParser.parse('John 3:16', books);
      expect(john316?.bookId, 43);
      expect(john316?.chapter, 3);
      expect(john316?.verseStart, 16);
      expect(john316?.displayLabel, 'John 3:16');

      final ps23 = ReferenceParser.parse('Psalm 23', books);
      expect(ps23?.bookId, 19);
      expect(ps23?.chapter, 23);
      expect(ps23?.isChapterOnly, isTrue);
      expect(ps23?.displayLabel, 'Psalms 23');

      final range = ReferenceParser.parse('1 Cor 13:4-7', books);
      expect(range?.bookId, 46);
      expect(range?.chapter, 13);
      expect(range?.verseStart, 4);
      expect(range?.verseEnd, 7);
      expect(range?.displayLabel, '1 Corinthians 13:4-7');

      expect(ReferenceParser.parse('Genesis 999', books), isNull);
      expect(ReferenceParser.parse('NotABook 1:1', books), isNull);
    });
  });
}
