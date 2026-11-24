import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/shift_style.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import 'school_resource_form_screen.dart';
import '../../services/schedule_manage_service.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/form_section_heading.dart';
import '../../widgets/switch_card.dart';

class ScheduleFormScreen extends StatefulWidget {
  final Course course;
  final bool? isCoursePublished;

  /// null = create a new schedule, otherwise edit this one.
  final Schedule? schedule;

  const ScheduleFormScreen({
    super.key,
    required this.course,
    this.schedule,
    this.isCoursePublished,
  });

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  static const _allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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

  Future<void> _pickDateRange() async {
    final hasRange =
        _startDate != null &&
        _endDate != null &&
        !_endDate!.isBefore(_startDate!);
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: hasRange
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Class dates',
      saveText: 'Done',
      confirmText: 'Done',
      builder: (context, child) => DatePickerTheme(
        data: DatePickerTheme.of(context).copyWith(
          headerHeadlineStyle: Theme.of(context).textTheme.titleLarge,
          rangePickerHeaderHeadlineStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: MediaQuery.sizeOf(context).width < 360 ? 14 : 18,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked.start;
      _endDate = picked.end;
    });
  }

  Widget _dateRangeField() {
    final hasRange = _startDate != null && _endDate != null;
    return TextFormField(
      key: ValueKey('dates-$_startDate-$_endDate'),
      initialValue: hasRange
          ? '${_dateText(_startDate!)} – ${_dateText(_endDate!)}'
          : '',
      readOnly: true,
      enabled: !_saving,
      onTap: _pickDateRange,
      decoration: const InputDecoration(
        labelText: 'Date range',
        hintText: 'Select start and end dates',
        prefixIcon: Icon(Icons.date_range_outlined),
      ),
      validator: (_) {
        if (!hasRange) return 'Select start and end dates';
        if (_endDate!.isBefore(_startDate!)) {
          return 'Must follow start date';
        }
        return null;
      },
    );
  }

  Widget _daysDropdown() => LayoutBuilder(
    builder: (context, constraints) => MenuAnchor(
      controller: _daysMenu,
      consumeOutsideTap: true,
      style: MenuStyle(
        minimumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 0)),
        maximumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 320)),
      ),
      menuChildren: [
        for (final day in _allDays)
          CheckboxMenuButton(
            value: _days.contains(day),
            closeOnActivate: false,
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
            child: Text(day),
          ),
      ],
      builder: (context, controller, child) => InkWell(
        key: const ValueKey('schedule-days'),
        borderRadius: BorderRadius.circular(12),
        onTap: _saving
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Days',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            prefixIcon: const Icon(Icons.calendar_view_week_outlined),
            suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            enabled: !_saving,
            errorText: _daysError,
          ),
          child: Text(
            _days.isEmpty
                ? 'Select days'
                : _allDays.where(_days.contains).join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _days.isEmpty
                ? const TextStyle(color: AppColors.muted)
                : null,
          ),
        ),
      ),
    ),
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
          _resourceError = 'Could not load teachers and rooms.';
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
    if (_saving || _loadingResources || _resourceError != null) return;
    final formOk = _formKey.currentState!.validate();

    final daysOk = _days.isNotEmpty;
    final timesOk =
        _end.hour * 60 + _end.minute > _start.hour * 60 + _start.minute;

    setState(() {
      _daysError = daysOk ? null : 'Pick at least one day';
      _timeError = timesOk ? null : 'End time must be after the start time';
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
        AppToast(_isEdit ? 'Schedule updated.' : 'Schedule created.'),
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
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GradientScaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit schedule' : 'New schedule')),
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
                    const FormSectionHeading(title: 'Teacher and room'),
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
                        child: const Text('Try again'),
                      ),
                    ] else ...[
                      AppDropdownField<int>(
                        key: ValueKey('teacher-$_teacherId'),
                        initialValue: _teacherId,
                        decoration: const InputDecoration(
                          labelText: 'Teacher',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        items: [
                          for (final teacher in _teachers)
                            DropdownMenuItem(
                              value: teacher.id,
                              child: Text(
                                '${teacher.name}${teacher.isActive ? '' : ' (inactive)'}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (id) => setState(() => _teacherId = id),
                        validator: (id) =>
                            id == null ? 'Choose a teacher' : null,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _saving
                              ? null
                              : () => _addResource(SchoolResourceKind.teacher),
                          child: const Text('Add teacher'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppDropdownField<int>(
                        key: ValueKey('room-$_roomId'),
                        initialValue: _roomId,
                        decoration: const InputDecoration(
                          labelText: 'Room',
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                        ),
                        items: [
                          for (final room in _rooms)
                            DropdownMenuItem(
                              value: room.id,
                              child: Text(
                                '${room.name} · ${room.capacity} seats${room.isActive ? '' : ' (inactive)'}',
                                overflow: TextOverflow.ellipsis,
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
                        validator: (id) => id == null ? 'Choose a room' : null,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _saving
                              ? null
                              : () => _addResource(SchoolResourceKind.room),
                          child: const Text('Add room'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _capacityCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Schedule capacity',
                        hintText: 'Enter number of seats',
                        prefixIcon: const Icon(Icons.event_seat_outlined),
                        helperText: _selectedRoom == null
                            ? null
                            : 'Room limit: ${_selectedRoom!.capacity} seats',
                      ),
                      validator: (value) {
                        final count = int.tryParse(value?.trim() ?? '');
                        if (count == null || count < 1 || count > 500) {
                          return 'Enter 1 to 500 seats';
                        }
                        if (_selectedRoom != null &&
                            count > _selectedRoom!.capacity!) {
                          return 'Room limit: ${_selectedRoom!.capacity} seats';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    const FormSectionHeading(title: 'Class dates'),
                    _dateRangeField(),
                    const SizedBox(height: 24),
                    const FormSectionHeading(title: 'Weekly timetable'),
                    AppDropdownField<String>(
                      initialValue: _shift,
                      decoration: InputDecoration(
                        labelText: 'Shift',
                        prefixIcon: Icon(shiftStyle(_shift).icon),
                      ),
                      items: [
                        for (final shift in _shiftDefaults.keys)
                          DropdownMenuItem(
                            value: shift,
                            child: Text(
                              shift[0].toUpperCase() + shift.substring(1),
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (shift) {
                              if (shift != null) _setShift(shift);
                            },
                    ),
                    const SizedBox(height: 20),
                    _daysDropdown(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeBox(
                            label: 'Start time',
                            value: _fmt(_start),
                            onTap: () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeBox(
                            label: 'End time',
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
                          ? 'Open for enrollment'
                          : 'Enrollment closed',
                      value: _active,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _active = value),
                    ),
                    if (!(widget.isCoursePublished ?? widget.course.isActive))
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Draft course · Publish from Schedules when ready.',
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
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isEdit ? 'Save' : 'Create'),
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
