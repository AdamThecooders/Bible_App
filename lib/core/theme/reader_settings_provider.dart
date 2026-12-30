import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/bible_translation.dart';

class ReaderSettings {
  const ReaderSettings({
    this.fontSize = 18.0,
    this.isDarkMode = false,
    this.lastBookId = 1,
    this.lastChapter = 1,
    this.translation = BibleTranslation.kjv,
    this.showVerseOfTheDay = true,
  });

  final double fontSize;
  final bool isDarkMode;
  final int lastBookId;
  final int lastChapter;
  final BibleTranslation translation;
  final bool showVerseOfTheDay;

  ReaderSettings copyWith({
    double? fontSize,
    bool? isDarkMode,
    int? lastBookId,
    int? lastChapter,
    BibleTranslation? translation,
    bool? showVerseOfTheDay,
  }) {
    return ReaderSettings(
      fontSize: fontSize ?? this.fontSize,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      lastBookId: lastBookId ?? this.lastBookId,
      lastChapter: lastChapter ?? this.lastChapter,
      translation: translation ?? this.translation,
      showVerseOfTheDay: showVerseOfTheDay ?? this.showVerseOfTheDay,
    );
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

class ReaderSettingsNotifier extends StateNotifier<ReaderSettings> {
  ReaderSettingsNotifier(this._prefs)
      : super(
          ReaderSettings(
            fontSize: _prefs.getDouble(_kFontSizeKey) ?? 18.0,
            isDarkMode: _prefs.getBool(_kDarkModeKey) ?? false,
            lastBookId: _prefs.getInt(_kLastBookIdKey) ?? 1,
            lastChapter: _prefs.getInt(_kLastChapterKey) ?? 1,
            translation: BibleTranslation.fromCode(
              _prefs.getString(_kTranslationKey),
            ),
            showVerseOfTheDay: _prefs.getBool(_kShowVodKey) ?? true,
          ),
        );

  final SharedPreferences _prefs;

  static const _kFontSizeKey = 'reader_font_size';
  static const _kDarkModeKey = 'reader_dark_mode';
  static const _kLastBookIdKey = 'reader_last_book_id';
  static const _kLastChapterKey = 'reader_last_chapter';
  static const _kTranslationKey = 'reader_translation';
  static const _kShowVodKey = 'reader_show_vod';

  Future<void> setFontSize(double size) async {
    final clamped = size.clamp(14.0, 28.0);
    state = state.copyWith(fontSize: clamped);
    await _prefs.setDouble(_kFontSizeKey, clamped);
  }

  Future<void> setDarkMode(bool dark) async {
    state = state.copyWith(isDarkMode: dark);
    await _prefs.setBool(_kDarkModeKey, dark);
  }

  Future<void> setTranslation(BibleTranslation translation) async {
    if (state.translation == translation) return;
    state = state.copyWith(translation: translation);
    await _prefs.setString(_kTranslationKey, translation.code);
  }

  Future<void> setShowVerseOfTheDay(bool show) async {
    if (state.showVerseOfTheDay == show) return;
    state = state.copyWith(showVerseOfTheDay: show);
    await _prefs.setBool(_kShowVodKey, show);
  }

  Future<void> saveLastPassage(int bookId, int chapter) async {
    if (state.lastBookId == bookId && state.lastChapter == chapter) return;
    state = state.copyWith(lastBookId: bookId, lastChapter: chapter);
    await _prefs.setInt(_kLastBookIdKey, bookId);
    await _prefs.setInt(_kLastChapterKey, chapter);
  }
}

final readerSettingsProvider =
    StateNotifierProvider<ReaderSettingsNotifier, ReaderSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ReaderSettingsNotifier(prefs);
});
