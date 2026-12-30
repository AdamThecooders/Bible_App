import 'dart:convert';

import '../../core/database/app_database.dart';
import '../../core/database/kjv_database.dart';
import '../../core/verse_link/verse_anchor.dart';

class ReadingPassage {
  const ReadingPassage({
    required this.bookId,
    required this.chapterStart,
    this.chapterEnd,
    this.verseStart,
    this.verseEnd,
  });

  final int bookId;
  final int chapterStart;
  final int? chapterEnd;
  final int? verseStart;
  final int? verseEnd;

  int get effectiveChapterEnd =>
      chapterEnd != null && chapterEnd! >= chapterStart
          ? chapterEnd!
          : chapterStart;

  String displayLabel(KjvDatabase db) {
    final bookName = db.getBookById(bookId)?.name ?? 'Book $bookId';
    if (verseStart != null && verseStart! > 0) {
      if (verseEnd != null && verseEnd! > verseStart!) {
        return '$bookName $chapterStart:$verseStart-$verseEnd';
      }
      return '$bookName $chapterStart:$verseStart';
    }
    if (effectiveChapterEnd > chapterStart) {
      return '$bookName $chapterStart-$effectiveChapterEnd';
    }
    return '$bookName $chapterStart';
  }

  VerseAnchor toAnchor(KjvDatabase db) {
    final bookName = db.getBookById(bookId)?.name ?? 'Book $bookId';
    return VerseAnchor(
      bookId: bookId,
      bookName: bookName,
      chapter: chapterStart,
      verseStart: verseStart ?? 0,
      verseEnd: verseEnd,
    );
  }

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'chapterStart': chapterStart,
        if (chapterEnd != null) 'chapterEnd': chapterEnd,
        if (verseStart != null) 'verseStart': verseStart,
        if (verseEnd != null) 'verseEnd': verseEnd,
      };

  factory ReadingPassage.fromJson(Map<String, dynamic> json) {
    return ReadingPassage(
      bookId: json['bookId'] as int,
      chapterStart: json['chapterStart'] as int,
      chapterEnd: json['chapterEnd'] as int?,
      verseStart: json['verseStart'] as int?,
      verseEnd: json['verseEnd'] as int?,
    );
  }
}

class ReadingPlanDay {
  const ReadingPlanDay({
    required this.dayNumber,
    this.title = '',
    required this.passages,
  });

  final int dayNumber;
  final String title;
  final List<ReadingPassage> passages;

  String summaryLabel(KjvDatabase db) {
    return passages.map((p) => p.displayLabel(db)).join(' · ');
  }

  Map<String, dynamic> toJson() => {
        'dayNumber': dayNumber,
        if (title.isNotEmpty) 'title': title,
        'passages': passages.map((p) => p.toJson()).toList(growable: false),
      };

  factory ReadingPlanDay.fromJson(Map<String, dynamic> json) {
    final rawPassages = (json['passages'] as List<dynamic>? ?? const []);
    return ReadingPlanDay(
      dayNumber: json['dayNumber'] as int,
      title: (json['title'] as String?) ?? '',
      passages: rawPassages
          .map((e) => ReadingPassage.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  static String encodeList(List<ReadingPlanDay> days) {
    return jsonEncode(days.map((d) => d.toJson()).toList(growable: false));
  }

  static List<ReadingPlanDay> decodeList(String jsonStr) {
    final raw = jsonDecode(jsonStr) as List<dynamic>;
    return raw
        .map((e) => ReadingPlanDay.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }
}

class ReadingPlan {
  const ReadingPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.days,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final List<ReadingPlanDay> days;
  final bool isCustom;

  int get totalDays => days.length;

  String get durationLabel {
    if (totalDays == 365) return '1 Year';
    if (totalDays == 1) return '1 Day';
    return '$totalDays Days';
  }

  ReadingPlanDay? dayForNumber(int dayNumber) {
    if (dayNumber < 1 || dayNumber > days.length) return null;
    final exact = days.where((d) => d.dayNumber == dayNumber).firstOrNull;
    return exact ?? days[dayNumber - 1];
  }

  factory ReadingPlan.fromCustomRow(CustomReadingPlan row) {
    return ReadingPlan(
      id: row.id,
      title: row.title,
      description: row.description,
      category: row.category,
      days: ReadingPlanDay.decodeList(row.daysJson),
      isCustom: true,
    );
  }
}

class ReadingPlanProgress {
  const ReadingPlanProgress({
    required this.plan,
    required this.enrollment,
    required this.completedDays,
    required this.streakDays,
    required this.today,
  });

  final ReadingPlan plan;
  final ReadingPlanEnrollment enrollment;
  final Set<int> completedDays;
  final int streakDays;
  final DateTime today;

  int get totalDays => plan.totalDays;
  int get completedCount => completedDays.length;
  bool get isCompleted => totalDays > 0 && completedCount >= totalDays;

  double get progressRatio =>
      totalDays <= 0 ? 0 : (completedCount / totalDays).clamp(0.0, 1.0);

  int get nextIncompleteDayNumber {
    if (totalDays <= 0) return 1;
    for (var day = 1; day <= totalDays; day++) {
      if (!completedDays.contains(day)) return day;
    }
    return totalDays;
  }

  int get scheduledDayNumber {
    if (totalDays <= 0) return 1;
    final startLocal = enrollment.startedAt.toLocal();
    final startDay =
        DateTime(startLocal.year, startLocal.month, startLocal.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    final elapsed = todayDay.difference(startDay).inDays;
    return (elapsed + 1).clamp(1, totalDays);
  }

  bool get isBehind =>
      !isCompleted && scheduledDayNumber > nextIncompleteDayNumber;

  ReadingPlanDay? get currentDay => plan.dayForNumber(nextIncompleteDayNumber);

  static int computeStreakDays(
    List<ReadingPlanDayCompletion> allCompletions,
    DateTime today,
  ) {
    if (allCompletions.isEmpty) return 0;
    final activeDates = <DateTime>{};
    for (final c in allCompletions) {
      final local = c.completedAt.toLocal();
      activeDates.add(DateTime(local.year, local.month, local.day));
    }

    final todayDate = DateTime(today.year, today.month, today.day);
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));
    DateTime cursor;
    if (activeDates.contains(todayDate)) {
      cursor = todayDate;
    } else if (activeDates.contains(yesterdayDate)) {
      cursor = yesterdayDate;
    } else {
      return 0;
    }

    var streak = 0;
    while (activeDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

/// Generates balanced day-by-day reading schedules from any list of Bible books
/// or explicit chapter slices.
class ReadingScheduleGenerator {
  ReadingScheduleGenerator._();

  /// Distributes every chapter from [books] evenly across [targetDays] days,
  /// clamping to at most 1 chapter per day if [targetDays] exceeds total chapters.
  static List<ReadingPlanDay> fromBooks({
    required List<BibleBook> books,
    required int targetDays,
  }) {
    final chapters = <({int bookId, int chapter})>[];
    for (final book in books) {
      for (var ch = 1; ch <= book.chapterCount; ch++) {
        chapters.add((bookId: book.id, chapter: ch));
      }
    }
    return fromChapterSequence(chapters: chapters, targetDays: targetDays);
  }

  static List<ReadingPlanDay> fromChapterSequence({
    required List<({int bookId, int chapter})> chapters,
    required int targetDays,
  }) {
    if (chapters.isEmpty || targetDays <= 0) return const [];
    final effectiveDays =
        targetDays > chapters.length ? chapters.length : targetDays;

    final result = <ReadingPlanDay>[];
    var cursor = 0;
    for (var dayIdx = 0; dayIdx < effectiveDays; dayIdx++) {
      final remainingChapters = chapters.length - cursor;
      final remainingDays = effectiveDays - dayIdx;
      final take = (remainingChapters / remainingDays).ceil();
      final slice = chapters.sublist(cursor, cursor + take);
      cursor += take;

      result.add(
        ReadingPlanDay(
          dayNumber: dayIdx + 1,
          passages: _collapseSlice(slice),
        ),
      );
    }
    return result;
  }

  static List<ReadingPassage> _collapseSlice(
    List<({int bookId, int chapter})> slice,
  ) {
    if (slice.isEmpty) return const [];
    final passages = <ReadingPassage>[];
    var bookId = slice.first.bookId;
    var startCh = slice.first.chapter;
    var endCh = slice.first.chapter;

    for (var i = 1; i < slice.length; i++) {
      final item = slice[i];
      if (item.bookId == bookId && item.chapter == endCh + 1) {
        endCh = item.chapter;
      } else {
        passages.add(
          ReadingPassage(
            bookId: bookId,
            chapterStart: startCh,
            chapterEnd: endCh > startCh ? endCh : null,
          ),
        );
        bookId = item.bookId;
        startCh = item.chapter;
        endCh = item.chapter;
      }
    }
    passages.add(
      ReadingPassage(
        bookId: bookId,
        chapterStart: startCh,
        chapterEnd: endCh > startCh ? endCh : null,
      ),
    );
    return passages;
  }
}
