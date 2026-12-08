import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/timetable_model.dart';
import 'package:ums_app/viewmodels/timetable_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _parseTime(String text) {
  final parts = text.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return TimeOfDay(hour: h, minute: m);
}

void _showSnack(BuildContext context, String? text, {required bool isError}) {
  if (text == null || text.isEmpty) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.error : AppColors.success,
    ),
  );
}

Future<void> _openForm(
  BuildContext context, {
  TimetableModel? existing,
}) async {
  final vm = context.read<TimetableViewModel>();
  if (vm.courses.isEmpty) await vm.loadCourses();
  if (!context.mounted) return;

  final isWide = MediaQuery.of(context).size.width >= 700;
  final form = _TimetableForm(vm: vm, existing: existing);

  bool? saved;
  if (isWide) {
    saved = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: form,
        ),
      ),
    );
  } else {
    saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: form,
      ),
    );
  }

  if (saved == true && context.mounted) {
    _showSnack(context, vm.message, isError: false);
  }
}

Future<void> _confirmDelete(BuildContext context, TimetableModel item) async {
  final vm = context.read<TimetableViewModel>();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete class'),
      content: Text(
        'Delete ${item.courseCode} on ${item.day} '
        '(${item.startTime} - ${item.endTime})?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final ok = await vm.remove(item.id);
  if (!context.mounted) return;
  _showSnack(context, vm.message, isError: !ok);
}

class AdminTimetablePage extends StatelessWidget {
  const AdminTimetablePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TimetableViewModel()
        ..load()
        ..loadCourses(),
      child: const _TimetableView(),
    );
  }
}

class _TimetableView extends StatelessWidget {
  const _TimetableView();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderColor),
              ),
              child: const Column(
                children: [
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: _Toolbar(isWide: true),
                  ),
                  Divider(height: 1, color: _borderColor),
                  Expanded(child: _ListBody(isWide: true)),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Add class'),
          ),
          body: const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                _Toolbar(isWide: false),
                SizedBox(height: 12),
                Expanded(child: _ListBody(isWide: false)),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------- Toolbar: day filter, refresh, add ----------

class _Toolbar extends StatelessWidget {
  final bool isWide;

  const _Toolbar({required this.isWide});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TimetableViewModel>();

    Widget chip(String label, String? day) {
      final selected = vm.day == day;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => vm.setDay(day),
          selectedColor: AppColors.primaryLight,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textGrey,
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                chip('All', null),
                for (final day in _days) chip(day.substring(0, 3), day),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          onPressed: vm.load,
          icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
        ),
        if (isWide) ...[
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Add class'),
          ),
        ],
      ],
    );
  }
}

// ---------- List ----------

class _ListBody extends StatelessWidget {
  final bool isWide;

  const _ListBody({required this.isWide});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TimetableViewModel>();

    if (vm.isLoading && vm.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.error != null && vm.items.isEmpty) {
      return _CenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: vm.error!,
        onRetry: vm.load,
      );
    }
    if (vm.items.isEmpty) {
      return const _CenteredMessage(
        icon: Icons.calendar_month_outlined,
        text: 'No classes found',
      );
    }

    if (!isWide) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: vm.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _ClassCard(item: vm.items[i]),
      );
    }

    return Column(
      children: [
        const _TableHeader(),
        const Divider(height: 1, color: _borderColor),
        Expanded(
          child: ListView.separated(
            itemCount: vm.items.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: _borderColor),
            itemBuilder: (context, i) => _ClassRow(item: vm.items[i]),
          ),
        ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    );
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: const Row(
        children: [
          SizedBox(width: 120, child: Text('Day', style: style)),
          SizedBox(width: 140, child: Text('Time', style: style)),
          Expanded(flex: 3, child: Text('Course', style: style)),
          Expanded(flex: 2, child: Text('Lecturer', style: style)),
          SizedBox(width: 90, child: Text('Room', style: style)),
          SizedBox(width: 96, child: Text('Actions', style: style)),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final String day;

  const _DayChip(this.day);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        day,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _ClassRow extends StatelessWidget {
  final TimetableModel item;

  const _ClassRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<TimetableViewModel>().isBusy;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _DayChip(item.day),
            ),
          ),
          SizedBox(
            width: 140,
            child: Text(
              '${item.startTime} - ${item.endTime}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${item.courseCode}  ${item.courseName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.lecturerName ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: 90, child: Text(item.room ?? '-')),
          SizedBox(
            width: 96,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined,
                      color: AppColors.primary),
                  onPressed: busy
                      ? null
                      : () => _openForm(context, existing: item),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.error),
                  onPressed: busy ? null : () => _confirmDelete(context, item),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  final TimetableModel item;

  const _ClassCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _DayChip(item.day),
                    const SizedBox(width: 10),
                    Text(
                      '${item.startTime} - ${item.endTime}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${item.courseCode}  ${item.courseName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.lecturerName ?? 'No lecturer'}  |  Room ${item.room ?? '-'}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _openForm(context, existing: item);
              } else {
                _confirmDelete(context, item);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Add / Edit form ----------

class _TimetableForm extends StatefulWidget {
  final TimetableViewModel vm;
  final TimetableModel? existing;

  const _TimetableForm({required this.vm, this.existing});

  @override
  State<_TimetableForm> createState() => _TimetableFormState();
}

class _TimetableFormState extends State<_TimetableForm> {
  final _formKey = GlobalKey<FormState>();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _roomController = TextEditingController();

  int? _courseId;
  String? _day;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _courseId = e.courseId;
      _day = e.day;
      _startController.text = e.startTime;
      _endController.text = e.endTime;
      _roomController.text = e.room ?? '';
    }
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _parseTime(controller.text) ?? const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => controller.text = _fmtTime(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_endController.text.compareTo(_startController.text) <= 0) {
      setState(() => _error = 'End time must be after start time');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final ok = await widget.vm.save(
      id: widget.existing?.id,
      courseId: _courseId!,
      day: _day!,
      startTime: _startController.text,
      endTime: _endController.text,
      room: _roomController.text,
    );

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.vm.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = widget.vm.courses;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit class' : 'Add class',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              initialValue: _courseId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Course',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              items: [
                for (final c in courses)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      '${c.code}  ${c.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _saving ? null : (v) => setState(() => _courseId = v),
              validator: (v) => v == null ? 'Please choose a course' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _day,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Day',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              items: [
                for (final d in _days) DropdownMenuItem(value: d, child: Text(d)),
              ],
              onChanged: _saving ? null : (v) => setState(() => _day = v),
              validator: (v) => v == null ? 'Please choose a day' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _startController,
                    readOnly: true,
                    enabled: !_saving,
                    onTap: () => _pickTime(_startController),
                    decoration: const InputDecoration(
                      labelText: 'Start time',
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Choose a time' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _endController,
                    readOnly: true,
                    enabled: !_saving,
                    onTap: () => _pickTime(_endController),
                    decoration: const InputDecoration(
                      labelText: 'End time',
                      prefixIcon: Icon(Icons.access_time_filled),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Choose a time' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _roomController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Room (optional)',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEdit ? 'Save changes' : 'Add class'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Small shared widget ----------

class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const _CenteredMessage({
    required this.icon,
    required this.text,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.textGrey),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}