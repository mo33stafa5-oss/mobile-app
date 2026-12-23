import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/l10n.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'services/auth_service.dart';
import 'services/repositories.dart';
import 'widgets/design.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? firebaseError;
  try {
    // Uses android/app/google-services.json (see README).
    await Firebase.initializeApp();
  } catch (e) {
    firebaseError = e.toString();
  }
  runApp(firebaseError == null ? const App() : SetupErrorApp(error: firebaseError));
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthService _auth = AuthService();
  late final GoRouter _router = buildRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider(create: (_) => LocaleController()),
        Provider(create: (_) => CampaignsRepository()),
        Provider(create: (_) => CampaignsAdminRepository()),
        Provider(create: (_) => DonationsRepository()),
        Provider(create: (_) => DonationsAdminRepository()),
        Provider(create: (_) => ExpensesRepository()),
        Provider(create: (_) => TransparencyRepository()),
      ],
      child: Consumer2<LocaleController, AuthService>(
        builder: (context, loc, auth, _) {
          return MaterialApp.router(
            title: 'قباء',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            locale: loc.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: _router,
            builder: (context, child) {
              // Hold on a splash until the first auth state is known.
              if (!auth.ready) return const _Splash();
              return child ?? const SizedBox.shrink();
            },
          );
        },
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(colors: [Color(0xFF0F5F56), kGreenDeep], radius: 1.1, center: Alignment(0, -0.2)),
        ),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: StarPatternPainter(color: Color(0x0DFFFFFF)))),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/icon/icon.png', width: 110, height: 110),
              ),
              const SizedBox(height: 22),
              const Text('قباء',
                  style: TextStyle(
                      color: kGoldLight, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1, decoration: TextDecoration.none)),
              const SizedBox(height: 8),
              const Text('كل تبرع بيوصل لمستحقه',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w400, decoration: TextDecoration.none)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Shown when Firebase is not configured yet (google-services.json missing).
class SetupErrorApp extends StatelessWidget {
  final String error;
  const SetupErrorApp({super.key, required this.error});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.cloud_off, size: 64),
              const SizedBox(height: 16),
              const Text('Firebase is not configured yet.\nAdd android/app/google-services.json and rebuild.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(error, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }
}
