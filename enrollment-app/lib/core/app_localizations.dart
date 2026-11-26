import 'package:flutter/material.dart';

import 'khmer_translations.dart';

/// Only UI messages are translated. API identifiers and user content stay intact.
extension AppLocalizations on BuildContext {
  bool get isKhmer => Localizations.localeOf(this).languageCode == 'km';

  AppTranslations get translations => AppTranslations(isKhmer: isKhmer);

  String tr(String message, [List<Object?> arguments = const []]) =>
      translations.tr(message, arguments);

  String scheduleDays(List<String> days) => days.map(tr).join(' · ');

  String compactScheduleDays(List<String> days) {
    final selected = days.toSet();
    const week = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'};
    if (selected.length == week.length && selected.containsAll(week)) {
      return tr('Every day');
    }
    const weekdays = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri'};
    if (selected.length == weekdays.length && selected.containsAll(weekdays)) {
      return '${tr('Mon')} – ${tr('Fri')}';
    }
    return scheduleDays(days);
  }

  String courseDuration(int months) =>
      months == 1 ? tr('1 month') : tr('{0} months', [months]);

  String scheduleDateRange(String? startDate, String? endDate) {
    if (startDate == null || endDate == null) return tr('Dates not set');
    final start = DateTime.tryParse(startDate);
    final end = DateTime.tryParse(endDate);
    if (start == null || end == null) return '$startDate – $endDate';
    final dates = MaterialLocalizations.of(this);
    final startLabel = dates.formatShortMonthDay(start);
    final endLabel = dates.formatShortMonthDay(end);
    if (start.year == end.year) {
      return '$startLabel – $endLabel, ${end.year}';
    }
    String shortYear(DateTime date) =>
        '’${(date.year % 100).toString().padLeft(2, '0')}';
    return '$startLabel ${shortYear(start)} – $endLabel ${shortYear(end)}';
  }
}

/// A snapshot for async operations that must not retain a BuildContext.
class AppTranslations {
  final bool isKhmer;

  const AppTranslations({required this.isKhmer});

  String tr(String message, [List<Object?> arguments = const []]) {
    final result = isKhmer ? khmerTranslations[message] ?? message : message;
    // Replace in one pass so braces in user content cannot become placeholders.
    return result.replaceAllMapped(RegExp(r'\{(\d+)\}'), (match) {
      final index = int.parse(match[1]!);
      return index < arguments.length ? '${arguments[index] ?? ''}' : match[0]!;
    });
  }
}
