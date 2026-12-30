import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_providers.dart';
import '../../core/theme/responsive.dart';
import '../bible_reader/bible_reader_controller.dart';
import 'create_reading_plan_screen.dart';
import 'reading_plan_models.dart';
import 'reading_plans_provider.dart';

class ReadingPlanDetailScreen extends ConsumerWidget {
  const ReadingPlanDetailScreen({
    super.key,
    required this.planId,
  });

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final db = ref.watch(activeBibleDatabaseProvider);
    final plan = ref.watch(readingPlanByIdProvider(planId));
    final progress = ref.watch(planProgressByIdProvider(planId));
    final pad = context.pagePadding;

    if (plan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reading Plan')),
        body: const Center(child: Text('Reading plan not found.')),
      );
    }

    final enrollment = progress?.enrollment;
    final completedDays = progress?.completedDays ?? const <int>{};

    Future<void> openPassage(ReadingPassage passage, int dayNumber) async {
      final activeEnrollment =
          enrollment ?? await ref.read(appDatabaseProvider).startReadingPlan(plan.id);
      ref.read(activePlanReadingContextProvider.notifier).state =
          ActivePlanReadingContext(
        enrollmentId: activeEnrollment.id,
        planId: plan.id,
        planTitle: plan.title,
        dayNumber: dayNumber,
      );
      await ref
          .read(bibleReaderControllerProvider.notifier)
          .openAnchor(passage.toAnchor(db));
      if (!context.mounted) return;
      context.go('/bible');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (plan.isCustom || enrollment != null)
            PopupMenuButton<String>(
              onSelected: (value) async {
                final appDb = ref.read(appDatabaseProvider);
                switch (value) {
                  case 'edit':
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CreateReadingPlanScreen(existingPlan: plan),
                      ),
                    );
                  case 'reset':
                    if (enrollment != null) {
                      await appDb.resetReadingPlanProgress(enrollment.id);
                    }
                  case 'leave':
                    if (enrollment != null) {
                      await appDb.leaveReadingPlan(enrollment.id);
                    }
                  case 'delete':
                    await appDb.deleteCustomReadingPlan(plan.id);
                    if (context.mounted) context.pop();
                }
              },
              itemBuilder: (_) => [
                if (plan.isCustom)
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Custom Plan'),
                  ),
                if (enrollment != null)
                  const PopupMenuItem(
                    value: 'reset',
                    child: Text('Reset Progress'),
                  ),
                if (enrollment != null)
                  const PopupMenuItem(
                    value: 'leave',
                    child: Text('Stop / Leave Plan'),
                  ),
                if (plan.isCustom)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Custom Plan'),
                  ),
              ],
            ),
        ],
      ),
      body: AdaptiveContent(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
              sliver: SliverToBoxAdapter(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                plan.category,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                plan.durationLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (plan.description.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            plan.description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                        if (progress != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress.progressRatio,
                              minHeight: 6,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${progress.completedCount} of ${progress.totalDays} days completed',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (enrollment == null)
                              FilledButton.icon(
                                key: const ValueKey('plan_detail_start_button'),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Start Plan'),
                                onPressed: () => ref
                                    .read(appDatabaseProvider)
                                    .startReadingPlan(plan.id),
                              )
                            else ...[
                              if (!enrollment.isActive)
                                FilledButton(
                                  onPressed: () => ref
                                      .read(appDatabaseProvider)
                                      .setActiveEnrollment(enrollment.id),
                                  child: const Text('Set as Active'),
                                )
                              else if (progress?.currentDay != null &&
                                  progress!.currentDay!.passages.isNotEmpty)
                                FilledButton.icon(
                                  icon: const Icon(Icons.menu_book_outlined,
                                      size: 18),
                                  label: Text(
                                    'Read Day ${progress.currentDay!.dayNumber}',
                                  ),
                                  onPressed: () => openPassage(
                                    progress.currentDay!.passages.first,
                                    progress.currentDay!.dayNumber,
                                  ),
                                ),
                              if (progress != null && progress.isBehind)
                                OutlinedButton(
                                  onPressed: () => ref
                                      .read(appDatabaseProvider)
                                      .markDaysUpTo(
                                        enrollmentId: enrollment.id,
                                        upToDay:
                                            progress.scheduledDayNumber - 1,
                                      ),
                                  child: const Text('Catch Up'),
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
              sliver: SliverList.separated(
                itemCount: plan.days.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final day = plan.days[idx];
                  final isDone = completedDays.contains(day.dayNumber);
                  final isCurrent =
                      progress != null &&
                      !progress.isCompleted &&
                      progress.nextIncompleteDayNumber == day.dayNumber;

                  return Card(
                    key: ValueKey('plan_day_card_${day.dayNumber}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              final appDb = ref.read(appDatabaseProvider);
                              final activeEnrollment = enrollment ??
                                  await appDb.startReadingPlan(plan.id);
                              await appDb.toggleDayCompletion(
                                enrollmentId: activeEnrollment.id,
                                dayNumber: day.dayNumber,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2, right: 12),
                              child: Icon(
                                isDone
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: isDone
                                    ? theme.colorScheme.primary
                                    : (isCurrent
                                        ? theme.colorScheme.secondary
                                        : theme.colorScheme.onSurfaceVariant),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Day ${day.dayNumber}',
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: isCurrent
                                            ? theme.colorScheme.primary
                                            : null,
                                      ),
                                    ),
                                    if (day.title.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          day.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final p in day.passages)
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          p.displayLabel(db),
                                          style: theme.textTheme.labelMedium,
                                        ),
                                        onPressed: () =>
                                            openPassage(p, day.dayNumber),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
