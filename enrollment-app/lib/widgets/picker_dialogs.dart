import 'package:flutter/material.dart';

/// Keeps cross-year range headings short while retaining localized calendars.
class CompactDateCalendarDelegate extends GregorianCalendarDelegate {
  const CompactDateCalendarDelegate();

  @override
  String formatShortDate(DateTime date, MaterialLocalizations localizations) =>
      localizations.formatCompactDate(date);
}

/// The stock range picker fills the route. Bound it independently of the
/// application's smaller confirmation dialogs and respect device safe areas.
Widget buildDateRangeDialog(BuildContext context, Widget? child) =>
    _buildPickerFrame(context, child, const EdgeInsets.all(16));

Widget _buildPickerFrame(
  BuildContext context,
  Widget? child,
  EdgeInsets padding,
) {
  final keyboard = MediaQuery.viewInsetsOf(context);
  return Padding(
    padding: keyboard,
    child: SafeArea(
      child: Padding(
        padding: padding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final theme = Theme.of(context);
            final scale = MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.3).scale(1);
            final height = keyboard.bottom > 0
                ? constraints.maxHeight.clamp(320.0, 640.0)
                : constraints.maxHeight.clamp(0.0, 640.0);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  child: SizedBox(
                    height: height,
                    child: MediaQuery.removeViewInsets(
                      context: context,
                      removeBottom: true,
                      child: Theme(
                        data: theme.copyWith(
                          dialogTheme: theme.dialogTheme.copyWith(
                            constraints: const BoxConstraints(maxWidth: 560),
                          ),
                          datePickerTheme: DatePickerTheme.of(context).copyWith(
                            rangePickerShape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            headerHeadlineStyle: theme.textTheme.titleLarge,
                            rangePickerHeaderHeadlineStyle: theme
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontSize:
                                      (constraints.maxWidth < 360 ? 14 : 18) /
                                      scale,
                                ),
                          ),
                        ),
                        child: child!,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Landscape clock layouts need more width than confirmation dialogs. Reduce
/// internal padding on short screens so the dial and its controls remain visible.
Widget buildTimePickerDialog(BuildContext context, Widget? child) {
  final theme = Theme.of(context);
  return Theme(
    data: theme.copyWith(
      dialogTheme: theme.dialogTheme.copyWith(
        constraints: const BoxConstraints(maxWidth: 560),
      ),
      timePickerTheme: theme.timePickerTheme.copyWith(
        padding: MediaQuery.sizeOf(context).height < 500
            ? const EdgeInsets.all(8)
            : theme.timePickerTheme.padding,
      ),
    ),
    child: Builder(
      builder: (context) => _buildPickerFrame(context, child, EdgeInsets.zero),
    ),
  );
}
