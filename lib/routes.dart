import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/screens/event_detail_screen.dart';
import 'package:campus_buddy/screens/main_shell.dart';
import 'package:flutter/material.dart';

/// Routes nommées explicites de l'application.
abstract final class Routes {
  static const String home = '/';
  static const String eventDetail = '/event-detail';
}

/// Fabrique de routes : convertit les arguments génériques en paramètres typés.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.home:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => const MainShell(),
        );
      case Routes.eventDetail:
        final Object? arguments = settings.arguments;
        if (arguments is CampusEvent) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (_) => EventDetailScreen(event: arguments),
          );
        }
        return _errorRoute(
          settings,
          'Argument invalide pour ${Routes.eventDetail}.',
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
