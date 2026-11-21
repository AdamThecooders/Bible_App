import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/auth_providers.dart';
import '../connectivity/connectivity_banner.dart';
import '../connectivity/connectivity_provider.dart';

enum GateResult { allowed, offline, needsLogin }

/// Pure evaluation helper for Module 4 Just-in-Time Auth Gate checks.
GateResult evaluateAuthGate({
  required bool isOnline,
  required bool isAuthenticated,
}) {
  if (!isOnline) return GateResult.offline;
  if (!isAuthenticated) return GateResult.needsLogin;
  return GateResult.allowed;
}

/// Stores the route a guest tried to visit before being intercepted by Module 5.
final intendedRouteProvider = StateProvider<String?>((ref) => null);

/// Guards online-only tabs and actions.
/// Returns `true` if execution may continue; otherwise shows offline notice or
/// navigates to Module 5 Login while preserving `intendedRoute`.
bool guardOnlineAction(
  BuildContext context,
  WidgetRef ref, {
  required String intendedRoute,
  String? featureName,
}) {
  final isOnline = ref.read(isOnlineProvider);
  final isAuthenticated = ref.read(isAuthenticatedProvider);
  final result = evaluateAuthGate(
    isOnline: isOnline,
    isAuthenticated: isAuthenticated,
  );

  switch (result) {
    case GateResult.allowed:
      return true;
    case GateResult.offline:
      showOfflineNoticeSheet(context, featureName: featureName);
      return false;
    case GateResult.needsLogin:
      ref.read(intendedRouteProvider.notifier).state = intendedRoute;
      context.push('/auth/login');
      return false;
  }
}
