import 'package:material_ui/material_ui.dart';

/// Flat colors for the chat. One accent, warm paper, no shadows.
class ConnectColors {
  const ConnectColors._();

  static const paper = Color(0xFFF4F1EA);
  static const ink = Color(0xFF1F1A17);
  static const muted = Color(0xFF6B645C);
  static const line = Color(0xFFE4DDD2);
  static const accent = Color(0xFF0E6B62);
  static const warning = Color(0xFF9A3412);
  static const warningSoft = Color(0xFFF8EDE6);
}

class InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const InstantPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

ThemeData buildConnectTheme() {
  const ink = ConnectColors.ink;
  const accent = ConnectColors.accent;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: accent,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
    ),
    scaffoldBackgroundColor: ConnectColors.paper,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: ConnectColors.paper,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    dividerColor: ConnectColors.line,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: const BorderSide(color: ConnectColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: ConnectColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ConnectColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ConnectColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: accent, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: InstantPageTransitionsBuilder(),
        TargetPlatform.iOS: InstantPageTransitionsBuilder(),
        TargetPlatform.macOS: InstantPageTransitionsBuilder(),
        TargetPlatform.linux: InstantPageTransitionsBuilder(),
        TargetPlatform.windows: InstantPageTransitionsBuilder(),
        TargetPlatform.fuchsia: InstantPageTransitionsBuilder(),
      },
    ),
  );
}

String formatMessageTime(DateTime sentAt) {
  final local = sentAt.toLocal();
  final hour24 = local.hour;
  final hour = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = hour24 >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}
