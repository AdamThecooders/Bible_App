import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns true when at least one active network interface is reported.
bool hasActiveConnection(List<ConnectivityResult> results) {
  return results.any((r) => r != ConnectivityResult.none);
}

/// Streams live connectivity state without making outbound network probes
/// so offline modules (1–3) never trigger network calls.
final connectivityStreamProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final initial = await connectivity.checkConnectivity();
  yield hasActiveConnection(initial);
  await for (final results in connectivity.onConnectivityChanged) {
    yield hasActiveConnection(results);
  }
});

/// Current connectivity status (`true` = online interface present, `false` = offline).
/// Overridden directly in widget tests so tests never call platform channels.
final isOnlineProvider = Provider<bool>((ref) {
  return ref.watch(connectivityStreamProvider).valueOrNull ?? true;
});
