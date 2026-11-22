import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/shift_style.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import 'school_resource_form_screen.dart';
import '../../services/schedule_manage_service.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';

class ScheduleFormScreen extends StatefulWidget {
  final Course course;

  /// null = create a new schedule, otherwise edit this one.
  final Schedule? schedule;

  const ScheduleFormScreen({super.key, required this.course, this.schedule});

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
  late final TextEditingController _capacityCtrl;

  late String _shift;
  late Set<String> _days;
  late TimeOfDay _start;
  late TimeOfDay _end;
  bool _timesTouched = false;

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
    _loadResources();
  }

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
      );

      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Schedule updated.' : 'Schedule created.'),
        ),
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
        child: Center(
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
                    Text(
                      widget.course.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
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
                      DropdownButtonFormField<int>(
                        key: ValueKey('teacher-$_teacherId'),
                        initialValue: _teacherId,
                        isExpanded: true,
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
                      DropdownButtonFormField<int>(
                        key: ValueKey('room-$_roomId'),
                        initialValue: _roomId,
                        isExpanded: true,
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
                    Text('Shift', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final shift in const [
                          'morning',
                          'afternoon',
                          'evening',
                        ])
                          CategoryChip(
                            label: shift[0].toUpperCase() + shift.substring(1),
                            icon: shiftStyle(shift).icon,
                            color: shiftStyle(shift).color,
                            selected: _shift == shift,
                            onTap: () => _setShift(shift),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('Days', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in _allDays)
                          _DayChip(
                            label: d,
                            selected: _days.contains(d),
                            onTap: () => setState(() {
                              _daysError = null;
                              if (!_days.remove(d)) _days.add(d);
                            }),
                          ),
                      ],
                    ),
                    if (_daysError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _daysError!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeBox(
                            label: 'Start',
                            value: _fmt(_start),
                            onTap: () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeBox(
                            label: 'End',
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
                          : Text(_isEdit ? 'Save changes' : 'Create schedule'),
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

class _DayChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.selected : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.line,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 52,
          height: 42,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primary : AppColors.ink,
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
