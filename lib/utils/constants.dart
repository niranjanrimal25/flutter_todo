import 'package:flutter/material.dart';

/// Design tokens for the app.
///
/// The palette is deliberately restrained: warm paper, white surfaces,
/// hairline borders and near-black ink for text and primary actions. A single
/// muted slate is the accent. Colour is used to carry meaning (priority,
/// success, danger) and never for decoration, which keeps the interface calm
/// and consistent in both light and dark mode.
class AppColors {
  /// Accent used for icons, links, selection and the primary action button.
  static const Color primary = Color(0xFF3D4A57);
  static const Color primaryLight = Color(0xFF8C99A6);
  static const Color secondary = Color(0xFF6E6A63);

  /// Warm paper background — softer than pure white, never harsh.
  static const Color background = Color(0xFFF6F5F1);
  static const Color cardWhite = Color(0xFFFFFFFF);

  static const Color textDark = Color(0xFF1B1B1A);
  static const Color textGrey = Color(0xFF6A6A66);
  static const Color textLight = Color(0xFFA5A49E);

  /// Hairline used instead of drop shadows to separate surfaces.
  static const Color border = Color(0xFFE5E2DA);
  static const Color surfaceMuted = Color(0xFFEFEEE9);

  static const Color success = Color(0xFF3E6B52);
  static const Color warning = Color(0xFFA8792A);
  static const Color danger = Color(0xFFA63A2E);

  // Dark mode — true dark greys, no blue cast, so it feels like the same app.
  static const Color darkBackground = Color(0xFF121213);
  static const Color darkCard = Color(0xFF1B1B1D);
  static const Color darkSurface = Color(0xFF17171A);
  static const Color darkSurfaceMuted = Color(0xFF232326);
  static const Color darkBorder = Color(0xFF2C2C2F);
  static const Color darkTextPrimary = Color(0xFFF3F2EF);
  static const Color darkTextSecondary = Color(0xFF9C9B96);
  static const Color darkTextLight = Color(0xFF6E6D69);

  /// Accent used by Material components in dark mode. A light slate keeps
  /// filled buttons and selected states readable on the near-black canvas.
  static const Color darkAccent = Color(0xFFC3CCD4);
  static const Color darkOnAccent = Color(0xFF1A1F24);

  // ---------- Brightness-aware helpers ----------
  // These keep new widgets free of `isDark ? a : b` noise.

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color canvasOf(BuildContext context) =>
      _isDark(context) ? darkBackground : background;

  static Color surfaceOf(BuildContext context) =>
      _isDark(context) ? darkCard : cardWhite;

  static Color surfaceMutedOf(BuildContext context) =>
      _isDark(context) ? darkSurfaceMuted : surfaceMuted;

  static Color hairlineOf(BuildContext context) =>
      _isDark(context) ? darkBorder : border;

  static Color inkOf(BuildContext context) =>
      _isDark(context) ? darkTextPrimary : textDark;

  static Color mutedInkOf(BuildContext context) =>
      _isDark(context) ? darkTextSecondary : textGrey;

  static Color faintInkOf(BuildContext context) =>
      _isDark(context) ? darkTextLight : textLight;

  static Color accentOf(BuildContext context) =>
      _isDark(context) ? darkAccent : primary;

  static Color onAccentOf(BuildContext context) =>
      _isDark(context) ? darkOnAccent : Colors.white;
}

enum Priority { low, medium, high }

extension PriorityExtension on Priority {
  /// Explicit rank used by task sorting. Keep this independent of enum index
  /// so the display rule is clear even if the enum declaration is reordered.
  int get sortOrder {
    switch (this) {
      case Priority.low:
        return 0;
      case Priority.medium:
        return 1;
      case Priority.high:
        return 2;
    }
  }

  String get label {
    switch (this) {
      case Priority.low:
        return 'Low';
      case Priority.medium:
        return 'Medium';
      case Priority.high:
        return 'High';
    }
  }

  /// Muted, print-like priority colours instead of saturated traffic lights.
  Color get color {
    switch (this) {
      case Priority.low:
        return const Color(0xFF7D8B99);
      case Priority.medium:
        return const Color(0xFFA8792A);
      case Priority.high:
        return const Color(0xFFA63A2E);
    }
  }

  IconData get icon {
    switch (this) {
      case Priority.low:
        return Icons.arrow_downward_rounded;
      case Priority.medium:
        return Icons.remove_rounded;
      case Priority.high:
        return Icons.arrow_upward_rounded;
    }
  }
}

enum TodoFilter { all, today, completed, pending }

extension TodoFilterExtension on TodoFilter {
  String get displayName {
    switch (this) {
      case TodoFilter.all:
        return 'All';
      case TodoFilter.today:
        return 'Today';
      case TodoFilter.completed:
        return 'Done';
      case TodoFilter.pending:
        return 'Pending';
    }
  }

  IconData get icon {
    switch (this) {
      case TodoFilter.all:
        return Icons.list_alt_rounded;
      case TodoFilter.today:
        return Icons.today_rounded;
      case TodoFilter.completed:
        return Icons.task_alt_rounded;
      case TodoFilter.pending:
        return Icons.pending_actions_rounded;
    }
  }
}
