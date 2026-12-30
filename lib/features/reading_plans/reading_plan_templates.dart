import 'reading_plan_models.dart';

/// Canonical KJV chapter counts for all 66 books (bookId 1..66).
const Map<int, int> _canonicalChapterCounts = {
  1: 50,
  2: 40,
  3: 27,
  4: 36,
  5: 34,
  6: 24,
  7: 21,
  8: 4,
  9: 31,
  10: 24,
  11: 22,
  12: 25,
  13: 29,
  14: 36,
  15: 10,
  16: 13,
  17: 10,
  18: 42,
  19: 150,
  20: 31,
  21: 12,
  22: 8,
  23: 66,
  24: 52,
  25: 5,
  26: 48,
  27: 12,
  28: 14,
  29: 3,
  30: 9,
  31: 1,
  32: 4,
  33: 7,
  34: 3,
  35: 3,
  36: 3,
  37: 2,
  38: 14,
  39: 4,
  40: 28,
  41: 16,
  42: 24,
  43: 21,
  44: 28,
  45: 16,
  46: 16,
  47: 13,
  48: 6,
  49: 6,
  50: 4,
  51: 4,
  52: 5,
  53: 3,
  54: 6,
  55: 4,
  56: 3,
  57: 1,
  58: 13,
  59: 5,
  60: 5,
  61: 3,
  62: 5,
  63: 1,
  64: 1,
  65: 1,
  66: 22,
};

/// Chronological-order book ID sequence for the 1-Year Chronological Bible plan.
/// Places Job in the patriarchal era, Psalms/Wisdom in their historical era,
/// and Prophets/Epistles alongside the narrative books they belong to.
const List<int> _chronologicalBookOrder = [
  1, // Genesis
  18, // Job
  2, // Exodus
  3, // Leviticus
  4, // Numbers
  5, // Deuteronomy
  6, // Joshua
  7, // Judges
  8, // Ruth
  9, // 1 Samuel
  10, // 2 Samuel
  19, // Psalms
  11, // 1 Kings
  20, // Proverbs
  21, // Ecclesiastes
  22, // Song of Solomon
  13, // 1 Chronicles
  12, // 2 Kings
  14, // 2 Chronicles
  29, // Joel
  31, // Obadiah
  32, // Jonah
  30, // Amos
  28, // Hosea
  23, // Isaiah
  33, // Micah
  34, // Nahum
  36, // Zephaniah
  24, // Jeremiah
  25, // Lamentations
  35, // Habakkuk
  27, // Daniel
  26, // Ezekiel
  15, // Ezra
  37, // Haggai
  38, // Zechariah
  17, // Esther
  16, // Nehemiah
  39, // Malachi
  40, // Matthew
  41, // Mark
  42, // Luke
  43, // John
  44, // Acts
  59, // James
  48, // Galatians
  52, // 1 Thessalonians
  53, // 2 Thessalonians
  46, // 1 Corinthians
  47, // 2 Corinthians
  45, // Romans
  49, // Ephesians
  50, // Philippians
  51, // Colossians
  57, // Philemon
  54, // 1 Timothy
  56, // Titus
  60, // 1 Peter
  61, // 2 Peter
  55, // 2 Timothy
  65, // Jude
  58, // Hebrews
  62, // 1 John
  63, // 2 John
  64, // 3 John
  66, // Revelation
];

List<({int bookId, int chapter})> _chaptersForBookIds(List<int> bookIds) {
  final list = <({int bookId, int chapter})>[];
  for (final id in bookIds) {
    final count = _canonicalChapterCounts[id] ?? 0;
    for (var ch = 1; ch <= count; ch++) {
      list.add((bookId: id, chapter: ch));
    }
  }
  return list;
}

/// Popular, offline-ready Bible reading plan templates inspired by classic
/// YouVersion / Bible Gateway / chronological reading schedules.
class ReadingPlanTemplates {
  ReadingPlanTemplates._();

  static final List<ReadingPlan> all = [
    _peaceAndTrust7Days(),
    _faithAndPrayer7Days(),
    _gospels30Days(),
    _psalmsAndProverbs30Days(),
    _newTestament90Days(),
    _chronologicalWholeBible365Days(),
  ];

  static ReadingPlan? findById(String id) {
    return all.where((p) => p.id == id).firstOrNull;
  }

  static ReadingPlan _peaceAndTrust7Days() {
    return const ReadingPlan(
      id: 'tpl_7d_peace',
      title: 'Peace & Trust',
      description: '7-day topical devotional through comforting Psalms and Gospel promises.',
      category: 'Topical',
      days: [
        ReadingPlanDay(
          dayNumber: 1,
          title: 'The Lord Is My Shepherd',
          passages: [ReadingPassage(bookId: 19, chapterStart: 23)],
        ),
        ReadingPlanDay(
          dayNumber: 2,
          title: 'Strength in Waiting',
          passages: [ReadingPassage(bookId: 23, chapterStart: 40)],
        ),
        ReadingPlanDay(
          dayNumber: 3,
          title: 'Seek First His Kingdom',
          passages: [
            ReadingPassage(
              bookId: 40,
              chapterStart: 6,
              verseStart: 25,
              verseEnd: 34,
            ),
          ],
        ),
        ReadingPlanDay(
          dayNumber: 4,
          title: 'A Quiet Heart',
          passages: [ReadingPassage(bookId: 19, chapterStart: 46)],
        ),
        ReadingPlanDay(
          dayNumber: 5,
          title: 'My Peace I Give Unto You',
          passages: [ReadingPassage(bookId: 43, chapterStart: 14)],
        ),
        ReadingPlanDay(
          dayNumber: 6,
          title: 'Peace That Passes Understanding',
          passages: [
            ReadingPassage(
              bookId: 50,
              chapterStart: 4,
              verseStart: 4,
              verseEnd: 9,
            ),
          ],
        ),
        ReadingPlanDay(
          dayNumber: 7,
          title: 'Dwelling in Safety',
          passages: [ReadingPassage(bookId: 19, chapterStart: 91)],
        ),
      ],
    );
  }

  static ReadingPlan _faithAndPrayer7Days() {
    return const ReadingPlan(
      id: 'tpl_7d_faith',
      title: 'Faith & Prayer',
      description: '7-day sprint building daily prayer habits and steady faith.',
      category: 'Topical',
      days: [
        ReadingPlanDay(
          dayNumber: 1,
          title: 'One Thing Have I Desired',
          passages: [ReadingPassage(bookId: 19, chapterStart: 27)],
        ),
        ReadingPlanDay(
          dayNumber: 2,
          title: 'Trust With All Thine Heart',
          passages: [ReadingPassage(bookId: 20, chapterStart: 3)],
        ),
        ReadingPlanDay(
          dayNumber: 3,
          title: 'Ask, Seek, Knock',
          passages: [
            ReadingPassage(
              bookId: 40,
              chapterStart: 7,
              verseStart: 7,
              verseEnd: 14,
            ),
          ],
        ),
        ReadingPlanDay(
          dayNumber: 4,
          title: 'Teach Us to Pray',
          passages: [
            ReadingPassage(
              bookId: 42,
              chapterStart: 11,
              verseStart: 1,
              verseEnd: 13,
            ),
          ],
        ),
        ReadingPlanDay(
          dayNumber: 5,
          title: 'More Than Conquerors',
          passages: [
            ReadingPassage(
              bookId: 45,
              chapterStart: 8,
              verseStart: 26,
              verseEnd: 39,
            ),
          ],
        ),
        ReadingPlanDay(
          dayNumber: 6,
          title: 'Heroes of Faith',
          passages: [ReadingPassage(bookId: 58, chapterStart: 11)],
        ),
        ReadingPlanDay(
          dayNumber: 7,
          title: 'Ask in Faith, Nothing Wavering',
          passages: [ReadingPassage(bookId: 59, chapterStart: 1)],
        ),
      ],
    );
  }

  static ReadingPlan _gospels30Days() {
    final chapters = _chaptersForBookIds([40, 41, 42, 43]);
    final days = ReadingScheduleGenerator.fromChapterSequence(
      chapters: chapters,
      targetDays: 30,
    );
    return ReadingPlan(
      id: 'tpl_30d_gospels',
      title: 'The Gospels in 30 Days',
      description: 'Walk through Matthew, Mark, Luke, and John (~3 chapters daily).',
      category: 'Gospels',
      days: days,
    );
  }

  static ReadingPlan _psalmsAndProverbs30Days() {
    // 150 Psalms (5 per day) + 31 Proverbs (1 per day, with 30-31 on Day 30).
    final days = List<ReadingPlanDay>.generate(30, (idx) {
      final day = idx + 1;
      final psalmStart = idx * 5 + 1;
      final psalmEnd = psalmStart + 4;
      return ReadingPlanDay(
        dayNumber: day,
        passages: [
          ReadingPassage(
            bookId: 19,
            chapterStart: psalmStart,
            chapterEnd: psalmEnd,
          ),
          ReadingPassage(
            bookId: 20,
            chapterStart: day,
            chapterEnd: day == 30 ? 31 : null,
          ),
        ],
      );
    });
    return ReadingPlan(
      id: 'tpl_30d_wisdom',
      title: 'Psalms & Proverbs',
      description: 'Daily worship and practical wisdom: 5 Psalms and 1 Proverb each day.',
      category: 'Wisdom',
      days: days,
    );
  }

  static ReadingPlan _newTestament90Days() {
    final ntBookIds = List<int>.generate(27, (i) => 40 + i);
    final chapters = _chaptersForBookIds(ntBookIds);
    final days = ReadingScheduleGenerator.fromChapterSequence(
      chapters: chapters,
      targetDays: 90,
    );
    return ReadingPlan(
      id: 'tpl_90d_nt',
      title: 'New Testament in 90 Days',
      description: 'Read all 260 New Testament chapters in three months (~3 chapters/day).',
      category: 'New Testament',
      days: days,
    );
  }

  static ReadingPlan _chronologicalWholeBible365Days() {
    final chapters = _chaptersForBookIds(_chronologicalBookOrder);
    final days = ReadingScheduleGenerator.fromChapterSequence(
      chapters: chapters,
      targetDays: 365,
    );
    return ReadingPlan(
      id: 'tpl_365d_chrono',
      title: 'Chronological Bible (1 Year)',
      description: 'Read all 66 books in historical order across 365 days.',
      category: 'Whole Bible',
      days: days,
    );
  }
}
