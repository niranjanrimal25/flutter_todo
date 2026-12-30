import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Centralized in-app action feedback. These SnackBars are intentionally
/// separate from system notifications used for alarms and reminders.
///
/// Styling comes from [SnackBarThemeData] so every toast in the app shares one
/// shape, elevation and typography.
class AppFeedback {
  static void show(
    BuildContext context,
    String message, {
    Color? backgroundColor,
    SnackBarAction? action,
    Duration duration = const Duration(milliseconds: 1800),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          duration: duration,
          action: action,
        ),
      );
  }

  static void success(BuildContext context, String message) {
    show(context, message, backgroundColor: AppColors.success);
  }

  static void error(BuildContext context, String message) {
    show(context, message, backgroundColor: AppColors.danger);
  }
}
