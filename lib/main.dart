import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'core/widgets/ai_floating_bubble.dart';
import 'core/widgets/theme_backdrop.dart';
import 'features/dashboard/home_page.dart';
import 'features/roles/seller_page.dart';
import 'features/roles/admin_page.dart';
import 'features/roles/developer_page.dart';
import 'features/roles/moderator_page.dart';
import 'features/roles/admin_atas_page.dart';
import 'features/roles/high_admin_page.dart';
import 'features/roles/mafia_page.dart';
import 'features/roles/staff_page.dart';

import 'features/roles/kingz_page.dart';
import 'features/roles/owner_page.dart';
import 'features/auth/landing.dart';
import 'features/chat/public_chat_page.dart';
import 'features/auth/fingerprint_intro_page.dart';
import 'features/game/onxycraff_hub.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Alamat API dibaca dari Config.json GitHub (fallback: cache lokal,
  // lalu nilai bawaan). Server bisa dipindah tanpa build ulang APK.
  final configFuture = loadRemoteConfig(timeout: const Duration(seconds: 4));

  // Muat preset yang tersimpan sebelum runApp agar homepage, login,
  // dan dashboard memakai tema yang sama sejak frame pertama.
  await AppThemeController.instance.load();
  await configFuture;
  try {
    final t = AppThemeController.current;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          t.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
      statusBarBrightness:
          t.brightness == Brightness.dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: t.card,
      systemNavigationBarIconBrightness:
          t.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
    ));
  } catch (e) {
    debugPrint('⚠️ Failed to set system UI: $e');
  }

  // Saat aplikasi kembali ke depan, ambil ulang Config.json (maks 1x/5 menit).
  AppLifecycleListener(onResume: () {
    final last = lastRemoteConfigSync;
    if (last != null && DateTime.now().difference(last) < const Duration(minutes: 5)) {
      return;
    }
    loadRemoteConfig(force: true).catchError((Object error) {
      debugPrint('X-ONXY config refresh: $error');
    });
  });

  // Jaring pengaman global: error apa pun yang tidak tertangkap akan
  // dicatat (tidak membuat aplikasi mati / FC).
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('🚨 FLUTTER ERROR: ${details.exception}');
    debugPrint('🚨 STACK: ${details.stack}');
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('🚨 UNCAUGHT ERROR: $error');
    debugPrint('🚨 STACK: $stack');
    return true; // aplikasi tetap berjalan, tidak crash.
  };
  runZonedGuarded(() {
    runApp(const MyApp());
  }, (Object error, StackTrace stack) {
    debugPrint('🚨 ZONE ERROR: $error');
    debugPrint('🚨 STACK: $stack');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ ValueListenableBuilder — WAJIB, biar MaterialApp refresh pas tema ganti
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        return MaterialApp(
          title: 'X-ONXY',
          debugShowCheckedModeBanner: false,
          navigatorKey: xonxyFloatingNavigatorKey,
          builder: (context, child) {
            return Stack(
              fit: StackFit.expand,
              children: [
                const ThemeBackdrop(key: ValueKey('theme_backdrop')),
                if (child != null) child,
                const XonxyFloatingAiBubble(),
              ],
            );
          },
          // ✅ PAKAI theme dari builder (bukan hardcode xonxyOriginal)
          theme: AppThemeData.build(theme),
          initialRoute: '/',
          onGenerateRoute: (settings) {
            try {
              switch (settings.name) {
                case '/':
                  return MaterialPageRoute(builder: (_) => const LandingPage());

                case '/login':
                  return MaterialPageRoute(
                    builder: (_) => const FingerprintIntroPage(nextPage: LoginPage(), phase: 'before_login'),
                  );

                case '/dashboard':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  final _lb = List<Map<String, dynamic>>.from(args['listBug'] ?? []);
                  return MaterialPageRoute(
                    builder: (_) => DashboardPage(
                      username: args['username'] ?? '',
                      password: args['password'] ?? '',
                      role: (args['role'] ?? 'member').toString(),
                      sessionKey: args['key'] ?? args['sessionKey'] ?? '',
                      expiredDate: args['expiredDate'] ?? '',
                      listBug:       _lb,
                      listBugNumber: List<Map<String, dynamic>>.from(args['listBugNumber'] ?? _lb),
                      listBugGroup:  List<Map<String, dynamic>>.from(args['listBugGroup'] ?? []),
                      listDoos:      List<Map<String, dynamic>>.from(args['listDoos'] ?? []),
                      news:          List<Map<String, dynamic>>.from(args['news'] ?? []),
                    ),
                  );

                case '/home':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  final _lbh = List<Map<String, dynamic>>.from(args['listBug'] ?? []);
                  return MaterialPageRoute(
                    builder: (_) => HomePage(
                      username: args['username'] ?? '',
                      password: args['password'] ?? '',
                      listBug:       _lbh,
                      listBugNumber: List<Map<String, dynamic>>.from(args['listBugNumber'] ?? _lbh),
                      listBugGroup:  List<Map<String, dynamic>>.from(args['listBugGroup'] ?? []),
                      role:          (args['role'] ?? 'member').toString(),
                      expiredDate:   args['expiredDate'] ?? '',
                      sessionKey:    args['sessionKey'] ?? args['key'] ?? '',
                    ),
                  );

                case '/seller':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => SellerPage(keyToken: args['keyToken'] ?? ''),
                  );

                case '/admin':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => AdminPage(sessionKey: args['sessionKey'] ?? ''),
                  );

                case '/moderator':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(builder: (_) => ModeratorPage(sessionKey: args['sessionKey'] ?? ''));

                case '/admin_atas':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(builder: (_) => AdminAtasPage(sessionKey: args['sessionKey'] ?? ''));

                case '/high_admin':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(builder: (_) => HighAdminPage(sessionKey: args['sessionKey'] ?? ''));

                case '/mafia':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(builder: (_) => MafiaPage(sessionKey: args['sessionKey'] ?? ''));

                case '/staff':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(builder: (_) => StaffPage(sessionKey: args['sessionKey'] ?? ''));

                case '/developer':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => DeveloperPage(sessionKey: args['sessionKey'] ?? ''),
                  );

                case '/kingz':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => KingzPage(sessionKey: args['sessionKey'] ?? ''),
                  );

                case '/owner':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => OwnerPage(
                      sessionKey: args['sessionKey'] ?? '',
                      username: args['username'] ?? '',
                    ),
                  );

                case '/onxycraff':
                  final args = (settings.arguments ?? {}) as Map<String, dynamic>;
                  return MaterialPageRoute(
                    builder: (_) => OnxycraffHubPage(
                      username: (args['username'] ?? 'Player').toString(),
                    ),
                  );

                case '/chat':
                  final args = settings.arguments as Map<String, dynamic>?;
                  return MaterialPageRoute(
                    builder: (_) => PublicChatPage(
                      sessionKey: args?['sessionKey'] ?? '',
                      username: args?['username'] ?? 'User',
                      role: args?['role'] ?? 'user',
                    ),
                  );

                default:
                  return MaterialPageRoute(
                    builder: (_) => const Scaffold(
                      body: Center(
                        child: Text(
                          "SERVER SEDANG MAINTENANCE",
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ),
                    ),
                  );
              }
            } catch (e) {
              debugPrint('🚨 ROUTE ERROR: $e');
              return MaterialPageRoute(
                builder: (_) => Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 60, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            'Error: $e',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }
}