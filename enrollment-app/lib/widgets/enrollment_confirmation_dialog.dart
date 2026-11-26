import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';
import '../models/course.dart';
import '../models/schedule.dart';

Future<bool?> showEnrollmentConfirmationDialog(
  BuildContext context, {
  required Course course,
  required Schedule schedule,
}) => showDialog<bool>(
  context: context,
  builder: (context) {
    final theme = Theme.of(context);

    return AlertDialog(
      scrollable: true,
      title: Text(context.tr('Confirm enrollment')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            course.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail(
                  context,
                  Icons.schedule_outlined,
                  '${context.tr(schedule.shiftLabel)} · ${schedule.timeText}',
                ),
                const SizedBox(height: 8),
                _detail(
                  context,
                  Icons.repeat_rounded,
                  context.compactScheduleDays(schedule.days),
                ),
                const SizedBox(height: 8),
                Tooltip(
                  message: context.tr(schedule.dateText),
                  child: Semantics(
                    label: context.tr(schedule.dateText),
                    excludeSemantics: true,
                    child: _detail(
                      context,
                      Icons.calendar_today_outlined,
                      context.scheduleDateRange(
                        schedule.startDate,
                        schedule.endDate,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _detail(context, Icons.person_outline, schedule.teacherName),
              _detail(
                context,
                Icons.meeting_room_outlined,
                context.tr('Room {0}', [schedule.roomNumber]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Course fee'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                course.fee > 0 ? course.feeText : context.tr('Free'),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              course.fee > 0
                  ? 'Choose a payment method next.'
                  : 'Staff will review your enrollment.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: 12,
            overflowSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(context.tr('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  context.tr(course.fee > 0 ? 'Continue to payment' : 'Enroll'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  },
);

Widget _detail(BuildContext context, IconData icon, String text) => Row(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Icon(icon, size: 16, color: AppColors.muted),
    const SizedBox(width: 8),
    Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
  ],
);
