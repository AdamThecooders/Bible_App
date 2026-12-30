import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/auth_models.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_verification_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/bible_reader/bible_reader_controller.dart';
import '../../features/bible_reader/bible_reader_screen.dart';
import '../../features/chat/chat_room_screen.dart';
import '../../features/chat/create_group_chat_screen.dart';
import '../../features/friends/friend_profile_screen.dart';
import '../../features/notes/notes_controller.dart';
import '../../features/notes/notes_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/reading_plans/create_reading_plan_screen.dart';
import '../../features/reading_plans/reading_plan_detail_screen.dart';
import '../../features/reading_plans/reading_plans_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/share_codes/import_code_screen.dart';
import '../../features/share_codes/share_notes_screen.dart';
import '../../features/share_codes/social_hub_screen.dart';
import '../connectivity/connectivity_banner.dart';
import '../connectivity/connectivity_provider.dart';
import '../theme/responsive.dart';
import 'auth_gate.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/bible',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      const gated = [
        '/social',
        '/profile',
        '/share',
        '/import-code',
        '/friends',
        '/chat',
      ];
      final isGated = gated.any((p) => loc == p || loc.startsWith('$p/'));
      if (!isGated) return null;

      final isOnline = ref.read(isOnlineProvider);
      final isAuth = ref.read(isAuthenticatedProvider);
      final gate = evaluateAuthGate(
        isOnline: isOnline,
        isAuthenticated: isAuth,
      );

      switch (gate) {
        case GateResult.allowed:
          return null;
        case GateResult.offline:
          return '/bible';
        case GateResult.needsLogin:
          ref.read(intendedRouteProvider.notifier).state = loc;
          return '/auth/login';
      }
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bible',
                builder: (context, state) => const BibleReaderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notes',
                builder: (context, state) => const NotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/social',
                builder: (context, state) => const SocialHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/otp',
        builder: (context, state) {
          final args = state.extra as OtpScreenArgs? ??
              const OtpScreenArgs(
                identifier: '',
                channel: OtpChannel.email,
                purpose: OtpPurpose.registration,
              );
          return OtpVerificationScreen(args: args);
        },
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/share',
        builder: (context, state) => const ShareNotesScreen(),
      ),
      GoRoute(
        path: '/import-code',
        builder: (context, state) => ImportCodeScreen(
          initialCode: state.uri.queryParameters['code'],
        ),
      ),
      GoRoute(
        path: '/friends/:uid',
        builder: (context, state) => FriendProfileScreen(
          friendUid: state.pathParameters['uid']!,
        ),
      ),
      GoRoute(
        path: '/chat/new-group',
        builder: (context, state) => const CreateGroupChatScreen(),
      ),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (context, state) => ChatRoomScreen(
          conversationId: state.pathParameters['conversationId']!,
        ),
      ),
      GoRoute(
        path: '/plans',
        builder: (context, state) => const ReadingPlansScreen(),
      ),
      GoRoute(
        path: '/plans/create',
        builder: (context, state) => const CreateReadingPlanScreen(),
      ),
      GoRoute(
        path: '/plans/:planId',
        builder: (context, state) => ReadingPlanDetailScreen(
          planId: state.pathParameters['planId']!,
        ),
      ),
    ],
  );
});

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(BuildContext context, WidgetRef ref, int index) {
    if (index == 3 || index == 4) {
      final route = index == 3 ? '/social' : '/profile';
      final name = index == 3 ? 'Social & Note Sharing' : 'Profile & Settings';
      if (!guardOnlineAction(
        context,
        ref,
        intendedRoute: route,
        featureName: name,
      )) {
        return;
      }
    }
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideBottomNav =
        (navigationShell.currentIndex == 0 &&
            ref.watch(readerSelectionActiveProvider)) ||
        (navigationShell.currentIndex == 2 &&
            ref.watch(notesSelectionActiveProvider));
    final isCompact = context.isCompactPhone;

    return Scaffold(
      body: Column(
        children: [
          const SafeArea(
            bottom: false,
            child: ConnectivityBanner(),
          ),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: hideBottomNav
          ? null
          : NavigationBar(
        height: isCompact ? 62 : 68,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => _onSelectBranch(context, ref, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Bible',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group),
            label: 'Social',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
