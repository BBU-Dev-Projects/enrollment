import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';
import '../core/shift_style.dart';
import '../models/schedule.dart';
import 'course_card.dart' show Tag;

/// Shared class details for administrators and students.
class ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Widget? action;
  final bool showDateHint;

  const ScheduleCard({
    super.key,
    required this.schedule,
    this.onTap,
    this.trailing,
    this.action,
    this.showDateHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = schedule;
    final theme = Theme.of(context);
    final style = shiftStyle(s.shift);
    final seatColor = s.isFull ? theme.colorScheme.error : AppColors.muted;
    final daysLabel = context.compactScheduleDays(s.days);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, trailing == null ? 16 : 10, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: style.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(style.icon, color: style.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.tr(s.shiftLabel)} · ${s.timeText}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            daysLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.35,
                      ),
                      child: Tag(
                        context.tr(s.statusLabel),
                        backgroundColor: AppColors.ink,
                        textColor: AppColors.onInk,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  right: trailing == null ? 0 : 12,
                  top: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Tooltip(
                            message: s.teacherName,
                            child: _info(
                              context,
                              Icons.person_outline,
                              s.teacherName,
                              maxLines: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Tooltip(
                              message: context.tr('Room {0}', [s.roomNumber]),
                              child: _info(
                                context,
                                Icons.meeting_room_outlined,
                                context.tr('Room {0}', [s.roomNumber]),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 10),
                    Tooltip(
                      message: context.tr(s.dateText),
                      child: Semantics(
                        label: context.tr(s.dateText),
                        excludeSemantics: true,
                        child: _info(
                          context,
                          Icons.calendar_today_outlined,
                          context.scheduleDateRange(s.startDate, s.endDate),
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    if (showDateHint && s.status == 'needs_dates')
                      Text(
                        context.tr(
                          'Edit this class to set dates before accepting enrollments.',
                        ),
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    const SizedBox(height: 8),
                    _info(
                      context,
                      Icons.event_seat_outlined,
                      s.isFull
                          ? context.tr('Full · {0} seats', [s.maxCapacity])
                          : context.tr('{0}/{1} seats free', [
                              s.seatsAvailable,
                              s.maxCapacity,
                            ]),
                      color: seatColor,
                    ),
                    if (action != null) ...[
                      const SizedBox(height: 14),
                      SizedBox(width: double.infinity, child: action!),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(
    BuildContext context,
    IconData icon,
    String text, {
    Color? color,
    int? maxLines,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color ?? AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
