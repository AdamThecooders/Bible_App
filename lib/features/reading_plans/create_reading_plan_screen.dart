import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import 'reading_plan_models.dart';

enum _BuilderMode { autoSchedule, dayByDay }

class CreateReadingPlanScreen extends ConsumerStatefulWidget {
  const CreateReadingPlanScreen({
    super.key,
    this.existingPlan,
  });

  final ReadingPlan? existingPlan;

  @override
  ConsumerState<CreateReadingPlanScreen> createState() =>
      _CreateReadingPlanScreenState();
}

class _CreateReadingPlanScreenState
    extends ConsumerState<CreateReadingPlanScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _customDaysController;

  _BuilderMode _mode = _BuilderMode.autoSchedule;
  final Set<int> _selectedBookIds = <int>{40, 41, 42, 43};
  int _targetDays = 14;
  bool _startImmediately = true;
  bool _saving = false;

  late List<ReadingPlanDay> _manualDays;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPlan;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descController = TextEditingController(text: existing?.description ?? '');
    _customDaysController = TextEditingController(text: '14');
    if (existing != null) {
      _mode = _BuilderMode.dayByDay;
      _manualDays = List<ReadingPlanDay>.from(existing.days);
      _startImmediately = false;
    } else {
      _manualDays = [
        const ReadingPlanDay(
          dayNumber: 1,
          passages: [ReadingPassage(bookId: 19, chapterStart: 23)],
        ),
      ];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _customDaysController.dispose();
    super.dispose();
  }

  List<BibleBook> _selectedBooks(List<BibleBook> allBooks) {
    return allBooks
        .where((b) => _selectedBookIds.contains(b.id))
        .toList(growable: false);
  }

  List<ReadingPlanDay> _generatedPreview(List<BibleBook> allBooks) {
    return ReadingScheduleGenerator.fromBooks(
      books: _selectedBooks(allBooks),
      targetDays: _targetDays,
    );
  }

  Future<void> _savePlan(List<BibleBook> allBooks) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a plan title.')),
      );
      return;
    }

    final days = _mode == _BuilderMode.autoSchedule
        ? _generatedPreview(allBooks)
        : _manualDays
            .asMap()
            .entries
            .map(
              (e) => ReadingPlanDay(
                dayNumber: e.key + 1,
                title: e.value.title,
                passages: e.value.passages,
              ),
            )
            .where((d) => d.passages.isNotEmpty)
            .toList(growable: false);

    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one book or passage before saving.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final appDb = ref.read(appDatabaseProvider);
      final saved = await appDb.saveCustomReadingPlan(
        id: widget.existingPlan?.id,
        title: title,
        description: _descController.text.trim(),
        category: 'Custom',
        daysJson: ReadingPlanDay.encodeList(days),
      );
      if (_startImmediately) {
        await appDb.startReadingPlan(saved.id);
      }
      if (!mounted) return;
      context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPassageForDay(int dayIndex, List<BibleBook> allBooks) async {
    final db = ref.read(activeBibleDatabaseProvider);
    final chosen = await showModalBottomSheet<ReadingPassage?>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _PassagePickerSheet(books: allBooks, db: db),
    );
    if (chosen == null) return;
    setState(() {
      final current = _manualDays[dayIndex];
      _manualDays[dayIndex] = ReadingPlanDay(
        dayNumber: current.dayNumber,
        title: current.title,
        passages: [...current.passages, chosen],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.watch(activeBibleDatabaseProvider);
    final allBooks = db.getBooks();
    final pad = context.pagePadding;
    final generatedDays = _mode == _BuilderMode.autoSchedule
        ? _generatedPreview(allBooks)
        : const <ReadingPlanDay>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingPlan == null ? 'Create Plan' : 'Edit Plan',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          FilledButton(
            key: const ValueKey('save_custom_plan_button'),
            onPressed: _saving ? null : () => _savePlan(allBooks),
            child: const Text('Save'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: AdaptiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 10, pad, 32),
          children: [
            TextField(
              key: const ValueKey('custom_plan_title_field'),
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Plan Title',
                hintText: 'e.g. My Morning Proverbs & Gospels',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Short reminder of your reading goal',
              ),
            ),
            const SizedBox(height: 14),
            SegmentedButton<_BuilderMode>(
              segments: const [
                ButtonSegment(
                  value: _BuilderMode.autoSchedule,
                  icon: Icon(Icons.auto_fix_high_outlined, size: 17),
                  label: Text(
                    'Auto',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment(
                  value: _BuilderMode.dayByDay,
                  icon: Icon(Icons.view_list_outlined, size: 17),
                  label: Text(
                    'By Day',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (sel) {
                final next = sel.first;
                if (next == _BuilderMode.dayByDay &&
                    _mode == _BuilderMode.autoSchedule &&
                    generatedDays.isNotEmpty) {
                  _manualDays = List<ReadingPlanDay>.from(generatedDays);
                }
                setState(() => _mode = next);
              },
            ),
            const SizedBox(height: 16),
            if (_mode == _BuilderMode.autoSchedule) ...[
              Text(
                '1. Choose Books',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Gospels'),
                    onPressed: () => setState(() {
                      _selectedBookIds
                        ..clear()
                        ..addAll([40, 41, 42, 43]);
                    }),
                  ),
                  ActionChip(
                    label: const Text('Psalms & Prov'),
                    onPressed: () => setState(() {
                      _selectedBookIds
                        ..clear()
                        ..addAll([19, 20]);
                    }),
                  ),
                  ActionChip(
                    label: const Text('Paul’s Letters'),
                    onPressed: () => setState(() {
                      _selectedBookIds
                        ..clear()
                        ..addAll(List.generate(13, (i) => 45 + i));
                    }),
                  ),
                  ActionChip(
                    label: const Text('New Testament'),
                    onPressed: () => setState(() {
                      _selectedBookIds
                        ..clear()
                        ..addAll(List.generate(27, (i) => 40 + i));
                    }),
                  ),
                  ActionChip(
                    label: const Text('Clear'),
                    onPressed: () => setState(_selectedBookIds.clear),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final book in allBooks)
                        FilterChip(
                          label: Text(
                            book.abbrev,
                            style: theme.textTheme.labelSmall,
                          ),
                          visualDensity: VisualDensity.compact,
                          selected: _selectedBookIds.contains(book.id),
                          selectedColor: TestamentPalette.of(
                            context,
                            isNewTestament: book.testament == 'NT',
                          ).container,
                          onSelected: (sel) {
                            setState(() {
                              if (sel) {
                                _selectedBookIds.add(book.id);
                              } else {
                                _selectedBookIds.remove(book.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '2. Duration (Days)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in [7, 14, 21, 30, 60, 90])
                    ChoiceChip(
                      label: Text('$preset d'),
                      selected: _targetDays == preset,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() {
                        _targetDays = preset;
                        _customDaysController.text = '$preset';
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _customDaysController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Custom days',
                        isDense: true,
                      ),
                      onChanged: (raw) {
                        final parsed = int.tryParse(raw.trim());
                        if (parsed != null && parsed >= 1 && parsed <= 365) {
                          setState(() => _targetDays = parsed);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      generatedDays.isEmpty
                          ? 'Pick at least 1 book'
                          : '${generatedDays.length} days scheduled · ~${(_selectedBooks(allBooks).fold<int>(0, (s, b) => s + b.chapterCount) / generatedDays.length).toStringAsFixed(1)} ch/day',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (generatedDays.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Schedule Preview',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _manualDays =
                                      List<ReadingPlanDay>.from(generatedDays);
                                  _mode = _BuilderMode.dayByDay;
                                });
                              },
                              child: const Text('Customize Days'),
                            ),
                          ],
                        ),
                        for (final d in generatedDays.take(4))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text(
                              'Day ${d.dayNumber}: ${d.summaryLabel(db)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        if (generatedDays.length > 4)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '… + ${generatedDays.length - 4} more days',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ] else ...[
              Row(
                children: [
                  Text(
                    'Days (${_manualDays.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    key: const ValueKey('add_manual_day_button'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Day'),
                    onPressed: () {
                      setState(() {
                        _manualDays.add(
                          ReadingPlanDay(
                            dayNumber: _manualDays.length + 1,
                            passages: const [],
                          ),
                        );
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _manualDays.length; i++) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Day ${i + 1}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Passage'),
                              onPressed: () =>
                                  _pickPassageForDay(i, allBooks),
                            ),
                            if (_manualDays.length > 1)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: () {
                                  setState(() {
                                    _manualDays.removeAt(i);
                                  });
                                },
                              ),
                          ],
                        ),
                        if (_manualDays[i].passages.isEmpty)
                          Text(
                            'Tap + Passage to add chapters or verses.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (var pIdx = 0;
                                  pIdx < _manualDays[i].passages.length;
                                  pIdx++)
                                InputChip(
                                  label: Text(
                                    _manualDays[i]
                                        .passages[pIdx]
                                        .displayLabel(db),
                                  ),
                                  onDeleted: () {
                                    setState(() {
                                      final list = List<ReadingPassage>.from(
                                        _manualDays[i].passages,
                                      )..removeAt(pIdx);
                                      _manualDays[i] = ReadingPlanDay(
                                        dayNumber: _manualDays[i].dayNumber,
                                        title: _manualDays[i].title,
                                        passages: list,
                                      );
                                    });
                                  },
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
            if (widget.existingPlan == null) ...[
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start this plan right away'),
                value: _startImmediately,
                onChanged: (v) => setState(() => _startImmediately = v),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PassagePickerSheet extends StatefulWidget {
  const _PassagePickerSheet({
    required this.books,
    required this.db,
  });

  final List<BibleBook> books;
  final KjvDatabase db;

  @override
  State<_PassagePickerSheet> createState() => _PassagePickerSheetState();
}

class _PassagePickerSheetState extends State<_PassagePickerSheet> {
  late int _bookId;
  int _chapterStart = 1;
  int _chapterEnd = 1;

  @override
  void initState() {
    super.initState();
    _bookId = widget.books.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book =
        widget.books.where((b) => b.id == _bookId).firstOrNull ?? widget.books.first;
    final chapters = List<int>.generate(book.chapterCount, (i) => i + 1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Add Passage',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: book.id,
            decoration: const InputDecoration(labelText: 'Book'),
            items: [
              for (final b in widget.books)
                DropdownMenuItem(value: b.id, child: Text(b.name)),
            ],
            onChanged: (nextId) {
              if (nextId == null) return;
              setState(() {
                _bookId = nextId;
                _chapterStart = 1;
                _chapterEnd = 1;
              });
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _chapterStart.clamp(1, book.chapterCount),
                  decoration: const InputDecoration(labelText: 'From Ch.'),
                  items: [
                    for (final ch in chapters)
                      DropdownMenuItem(value: ch, child: Text('$ch')),
                  ],
                  onChanged: (ch) {
                    if (ch == null) return;
                    setState(() {
                      _chapterStart = ch;
                      if (_chapterEnd < ch) _chapterEnd = ch;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _chapterEnd.clamp(
                    _chapterStart,
                    book.chapterCount,
                  ),
                  decoration: const InputDecoration(labelText: 'To Ch.'),
                  items: [
                    for (final ch in chapters.where((c) => c >= _chapterStart))
                      DropdownMenuItem(value: ch, child: Text('$ch')),
                  ],
                  onChanged: (ch) {
                    if (ch == null) return;
                    setState(() => _chapterEnd = ch);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop(
                ReadingPassage(
                  bookId: book.id,
                  chapterStart: _chapterStart,
                  chapterEnd: _chapterEnd > _chapterStart ? _chapterEnd : null,
                ),
              );
            },
            child: Text(
              ReadingPassage(
                bookId: book.id,
                chapterStart: _chapterStart,
                chapterEnd: _chapterEnd > _chapterStart ? _chapterEnd : null,
              ).displayLabel(widget.db),
            ),
          ),
        ],
      ),
    );
  }
}
