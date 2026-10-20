import 'package:flutter/material.dart';

import 'constants.dart';
import 'theme.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDate(DateTime? date) {
  if (date == null) return '-';
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

String monthLabel(int month) => _months[month - 1];

Color statusColor(ReadingStatus status) {
  switch (status) {
    case ReadingStatus.unread:
      return AppTheme.unreadColor;
    case ReadingStatus.reading:
      return AppTheme.readingColor;
    case ReadingStatus.completed:
      return AppTheme.completedColor;
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
}
