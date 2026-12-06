import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/shift_style.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../models/school_resource.dart';
import '../../services/schedule_manage_service.dart';
import '../../services/school_resource_service.dart';
import '../../widgets/picker_dialogs.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/form_section_heading.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/option_sheet.dart';
import '../../widgets/switch_card.dart';
import '../../widgets/user_avatar.dart';
import 'school_resource_form_screen.dart';

class ScheduleFormScreen extends StatefulWidget {
  final Course course;
  final bool? isCoursePublished;
  final bool courseSetup;

  /// null = create a new schedule, otherwise edit this one.
  final Schedule? schedule;

  const ScheduleFormScreen({
    super.key,
    required this.course,
    this.schedule,
    this.isCoursePublished,
    this.courseSetup = false,
  });

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  static const _allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayNames = {
    'Mon': 'Monday',
    'Tue': 'Tuesday',
    'Wed': 'Wednesday',
    'Thu': 'Thursday',
    'Fri': 'Friday',
    'Sat': 'Saturday',
    'Sun': 'Sunday',
  };
  final _directory = SchoolResourceService();
  List<SchoolResource> _teachers = [];
  List<SchoolResource> _rooms = [];
  int? _teacherId;
  int? _roomId;
  bool _loadingResources = true;
  String? _resourceError;

  static const _shiftDefaults = <String, (TimeOfDay, TimeOfDay)>{
    'morning': (TimeOfDay(hour: 7, minute: 30), TimeOfDay(hour: 9, minute: 0)),
    'afternoon': (
      TimeOfDay(hour: 13, minute: 30),
      TimeOfDay(hour: 15, minute: 0),
    ),
    'evening': (
      TimeOfDay(hour: 17, minute: 30),
      TimeOfDay(hour: 19, minute: 0),
    ),
  };

  final _service = ScheduleManageService();
  final _formKey = GlobalKey<FormState>();
  final _daysMenu = MenuController();
  late final TextEditingController _capacityCtrl;

  late String _shift;
  late Set<String> _days;
  late TimeOfDay _start;
  late TimeOfDay _end;
  bool _timesTouched = false;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _active = true;

  String? _daysError;
  String? _timeError;
  String? _error;
  bool _saving = false;

  bool get _isEdit => widget.schedule != null;

  static TimeOfDay _parse(String hhmm, TimeOfDay fallback) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h, minute: m);
  }

  static String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    final s = widget.schedule;

    _teacherId = s?.teacherId;
    _roomId = s?.roomId;
    _capacityCtrl = TextEditingController(text: '${s?.maxCapacity ?? 30}');

    _shift = s?.shift.isNotEmpty == true ? s!.shift : 'morning';
    _days = {...?s?.days};

    final defaults = _shiftDefaults[_shift]!;
    _start = s == null ? defaults.$1 : _parse(s.startTime, defaults.$1);
    _end = s == null ? defaults.$2 : _parse(s.endTime, defaults.$2);
    _timesTouched = s != null;
    _startDate = s == null
        ? DateUtils.dateOnly(DateTime.now())
        : DateTime.tryParse(s.startDate ?? '');
    _endDate = s == null
        ? _suggestEnd(_startDate!)
        : DateTime.tryParse(s.endDate ?? '');
    _active = s?.isActive ?? true;
    _loadResources();
  }

  DateTime _suggestEnd(DateTime start) {
    final target = DateTime(
      start.year,
      start.month + widget.course.durationMonths,
      1,
    );
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      start.day > lastDay ? lastDay : start.day,
    );
  }

  String _dateText(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  int get _months => widget.course.durationMonths;

  Future<void> _pickStartDate() async {
    final tr = context.translations.tr;
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateUtils.dateOnly(DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: tr('Start date'),
      confirmText: tr('Done'),
      builder: buildDateRangeDialog,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked;
      // The class always runs for the course length from the chosen day,
      // e.g. a 3-month course starting on the 25th ends on the 25th.
      if (_months > 0) {
        _endDate = _suggestEnd(picked);
      } else if (_endDate != null && _endDate!.isBefore(picked)) {
        _endDate = picked;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final start = _startDate;
    if (start == null) return _pickStartDate();
    final tr = context.translations.tr;
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate != null && !_endDate!.isBefore(start)
          ? _endDate!
          : _suggestEnd(start),
      firstDate: start,
      lastDate: DateTime(2100, 12, 31),
      helpText: tr('End date'),
      confirmText: tr('Done'),
      builder: buildDateRangeDialog,
    );
    if (picked == null || !mounted) return;
    setState(() => _endDate = picked);
  }

  Widget _dateField({
    required String name,
    required String label,
    required DateTime? value,
    required IconData icon,
    required VoidCallback onTap,
    required String? Function() validate,
  }) => TextFormField(
    key: ValueKey('schedule-$name-$value'),
    initialValue: value == null
        ? ''
        : MaterialLocalizations.of(context).formatShortDate(value),
    readOnly: true,
    enabled: !_saving,
    onTap: onTap,
    style: const TextStyle(fontWeight: FontWeight.w600),
    decoration: InputDecoration(
      labelText: label,
      hintText: name == 'start'
          ? context.tr('Select a start date')
          : context.tr('Select an end date'),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      prefixIcon: Icon(icon),
    ),
    validator: (_) => validate(),
  );

  Widget _dateFields() {
    final start = _dateField(
      name: 'start',
      label: context.tr('Start date'),
      value: _startDate,
      icon: Icons.event_outlined,
      onTap: _pickStartDate,
      validate: () =>
          _startDate == null ? context.tr('Select a start date') : null,
    );
    final end = _dateField(
      name: 'end',
      label: context.tr('End date'),
      value: _endDate,
      icon: Icons.event_available_outlined,
      onTap: _pickEndDate,
      validate: () {
        if (_startDate == null) return null;
        if (_endDate == null) return context.tr('Select start and end dates');
        if (_endDate!.isBefore(_startDate!)) {
          return context.tr('Must follow start date');
        }
        return null;
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 400 * scale) {
              return Column(children: [start, const SizedBox(height: 16), end]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: start),
                const SizedBox(width: 12),
                Expanded(child: end),
              ],
            );
          },
        ),
        if (_months > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_mode_rounded, size: 16, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr('End date follows the {0} course length.', [
                      context.courseDuration(_months),
                    ]),
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _toggleAllDays() => setState(() {
    _daysError = null;
    if (_days.length == _allDays.length) {
      _days.clear();
    } else {
      _days.addAll(_allDays);
    }
  });

  Widget _dayChip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.selected,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.line),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
  );

  ButtonStyle get _dayItemStyle => MenuItemButton.styleFrom(
    minimumSize: const Size.fromHeight(40),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  );

  Widget _daysDropdown() => LayoutBuilder(
    builder: (context, constraints) => MenuAnchor(
      controller: _daysMenu,
      consumeOutsideTap: true,
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, 6),
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomStart,
        backgroundColor: WidgetStatePropertyAll(AppColors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.line),
          ),
        ),
        minimumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 0)),
        maximumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 420)),
      ),
      menuChildren: [
        CheckboxMenuButton(
          key: const ValueKey('schedule-days-all'),
          value: _days.length == _allDays.length
              ? true
              : _days.isEmpty
              ? false
              : null,
          tristate: true,
          closeOnActivate: false,
          style: _dayItemStyle,
          onChanged: _saving ? null : (_) => _toggleAllDays(),
          child: Text(
            context.tr('Select all'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Divider(height: 1),
        ),
        for (final day in _allDays)
          CheckboxMenuButton(
            value: _days.contains(day),
            closeOnActivate: false,
            style: _dayItemStyle,
            onChanged: _saving
                ? null
                : (selected) => setState(() {
                    _daysError = null;
                    if (selected == true) {
                      _days.add(day);
                    } else {
                      _days.remove(day);
                    }
                  }),
            child: Text(context.tr(_dayNames[day]!)),
          ),
      ],
      builder: (context, controller, child) => InkWell(
        key: const ValueKey('schedule-days'),
        borderRadius: BorderRadius.circular(12),
        onTap: _saving
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
        child: InputDecorator(
          isEmpty: _days.isEmpty,
          decoration: InputDecoration(
            labelText: context.tr('Days'),
            hintText: context.tr('Select days'),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            prefixIcon: const Icon(Icons.calendar_view_week_outlined),
            suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            enabled: !_saving,
            errorText: _daysError,
          ),
          child: _days.isEmpty
              ? null
              : Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (_days.length == _allDays.length)
                      _dayChip(context.tr('Every day'))
                    else
                      for (final day in _allDays.where(_days.contains))
                        _dayChip(context.tr(day)),
                  ],
                ),
        ),
      ),
    ),
  );

  Widget _shiftPicker() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          context.tr('Shift'),
          style: TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
      ),
      Row(
        children: [
          for (final (index, shift) in _shiftDefaults.keys.indexed) ...[
            if (index > 0) const SizedBox(width: 10),
            Expanded(
              child: _ShiftCard(
                key: ValueKey('shift-$shift'),
                label: context.tr(shift[0].toUpperCase() + shift.substring(1)),
                time:
                    '${_fmt(_shiftDefaults[shift]!.$1)}–${_fmt(_shiftDefaults[shift]!.$2)}',
                icon: shiftStyle(shift).icon,
                selected: _shift == shift,
                onTap: _saving ? null : () => _setShift(shift),
              ),
            ),
          ],
        ],
      ),
    ],
  );

  @override
  void dispose() {
    _capacityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadResources() async {
    setState(() {
      _loadingResources = true;
      _resourceError = null;
    });
    try {
      final values = await Future.wait([
        _directory.fetch(SchoolResourceKind.teacher),
        _directory.fetch(SchoolResourceKind.room),
      ]);
      if (!mounted) return;
      setState(() {
        _teachers = values[0]
            .where(
              (item) => item.isActive || item.id == widget.schedule?.teacherId,
            )
            .toList();
        _rooms = values[1]
            .where(
              (item) => item.isActive || item.id == widget.schedule?.roomId,
            )
            .toList();
        if (!_teachers.any((item) => item.id == _teacherId)) _teacherId = null;
        if (!_rooms.any((item) => item.id == _roomId)) _roomId = null;
        _loadingResources = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _resourceError = e.message;
          _loadingResources = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _resourceError = context.tr('Could not load teachers and rooms.');
          _loadingResources = false;
        });
      }
    }
  }

  Future<void> _addResource(SchoolResourceKind kind) async {
    final saved = await Navigator.of(context).push<SchoolResource>(
      MaterialPageRoute(builder: (_) => SchoolResourceFormScreen(kind: kind)),
    );
    if (saved == null || !mounted) return;
    await _loadResources();
    if (!mounted || !saved.isActive) return;
    setState(() {
      if (kind == SchoolResourceKind.teacher &&
          _teachers.any((item) => item.id == saved.id)) {
        _teacherId = saved.id;
      }
      if (kind == SchoolResourceKind.room &&
          _rooms.any((item) => item.id == saved.id)) {
        _roomId = saved.id;
        _capacityCtrl.text = '${saved.capacity}';
      }
    });
  }

  SchoolResource? get _selectedRoom {
    for (final room in _rooms) {
      if (room.id == _roomId) return room;
    }
    return null;
  }

  void _setShift(String shift) {
    setState(() {
      _shift = shift;
      if (!_timesTouched) {
        final d = _shiftDefaults[shift]!;
        _start = d.$1;
        _end = d.$2;
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: buildTimePickerDialog,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _timesTouched = true;
      _timeError = null;
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    final tr = context.translations.tr;
    if (_saving || _loadingResources || _resourceError != null) return;
    final formOk = _formKey.currentState!.validate();

    final daysOk = _days.isNotEmpty;
    final timesOk =
        _end.hour * 60 + _end.minute > _start.hour * 60 + _start.minute;

    setState(() {
      _daysError = daysOk ? null : tr('Pick at least one day');
      _timeError = timesOk ? null : tr('End time must be after the start time');
    });

    if (!formOk || !daysOk || !timesOk) return;

    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await _service.save(
        id: widget.schedule?.id,
        courseId: widget.course.id,
        teacherId: _teacherId!,
        roomId: _roomId!,
        shift: _shift,
        days: [
          for (final d in _allDays)
            if (_days.contains(d)) d,
        ],
        start: _fmt(_start),
        end: _fmt(_end),
        capacity: int.parse(_capacityCtrl.text.trim()),
        startDate: _dateText(_startDate!),
        endDate: _dateText(_endDate!),
        isActive: _active,
      );

      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        AppToast(_isEdit ? tr('Schedule updated.') : tr('Schedule created.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr('Something went wrong. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          widget.courseSetup
              ? context.tr('Class setup')
              : _isEdit
              ? context.tr('Edit schedule')
              : context.tr('New schedule'),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FormSectionHeading(title: context.tr('Teacher and room')),
                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 16),
                    ],
                    if (_loadingResources)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_resourceError != null) ...[
                      ErrorBanner(_resourceError!),
                      TextButton(
                        onPressed: _loadResources,
                        child: Text(context.tr('Try again')),
                      ),
                    ] else ...[
                      OptionSheetField<int>(
                        key: ValueKey('teacher-$_teacherId'),
                        initialValue: _teacherId,
                        label: context.tr('Teacher'),
                        icon: Icons.person_outline,
                        showSubtitleInField: false,
                        options: [
                          for (final teacher in _teachers)
                            SheetOption(
                              value: teacher.id,
                              title: teacher.name,
                              subtitle: !teacher.isActive
                                  ? context.tr('Inactive')
                                  : [teacher.phone, teacher.email]
                                        .whereType<String>()
                                        .map((value) => value.trim())
                                        .where((value) => value.isNotEmpty)
                                        .firstOrNull,
                              muted: !teacher.isActive,
                              leading: UserAvatar(
                                name: teacher.name,
                                url: teacher.profileImageUrl,
                                role: 'teacher',
                                gender: teacher.gender,
                                radius: 20,
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (id) => setState(() => _teacherId = id),
                        validator: (id) =>
                            id == null ? context.tr('Choose a teacher') : null,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _saving
                              ? null
                              : () => _addResource(SchoolResourceKind.teacher),
                          child: Text(context.tr('Add teacher')),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OptionSheetField<int>(
                        key: ValueKey('room-$_roomId'),
                        initialValue: _roomId,
                        label: context.tr('Room'),
                        icon: Icons.meeting_room_outlined,
                        options: [
                          for (final room in _rooms)
                            SheetOption(
                              value: room.id,
                              title: room.name,
                              subtitle: [
                                context.tr('{0} seats', [room.capacity]),
                                if (room.location?.trim().isNotEmpty == true)
                                  room.location!.trim(),
                                if (!room.isActive) context.tr('Inactive'),
                              ].join(' · '),
                              muted: !room.isActive,
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.meeting_room_outlined,
                                  size: 20,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (id) => setState(() {
                                _roomId = id;
                                final room = _selectedRoom;
                                final capacity =
                                    int.tryParse(_capacityCtrl.text) ?? 30;
                                if (room != null && capacity > room.capacity!) {
                                  _capacityCtrl.text = '${room.capacity}';
                                }
                              }),
                        validator: (id) =>
                            id == null ? context.tr('Choose a room') : null,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _saving
                              ? null
                              : () => _addResource(SchoolResourceKind.room),
                          child: Text(context.tr('Add room')),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _capacityCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Schedule capacity'),
                        hintText: context.tr('Enter number of seats'),
                        prefixIcon: const Icon(Icons.event_seat_outlined),
                        helperText: _selectedRoom == null
                            ? null
                            : context.tr("Room limit: {0} seats", [
                                _selectedRoom!.capacity,
                              ]),
                      ),
                      validator: (value) {
                        final count = int.tryParse(value?.trim() ?? '');
                        if (count == null || count < 1 || count > 500) {
                          return context.tr('Enter 1 to 500 seats');
                        }
                        if (_selectedRoom != null &&
                            count > _selectedRoom!.capacity!) {
                          return context.tr("Room limit: {0} seats", [
                            _selectedRoom!.capacity,
                          ]);
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    FormSectionHeading(title: context.tr('Class dates')),
                    _dateFields(),
                    const SizedBox(height: 24),
                    FormSectionHeading(title: context.tr('Weekly timetable')),
                    _shiftPicker(),
                    const SizedBox(height: 20),
                    _daysDropdown(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeBox(
                            label: context.tr('Start time'),
                            value: _fmt(_start),
                            onTap: () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeBox(
                            label: context.tr('End time'),
                            value: _fmt(_end),
                            onTap: () => _pickTime(isStart: false),
                          ),
                        ),
                      ],
                    ),
                    if (_timeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _timeError!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    SwitchCard(
                      label: _active
                          ? context.tr('Open for enrollment')
                          : context.tr('Enrollment closed'),
                      value: _active,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _active = value),
                    ),
                    if (!(widget.isCoursePublished ?? widget.course.isActive))
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          context.tr(
                            'Draft course · Publish from Schedules when ready.',
                          ),
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed:
                          _saving ||
                              _loadingResources ||
                              _resourceError != null ||
                              _teachers.isEmpty ||
                              _rooms.isEmpty
                          ? null
                          : _save,
                      child: _saving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onInk,
                              ),
                            )
                          : Text(
                              _isEdit || widget.courseSetup
                                  ? context.tr('Save')
                                  : context.tr('Create'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimeBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.schedule),
        ),
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  const _ShiftCard({
    super.key,
    required this.label,
    required this.time,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.onInk : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.ink : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.ink : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected ? AppColors.onInk : AppColors.muted,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    time,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected
                          ? AppColors.onInk.withValues(alpha: 0.7)
                          : AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
