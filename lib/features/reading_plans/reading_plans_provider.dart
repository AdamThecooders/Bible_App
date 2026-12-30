import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../verse_of_the_day/verse_of_the_day_provider.dart';
import 'reading_plan_models.dart';
import 'reading_plan_templates.dart';

final customReadingPlansProvider = StreamProvider<List<ReadingPlan>>((ref) {
  return ref.watch(appDatabaseProvider).watchCustomReadingPlans().map(
        (rows) => rows.map(ReadingPlan.fromCustomRow).toList(growable: false),
      );
});

final allReadingPlansProvider = Provider<List<ReadingPlan>>((ref) {
  final custom = ref.watch(customReadingPlansProvider).valueOrNull ?? const [];
  return [...custom, ...ReadingPlanTemplates.all];
});

final readingPlanByIdProvider = Provider.family<ReadingPlan?, String>((
  ref,
  planId,
) {
  final all = ref.watch(allReadingPlansProvider);
  return all.where((p) => p.id == planId).firstOrNull;
});

final readingPlanEnrollmentsProvider =
    StreamProvider<List<ReadingPlanEnrollment>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllEnrollments();
});

final activeReadingPlanEnrollmentProvider =
    StreamProvider<ReadingPlanEnrollment?>((ref) {
  return ref.watch(appDatabaseProvider).watchActiveEnrollment();
});

final allReadingPlanCompletionsProvider =
    StreamProvider<List<ReadingPlanDayCompletion>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllDayCompletions();
});

final activePlanProgressProvider = Provider<ReadingPlanProgress?>((ref) {
  final enrollment = ref.watch(activeReadingPlanEnrollmentProvider).valueOrNull;
  if (enrollment == null) return null;
  final plan = ref.watch(readingPlanByIdProvider(enrollment.planId));
  if (plan == null) return null;
  final allCompletions =
      ref.watch(allReadingPlanCompletionsProvider).valueOrNull ?? const [];
  final completedDays = allCompletions
      .where((c) => c.enrollmentId == enrollment.id)
      .map((c) => c.dayNumber)
      .toSet();
  final today = ref.watch(todayDateProvider);
  final streak = ReadingPlanProgress.computeStreakDays(allCompletions, today);
  return ReadingPlanProgress(
    plan: plan,
    enrollment: enrollment,
    completedDays: completedDays,
    streakDays: streak,
    today: today,
  );
});

final planProgressByIdProvider =
    Provider.family<ReadingPlanProgress?, String>((ref, planId) {
  final plan = ref.watch(readingPlanByIdProvider(planId));
  if (plan == null) return null;
  final enrollments =
      ref.watch(readingPlanEnrollmentsProvider).valueOrNull ?? const [];
  final enrollment = enrollments.where((e) => e.planId == planId).firstOrNull;
  if (enrollment == null) return null;
  final allCompletions =
      ref.watch(allReadingPlanCompletionsProvider).valueOrNull ?? const [];
  final completedDays = allCompletions
      .where((c) => c.enrollmentId == enrollment.id)
      .map((c) => c.dayNumber)
      .toSet();
  final today = ref.watch(todayDateProvider);
  final streak = ReadingPlanProgress.computeStreakDays(allCompletions, today);
  return ReadingPlanProgress(
    plan: plan,
    enrollment: enrollment,
    completedDays: completedDays,
    streakDays: streak,
    today: today,
  );
});

/// Tracks when the user opens a passage from a Reading Plan so the Bible Reader
/// can offer a subtle one-tap "Complete Day X" pill while reading.
class ActivePlanReadingContext {
  const ActivePlanReadingContext({
    required this.enrollmentId,
    required this.planId,
    required this.planTitle,
    required this.dayNumber,
  });

  final String enrollmentId;
  final String planId;
  final String planTitle;
  final int dayNumber;
}

final activePlanReadingContextProvider =
    StateProvider<ActivePlanReadingContext?>((ref) => null);
