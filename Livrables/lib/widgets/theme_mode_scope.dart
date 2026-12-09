import 'package:flutter/material.dart';

/// Rend le mode de thème réactif accessible depuis n'importe quel écran.
class ThemeModeScope extends InheritedWidget {
  const ThemeModeScope({
    required this.notifier,
    required super.child,
    super.key,
  });

  final ValueNotifier<ThemeMode> notifier;

  static ThemeModeScope of(BuildContext context) {
    final ThemeModeScope? scope = context
        .dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'ThemeModeScope absent de l arbre de widgets.');
    return scope!;
  }

  @override
  bool updateShouldNotify(ThemeModeScope oldWidget) =>
      notifier != oldWidget.notifier;
}
