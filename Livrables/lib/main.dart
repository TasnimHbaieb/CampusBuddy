import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/screens/login_screen.dart';
import 'package:campus_buddy/screens/main_shell.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/widgets/brand_logo.dart';
import 'package:campus_buddy/widgets/theme_mode_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CampusRepository? repository;
  try {
    repository = CampusRepository(await CampusDatabase.open());
  } catch (error) {
    // L'application reste utilisable en mémoire si la base ne peut pas être
    // ouverte, mais l'erreur n'est jamais masquée.
    debugPrint('Ouverture de la base locale impossible : $error');
  }
  runApp(CampusBuddyApp(repository: repository));
}

/// Racine de l'application : thème réactif + navigation nommée.
class CampusBuddyApp extends StatefulWidget {
  const CampusBuddyApp({
    this.aiService,
    this.aiClock,
    this.initialUser,
    this.repository,
    super.key,
  });

  /// Dépendances facultatives de l'assistant, injectées par les tests et les
  /// captures d'écran. En production, le moteur et l'horloge par défaut sont
  /// utilisés. L'horloge sert aussi de référence aux valeurs par défaut du
  /// planning pour rendre les captures reproductibles.
  final AiService? aiService;
  final DateTime Function()? aiClock;

  /// Compte déjà connecté. Réservé aux tests et captures afin de démarrer
  /// directement sur un espace précis ; la production démarre sur `/login`.
  final UserAccount? initialUser;

  /// Base SQLite commune. Absente en mode mémoire (tests et captures).
  final CampusRepository? repository;

  @override
  State<CampusBuddyApp> createState() => _CampusBuddyAppState();
}

class _CampusBuddyAppState extends State<CampusBuddyApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );
  late final CampusDataController _data = CampusDataController(
    currentUser: widget.initialUser,
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    _data.initialize();
  }

  @override
  void dispose() {
    _themeMode.dispose();
    _data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CampusDataScope(
      controller: _data,
      child: ThemeModeScope(
        notifier: _themeMode,
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: _themeMode,
          builder: (BuildContext context, ThemeMode mode, Widget? child) {
            return _buildApp(mode);
          },
        ),
      ),
    );
  }

  Widget _buildApp(ThemeMode mode) {
    return MaterialApp(
      title: 'CampusBuddy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const <Locale>[Locale('fr', 'FR')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: Routes.home,
      home: _StartupGate(aiService: widget.aiService, aiClock: widget.aiClock),
      onGenerateRoute: (RouteSettings settings) => AppRouter.onGenerateRoute(
        settings,
        aiService: widget.aiService,
        aiClock: widget.aiClock,
      ),
    );
  }
}

/// Affiche l'ouverture de la base locale puis l'écran de départ (connexion ou
/// espace de travail).
///
/// Ce widget reste sous une unique [MaterialApp] : la navigation n'est jamais
/// reconstruite avec une autre [MaterialApp] sans `home`, ce qui faisait
/// échouer la construction de la route initiale.
class _StartupGate extends StatelessWidget {
  const _StartupGate({this.aiService, this.aiClock});

  final AiService? aiService;
  final DateTime Function()? aiClock;

  @override
  Widget build(BuildContext context) {
    final CampusDataController data = CampusDataScope.of(context);
    if (!data.isReady) {
      return Scaffold(
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.9, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            builder: (BuildContext context, double scale, Widget? child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const BrandLogo(size: 76),
                const SizedBox(height: 14),
                Text(
                  'CampusBuddy',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 22),
                const SizedBox(
                  width: 160,
                  child: LinearProgressIndicator(minHeight: 5),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ouverture de la base locale…',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (data.currentUser == null) {
      return const LoginScreen();
    }
    return MainShell(aiService: aiService, aiClock: aiClock);
  }
}
