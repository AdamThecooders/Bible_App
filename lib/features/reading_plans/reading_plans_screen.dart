import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/responsive.dart';
import '../bible_reader/bible_reader_controller.dart';
import 'reading_plan_models.dart';
import 'reading_plans_provider.dart';

enum _PlanFilter { all, custom, short7, month30, ninety90, year365 }

class ReadingPlansScreen extends ConsumerStatefulWidget {
  const ReadingPlansScreen({super.key});

  @override
  ConsumerState<ReadingPlansScreen> createState() => _ReadingPlansScreenState();
}

class _ReadingPlansScreenState extends ConsumerState<ReadingPlansScreen> {
  _PlanFilter _filter = _PlanFilter.all;

  Future<void> _openPassageInReader(
    ReadingPassage passage, {
    ReadingPlanProgress? progress,
    int? dayNumber,
  }) async {
    final db = ref.read(activeBibleDatabaseProvider);
    if (progress != null && dayNumber != null) {
      ref.read(activePlanReadingContextProvider.notifier).state =
          ActivePlanReadingContext(
        enrollmentId: progress.enrollment.id,
        planId: progress.plan.id,
        planTitle: progress.plan.title,
        dayNumber: dayNumber,
      );
    }
    await ref
        .read(bibleReaderControllerProvider.notifier)
        .openAnchor(passage.toAnchor(db));
    if (!mounted) return;
    context.go('/bible');
  }

  List<ReadingPlan> _applyFilter(List<ReadingPlan> plans) {
    return switch (_filter) {
      _PlanFilter.all => plans,
      _PlanFilter.custom =>
        plans.where((p) => p.isCustom).toList(growable: false),
      _PlanFilter.short7 =>
        plans.where((p) => p.totalDays <= 14).toList(growable: false),
      _PlanFilter.month30 => plans
          .where((p) => p.totalDays > 14 && p.totalDays <= 45)
          .toList(growable: false),
      _PlanFilter.ninety90 => plans
          .where((p) => p.totalDays > 45 && p.totalDays <= 180)
          .toList(growable: false),
      _PlanFilter.year365 =>
        plans.where((p) => p.totalDays > 180).toList(growable: false),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.watch(activeBibleDatabaseProvider);
    final activeProgress = ref.watch(activePlanProgressProvider);
    final allPlans = ref.watch(allReadingPlansProvider);
    final filtered = _applyFilter(allPlans);
    final pad = context.pagePadding;
    final isCompact = context.isCompactPhone;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reading Plans',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (isCompact)
            IconButton(
              key: const ValueKey('plans_create_button'),
              tooltip: 'Create Reading Plan',
              icon: const Icon(Icons.add),
              onPressed: () => context.push('/plans/create'),
            )
          else
            TextButton.icon(
              key: const ValueKey('plans_create_button'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create'),
              onPressed: () => context.push('/plans/create'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: AdaptiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 8, pad, 28),
          children: [
            if (activeProgress != null) ...[
              _ActivePlanCard(
                progress: activeProgress,
                db: db,
                onOpenPlan: () =>
                    context.push('/plans/${activeProgress.plan.id}'),
                onOpenPassage: (passage, dayNum) => _openPassageInReader(
                  passage,
                  progress: activeProgress,
                  dayNumber: dayNum,
                ),
                onToggleDayComplete: (dayNum) async {
                  await ref.read(appDatabaseProvider).toggleDayCompletion(
                        enrollmentId: activeProgress.enrollment.id,
                        dayNumber: dayNum,
                      );
                },
                onCatchUp: () async {
                  await ref.read(appDatabaseProvider).markDaysUpTo(
                        enrollmentId: activeProgress.enrollment.id,
                        upToDay: activeProgress.scheduledDayNumber - 1,
                      );
                },
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Browse Plans',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${filtered.length} plans',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChipItem(
                    label: 'All',
                    selected: _filter == _PlanFilter.all,
                    onTap: () => setState(() => _filter = _PlanFilter.all),
                  ),
                  _FilterChipItem(
                    label: 'My Plans',
                    selected: _filter == _PlanFilter.custom,
                    onTap: () => setState(() => _filter = _PlanFilter.custom),
                  ),
                  _FilterChipItem(
                    label: '7 Days',
                    selected: _filter == _PlanFilter.short7,
                    onTap: () => setState(() => _filter = _PlanFilter.short7),
                  ),
                  _FilterChipItem(
                    label: '30 Days',
                    selected: _filter == _PlanFilter.month30,
                    onTap: () => setState(() => _filter = _PlanFilter.month30),
                  ),
                  _FilterChipItem(
                    label: '90 Days',
                    selected: _filter == _PlanFilter.ninety90,
                    onTap: () => setState(() => _filter = _PlanFilter.ninety90),
                  ),
                  _FilterChipItem(
                    label: '1 Year',
                    selected: _filter == _PlanFilter.year365,
                    onTap: () => setState(() => _filter = _PlanFilter.year365),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.auto_stories_outlined,
                        size: 36,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _filter == _PlanFilter.custom
                            ? 'No custom plans yet'
                            : 'No plans in this filter',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create your own schedule from any Bible books or day-by-day passages.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Create My Plan'),
                        onPressed: () => context.push('/plans/create'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final plan in filtered) ...[
                _PlanCatalogCard(
                  plan: plan,
                  progress: ref.watch(planProgressByIdProvider(plan.id)),
                  onTap: () => context.push('/plans/${plan.id}'),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        visualDensity: VisualDensity.compact,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _ActivePlanCard extends StatelessWidget {
  const _ActivePlanCard({
    required this.progress,
    required this.db,
    required this.onOpenPlan,
    required this.onOpenPassage,
    required this.onToggleDayComplete,
    required this.onCatchUp,
  });

  final ReadingPlanProgress progress;
  final KjvDatabase db;
  final VoidCallback onOpenPlan;
  final Future<void> Function(ReadingPassage passage, int dayNumber)
      onOpenPassage;
  final Future<void> Function(int dayNumber) onToggleDayComplete;
  final VoidCallback onCatchUp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentDay = progress.currentDay;
    final dayNumber = currentDay?.dayNumber ?? progress.nextIncompleteDayNumber;
    final isDone = progress.completedDays.contains(dayNumber);
    final pct = (progress.progressRatio * 100).round();

    return Card(
      key: const ValueKey('active_reading_plan_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Active Plan',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (progress.streakDays > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_fire_department_outlined,
                                size: 13,
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  '${progress.streakDays}d streak',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'All Days',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: onOpenPlan,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              progress.plan.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.progressRatio,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              progress.isCompleted
                  ? 'Completed all ${progress.totalDays} days'
                  : '${progress.completedCount} of ${progress.totalDays} days · $pct%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (currentDay != null && !progress.isCompleted) ...[
              const SizedBox(height: 12),
              Text(
                currentDay.title.isNotEmpty
                    ? 'Day $dayNumber · ${currentDay.title}'
                    : 'Day $dayNumber Reading',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in currentDay.passages)
                    ActionChip(
                      avatar: Icon(
                        Icons.menu_book_outlined,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      label: Text(p.displayLabel(db)),
                      onPressed: () => onOpenPassage(p, dayNumber),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (currentDay.passages.isNotEmpty)
                    FilledButton.icon(
                      key: const ValueKey('active_plan_read_now'),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Read Now'),
                      onPressed: () =>
                          onOpenPassage(currentDay.passages.first, dayNumber),
                    ),
                  OutlinedButton.icon(
                    key: const ValueKey('active_plan_mark_done'),
                    icon: Icon(
                      isDone ? Icons.check_circle : Icons.check_circle_outline,
                      size: 18,
                    ),
                    label: Text(isDone ? 'Completed' : 'Mark Day Done'),
                    onPressed: () => onToggleDayComplete(dayNumber),
                  ),
                ],
              ),
              if (progress.isBehind) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: onCatchUp,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Catch up: mark days before Day ${progress.scheduledDayNumber} as read',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PlanCatalogCard extends StatelessWidget {
  const _PlanCatalogCard({
    required this.plan,
    required this.progress,
    required this.onTap,
  });

  final ReadingPlan plan;
  final ReadingPlanProgress? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStarted = progress != null;
    final isActive = progress?.enrollment.isActive ?? false;

    return Card(
      key: ValueKey('plan_card_${plan.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: plan.isCustom
                                ? theme.colorScheme.secondaryContainer
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            plan.isCustom ? 'My Plan' : plan.category,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: plan.isCustom
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          plan.durationLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isActive)
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: theme.colorScheme.primary,
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                plan.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (plan.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  plan.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
              if (isStarted) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress!.progressRatio,
                    minHeight: 5,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${progress!.completedCount}/${progress!.totalDays} days completed',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
