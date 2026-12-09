import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_editor_arguments.dart';
import 'package:campus_buddy/screens/ai_assistant_screen.dart';
import 'package:campus_buddy/screens/event_detail_screen.dart';
import 'package:campus_buddy/screens/event_editor_screen.dart';
import 'package:campus_buddy/screens/login_screen.dart';
import 'package:campus_buddy/screens/main_shell.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:flutter/material.dart';

/// Routes nommées explicites de l'application.
abstract final class Routes {
  static const String login = '/login';
  static const String home = '/';
  static const String eventDetail = '/event-detail';
  static const String eventEditor = '/event-editor';
  static const String aiAssistant = '/ai-assistant';
}

/// Fabrique de routes : convertit les arguments génériques en paramètres typés.
///
/// Les dépendances facultatives de l'assistant (moteur et horloge) permettent
/// de rendre les captures d'écran reproductibles sans modifier le comportement
/// de production.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    AiService? aiService,
    DateTime Function()? aiClock,
  }) {
    switch (settings.name) {
      case Routes.login:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
      case Routes.home:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => MainShell(aiService: aiService, aiClock: aiClock),
        );
      case Routes.eventDetail:
        final Object? arguments = settings.arguments;
        if (arguments is CampusEvent) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (BuildContext context) {
              final bool canFavorite = PermissionService.canFavoriteEvents(
                CampusDataScope.maybeOf(context)?.currentUser,
              );
              return EventDetailScreen(
                event: arguments,
                canFavorite: canFavorite,
              );
            },
          );
        }
        return _errorRoute(
          settings,
          'Argument invalide pour ${Routes.eventDetail}.',
        );
      case Routes.eventEditor:
        final Object? arguments = settings.arguments;
        final EventEditorArguments? editorArguments =
            arguments is EventEditorArguments ? arguments : null;
        if (editorArguments == null) {
          return _errorRoute(
            settings,
            'Argument invalide pour ${Routes.eventEditor}.',
          );
        }
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) =>
              EventEditorScreen(initialEvent: editorArguments.event),
        );
      case Routes.aiAssistant:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => Scaffold(
            body: AiAssistantScreen(service: aiService, clock: aiClock),
          ),
        );
      default:
        return _errorRoute(settings, 'Route inconnue : ${settings.name}');
    }
  }

  static Route<dynamic> _errorRoute(RouteSettings settings, String message) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Erreur de navigation')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
