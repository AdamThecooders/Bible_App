/// Supported offline bundled Bible translations.
enum BibleTranslation {
  kjv(
    code: 'kjv',
    shortLabel: 'KJV',
    displayName: 'King James Version',
    citationTag: 'KJV',
    assetPath: 'assets/db/kjv.db',
    localFileName: 'kjv_v1.db',
  ),
  tagalog(
    code: 'tagalog',
    shortLabel: 'TAG',
    displayName: 'Tagalog (Ang Biblia)',
    citationTag: 'Ang Biblia',
    assetPath: 'assets/db/tagalog.db',
    localFileName: 'tagalog_v1.db',
  );

  const BibleTranslation({
    required this.code,
    required this.shortLabel,
    required this.displayName,
    required this.citationTag,
    required this.assetPath,
    required this.localFileName,
  });

  final String code;
  final String shortLabel;
  final String displayName;
  final String citationTag;
  final String assetPath;
  final String localFileName;

  BibleTranslation get next =>
      this == BibleTranslation.kjv ? BibleTranslation.tagalog : BibleTranslation.kjv;

  static BibleTranslation fromCode(String? code) {
    for (final value in BibleTranslation.values) {
      if (value.code == code) return value;
    }
    return BibleTranslation.kjv;
  }
}
