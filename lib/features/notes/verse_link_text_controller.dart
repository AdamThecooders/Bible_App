import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/kjv_database.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../../core/verse_link/verse_mention_parser.dart';

/// Distinct link color mapped directly to the app's primary accent color.
Color verseLinkColor(BuildContext context) {
  return Theme.of(context).colorScheme.primary;
}

TextStyle verseLinkTextStyle(BuildContext context, TextStyle? base) {
  final linkColor = verseLinkColor(context);
  return (base ?? const TextStyle()).copyWith(
    color: linkColor,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.underline,
    decorationColor: linkColor.withValues(alpha: 0.7),
    backgroundColor: linkColor.withValues(alpha: 0.11),
  );
}

/// Custom [TextEditingController] that highlights pasted Scripture links
/// (e.g. `Exodus 3:14`, `1 Peter 1:1`) in a distinct link color inside the editor.
class VerseLinkTextEditingController extends TextEditingController {
  VerseLinkTextEditingController({
    super.text,
    required this.books,
    this.kjvDb,
    List<VerseAnchor> anchors = const [],
  }) : _anchors = List<VerseAnchor>.from(anchors);

  final List<BibleBook> books;
  final KjvDatabase? kjvDb;
  List<VerseAnchor> _anchors;

  void updateAnchors(List<VerseAnchor> anchors, {bool notify = true}) {
    _anchors = List<VerseAnchor>.from(anchors);
    if (notify) {
      notifyListeners();
    }
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final fullText = text;
    if (fullText.isEmpty) {
      return TextSpan(style: style, text: '');
    }

    final matches = VerseMentionParser.findInlineVerseLinks(
      text: fullText,
      attachedAnchors: _anchors,
      books: books,
      kjvDb: kjvDb,
    );

    final activeMention = selection.isValid && selection.isCollapsed
        ? VerseMentionParser.detectActiveMention(fullText, selection.baseOffset)
        : null;

    if (matches.isEmpty && activeMention == null) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final linkStyle = verseLinkTextStyle(context, style);
    final mentionColor = Theme.of(context).colorScheme.primary;
    final mentionStyle = (style ?? const TextStyle()).copyWith(
      color: mentionColor,
      fontWeight: FontWeight.w600,
      backgroundColor: mentionColor.withValues(alpha: 0.12),
    );

    final spans = <InlineSpan>[];
    var cursor = 0;

    // Collect styled ranges (inline links + active `@mention` if non-overlapping).
    final ranges = <({int start, int end, TextStyle spanStyle})>[
      for (final m in matches)
        (start: m.start, end: m.end, spanStyle: linkStyle),
    ];

    if (activeMention != null) {
      final overlaps = ranges.any(
        (r) => activeMention.start < r.end && activeMention.end > r.start,
      );
      if (!overlaps) {
        ranges.add((
          start: activeMention.start,
          end: activeMention.end,
          spanStyle: mentionStyle,
        ));
      }
    }

    ranges.sort((a, b) => a.start.compareTo(b.start));

    for (final r in ranges) {
      if (r.start < cursor || r.end > fullText.length || r.start > r.end) {
        continue;
      }
      if (r.start > cursor) {
        spans.add(TextSpan(text: fullText.substring(cursor, r.start)));
      }
      spans.add(
        TextSpan(
          text: fullText.substring(r.start, r.end),
          style: r.spanStyle,
        ),
      );
      cursor = r.end;
    }

    if (cursor < fullText.length) {
      spans.add(TextSpan(text: fullText.substring(cursor)));
    }

    return TextSpan(style: style, children: spans);
  }
}

/// Renders note text with distinct, clickable inline Scripture links.
class VerseLinkRichText extends StatefulWidget {
  const VerseLinkRichText({
    super.key,
    required this.text,
    required this.anchors,
    required this.books,
    this.kjvDb,
    required this.onAnchorTap,
    this.style,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  });

  final String text;
  final List<VerseAnchor> anchors;
  final List<BibleBook> books;
  final KjvDatabase? kjvDb;
  final ValueChanged<VerseAnchor> onAnchorTap;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow overflow;

  @override
  State<VerseLinkRichText> createState() => _VerseLinkRichTextState();
}

class _VerseLinkRichTextState extends State<VerseLinkRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final baseStyle = widget.style ?? Theme.of(context).textTheme.bodyMedium;
    final linkStyle = verseLinkTextStyle(context, baseStyle);

    final matches = VerseMentionParser.findInlineVerseLinks(
      text: widget.text,
      attachedAnchors: widget.anchors,
      books: widget.books,
      kjvDb: widget.kjvDb,
    );

    if (matches.isEmpty) {
      return Text(
        widget.text,
        style: baseStyle,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
      );
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: widget.text.substring(cursor, m.start)));
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () => widget.onAnchorTap(m.anchor);
      _recognizers.add(recognizer);

      spans.add(
        TextSpan(
          text: m.matchedText,
          style: linkStyle,
          recognizer: recognizer,
        ),
      );
      cursor = m.end;
    }

    if (cursor < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
