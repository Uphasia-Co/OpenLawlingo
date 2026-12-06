import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'core/app_log.dart';
import 'core/brand.dart';
import 'providers/app_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lesson_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/flashcards_screen.dart';
import 'screens/ranking_screen.dart';
import 'widgets/responsive_frame.dart';
import 'widgets/tab_shell.dart';

/// Start-up and routing follow Speech Elephant's main.dart: Supabase only when
/// configured, recovery link → reset screen, session restored before the
/// first frame. Changed: the router listens to the provider
/// (refreshListenable) and Flutter errors are no longer silenced.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SupabaseConfig.validate();

  final app = AppProvider();
  final router = buildRouter(app);

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(url: SupabaseConfig.supabaseUrl, publishableKey: SupabaseConfig.supabaseAnonKey);
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) router.go('/reset-password');
    });
  } else {
    appLog('Supabase not configured: guest mode only.');
  }

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await app.initialize();
  runApp(LawlingoApp(app: app, router: router));
}

GoRouter buildRouter(AppProvider app) => GoRouter(
      initialLocation: '/',
      refreshListenable: app,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        if (app.isLoggedIn && (loc == '/' || loc == '/auth')) return '/home';
        if (!app.isLoggedIn && loc != '/' && loc != '/auth' && loc != '/reset-password') return '/';
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const WelcomeScreen()),
        GoRoute(path: '/auth', builder: (_, _) => const AuthScreen()),
        // The four tab pages share the bottom bar (TabShell).
        ShellRoute(
          builder: (_, s, child) => TabShell(location: s.uri.path, child: child),
          routes: [
            GoRoute(path: '/home', pageBuilder: (_, _) => const NoTransitionPage(child: HomeScreen())),
            GoRoute(path: '/cards', pageBuilder: (_, _) => const NoTransitionPage(child: FlashcardsScreen())),
            GoRoute(path: '/ranking', pageBuilder: (_, _) => const NoTransitionPage(child: RankingScreen())),
            GoRoute(path: '/settings', pageBuilder: (_, _) => const NoTransitionPage(child: SettingsScreen())),
          ],
        ),
        GoRoute(
          path: '/lesson/:unit',
          builder: (_, s) => LessonScreen(
            key: ValueKey(s.uri.toString()),
            unitId: s.pathParameters['unit']!,
            node: int.tryParse(s.uri.queryParameters['node'] ?? '') ?? -1,
          ),
        ),

        GoRoute(path: '/reset-password', builder: (_, _) => const ResetPasswordScreen()),
      ],
    );

class LawlingoApp extends StatelessWidget {
  final AppProvider app;
  final GoRouter router;
  const LawlingoApp({super.key, required this.app, required this.router});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: app,
      child: MaterialApp.router(
        title: 'ลอว์ลิง',
        debugShowCheckedModeBanner: false,
        theme: Brand.theme(),
        routerConfig: router,
        builder: (context, child) => ResponsiveFrame(child: child!),
      ),
    );
  }
}
