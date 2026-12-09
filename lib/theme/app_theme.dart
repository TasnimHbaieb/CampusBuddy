import 'package:flutter/material.dart';

/// Palette, typographie et thèmes Material 3 partagés par toute l'application.
///
/// L'identité « campus premium » associe une sarcelle profonde et posée, un
/// terracotta chaleureux et un sable doré. Les titres utilisent Poppins, le
/// texte courant Plus Jakarta Sans : plus de personnalité qu'une police
/// système, tout en restant très lisible.
abstract final class AppTheme {
  /// Anciens noms conservés pour les écrans qui les référencent encore.
  static const Color coral = Color(0xFFE76F51);
  static const Color teal = Color(0xFF0B6E6E);
  static const Color mango = Color(0xFFC98A1B);
  static const Color plum = Color(0xFF16292D);

  /// Couleurs de marque, également utiles aux dégradés des écrans.
  static const Color ink = Color(0xFF16292D);
  static const Color sand = Color(0xFFFBF8F2);
  static const Color gold = Color(0xFFC98A1B);
  static const Color deepTeal = Color(0xFF0B6E6E);

  static const String fontBody = 'PlusJakartaSans';
  static const String fontDisplay = 'Poppins';

  static const double spacing = 16.0;
  static const double radius = 20.0;

  /// Seuil au-delà duquel on utilise un rail de navigation latéral.
  static const double railBreakpoint = 920;

  /// Largeur maximale du contenu sur les écrans de bureau.
  static const double maxContentWidth = 1080;

  static ThemeData get light => _theme(_lightScheme());

  static ThemeData get dark => _theme(_darkScheme());

  static ColorScheme _lightScheme() {
    final ColorScheme base = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.light,
    );
    return base.copyWith(
      primary: const Color(0xFF0B6E6E),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFCCEBE7),
      onPrimaryContainer: const Color(0xFF063F3F),
      secondary: const Color(0xFFE76F51),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFFFDAD0),
      onSecondaryContainer: const Color(0xFF4A160A),
      tertiary: const Color(0xFFC98A1B),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFFFE7B3),
      onTertiaryContainer: const Color(0xFF3D2A00),
      surface: const Color(0xFFFBF8F2),
      onSurface: const Color(0xFF16292D),
      onSurfaceVariant: const Color(0xFF51666A),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF6F1E8),
      surfaceContainer: const Color(0xFFEFE8DC),
      surfaceContainerHigh: const Color(0xFFE7DFD1),
      surfaceContainerHighest: const Color(0xFFDED5C5),
      outline: const Color(0xFF6F8285),
      outlineVariant: const Color(0xFFD9E2DF),
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      errorContainer: const Color(0xFFFFDAD6),
      onErrorContainer: const Color(0xFF410002),
      inverseSurface: const Color(0xFF22383C),
      onInverseSurface: const Color(0xFFE9F2F0),
      inversePrimary: const Color(0xFF7FD8D1),
      shadow: const Color(0xFF0E2A2C),
      surfaceTint: teal,
    );
  }

  static ColorScheme _darkScheme() {
    final ColorScheme base = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.dark,
    );
    return base.copyWith(
      primary: const Color(0xFF6FD6CF),
      onPrimary: const Color(0xFF003735),
      primaryContainer: const Color(0xFF00504C),
      onPrimaryContainer: const Color(0xFFA8F2EC),
      secondary: const Color(0xFFFFB4A1),
      onSecondary: const Color(0xFF5A1600),
      secondaryContainer: const Color(0xFF7C2D12),
      onSecondaryContainer: const Color(0xFFFFDAD0),
      tertiary: const Color(0xFFF2C46B),
      onTertiary: const Color(0xFF3D2A00),
      tertiaryContainer: const Color(0xFF5B4100),
      onTertiaryContainer: const Color(0xFFFFE7B3),
      surface: const Color(0xFF0D191B),
      onSurface: const Color(0xFFE9F2F0),
      onSurfaceVariant: const Color(0xFFB3C7C5),
      surfaceContainerLowest: const Color(0xFF081214),
      surfaceContainerLow: const Color(0xFF132225),
      surfaceContainer: const Color(0xFF182B2E),
      surfaceContainerHigh: const Color(0xFF21373A),
      surfaceContainerHighest: const Color(0xFF2C4447),
      outline: const Color(0xFF8AA0A2),
      outlineVariant: const Color(0xFF3B5154),
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      errorContainer: const Color(0xFF93000A),
      onErrorContainer: const Color(0xFFFFDAD6),
      inverseSurface: const Color(0xFFE9F2F0),
      onInverseSurface: const Color(0xFF1C3033),
      inversePrimary: const Color(0xFF0B6E6E),
      shadow: Colors.black,
      surfaceTint: const Color(0xFF6FD6CF),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    final TextTheme base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
    ).textTheme;
    TextStyle display(TextStyle? style, {double? spacing}) => style!.copyWith(
      fontFamily: fontDisplay,
      fontWeight: FontWeight.w700,
      letterSpacing: spacing,
      height: 1.08,
      color: scheme.onSurface,
    );
    TextStyle ui(TextStyle? style, FontWeight weight, {double? spacing}) =>
        style!.copyWith(
          fontFamily: fontBody,
          fontWeight: weight,
          letterSpacing: spacing,
          color: scheme.onSurface,
        );
    return base.copyWith(
      displayLarge: display(base.displayLarge, spacing: -1.6),
      displayMedium: display(base.displayMedium, spacing: -1.2),
      displaySmall: display(base.displaySmall, spacing: -0.8),
      headlineLarge: display(base.headlineLarge, spacing: -0.8),
      headlineMedium: display(base.headlineMedium, spacing: -0.6),
      headlineSmall: display(base.headlineSmall, spacing: -0.4),
      titleLarge: display(base.titleLarge, spacing: -0.3),
      titleMedium: ui(base.titleMedium, FontWeight.w700),
      titleSmall: ui(base.titleSmall, FontWeight.w700),
      bodyLarge: ui(base.bodyLarge, FontWeight.w400),
      bodyMedium: ui(base.bodyMedium, FontWeight.w400),
      bodySmall: ui(base.bodySmall, FontWeight.w400),
      labelLarge: ui(base.labelLarge, FontWeight.w700),
      labelMedium: ui(base.labelMedium, FontWeight.w600),
      labelSmall: ui(base.labelSmall, FontWeight.w600, spacing: 0.1),
    );
  }

  static ThemeData _theme(ColorScheme scheme) {
    final bool isDark = scheme.brightness == Brightness.dark;
    final TextTheme textTheme = _textTheme(scheme);
    final Color cardColor = isDark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;
    final Color inputColor = isDark
        ? scheme.surfaceContainerHigh
        : scheme.surfaceContainerLowest;
    final RoundedRectangleBorder cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: isDark ? scheme.surface : sand,
      canvasColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: scheme.shadow.withValues(alpha: 0.18),
        margin: const EdgeInsets.symmetric(vertical: 7),
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.65),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(
          fontFamily: fontBody,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
        labelStyle: TextStyle(
          fontFamily: fontBody,
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.primary,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.85),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.85),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 50)),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
          backgroundColor: WidgetStatePropertyAll<Color>(scheme.primary),
          foregroundColor: WidgetStatePropertyAll<Color>(scheme.onPrimary),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            TextStyle(fontFamily: fontBody, fontWeight: FontWeight.w700),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: TextStyle(
          fontFamily: fontBody,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: isDark ? scheme.surfaceContainerHigh : cardColor,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.75)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: fontBody,
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        elevation: 0,
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((
          Set<WidgetState> states,
        ) {
          return IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((
          Set<WidgetState> states,
        ) {
          return TextStyle(
            fontFamily: fontBody,
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        minWidth: 84,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(
          color: scheme.onPrimaryContainer,
          size: 24,
        ),
        unselectedIconTheme: IconThemeData(
          color: scheme.onSurfaceVariant,
          size: 24,
        ),
        selectedLabelTextStyle: TextStyle(
          fontFamily: fontBody,
          fontWeight: FontWeight.w700,
          color: scheme.primary,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: fontBody,
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        textColor: scheme.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? scheme.primary : null,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? scheme.onPrimary : null,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? scheme.primary : null,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.22),
        selectionHandleColor: scheme.primary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: TextStyle(
          fontFamily: fontBody,
          fontSize: 12,
          color: scheme.onInverseSurface,
        ),
      ),
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }
}
