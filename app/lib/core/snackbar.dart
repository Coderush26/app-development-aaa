import 'package:flutter/material.dart';

import 'constants.dart';

/// Theme-safe snackbar helper.
///
/// Always uses dark surfaces with high-contrast text so messages stay
/// readable in the BiteByte dark editorial theme.
void showSnack(BuildContext context, String message, {bool error = false}) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final scheme = Theme.of(context).colorScheme;
  final bg = error ? scheme.error : Brand.bgElevated;
  final fg = error ? scheme.onError : Brand.textPrimary;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: error
                ? scheme.error
                : Brand.outlineSoft,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            color: fg,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        duration: Duration(seconds: error ? 4 : 3),
      ),
    );
}
