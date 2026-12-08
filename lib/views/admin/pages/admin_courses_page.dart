import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/viewmodels/course_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

class AdminCoursesPage extends StatelessWidget {
  const AdminCoursesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CourseViewModel()
        ..load()
        ..loadOptions(),
      child: const _CoursesView(),
    );
  }
}

class _CoursesView extends StatefulWidget {
  const _CoursesView();

  @override
  State<_CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends State<_CoursesView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _snack(String text, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: error ? AppColors.error : AppColors.success,
        ),
      );
  }

  // Add (existing == null) or Edit. Dialog on wide screens, bottom sheet on phones.
  Future<void> _openForm({CourseModel? existing, required bool wide}) async {
    final vm = context.read<CourseViewModel>();
    await vm.loadOptions();
    if (!mounted) return;

    final saved = wide
        ? await showDialog<bool>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _CourseForm(vm: vm, existing: existing),
              ),
            ),
          )
        : await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            backgroundColor: Colors.white,
            builder: (sheetContext) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: _CourseForm(vm: vm, existing: existing),
            ),
          );

    if (saved == true && mounted) {
      _snack(vm.message ?? 'Saved');
    }
  }

  Future<void> _confirmDelete(CourseModel c) async {
    final vm = context.read<CourseViewModel>();

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var busy = false;
        return StatefulBuilder(
          builder: (context, setDialog) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Delete course?'),
            content: Text(
              'Delete ${c.code} - "${c.name}"?\n\n'
              'This also deletes all of its enrollments, attendance records, '
              'grades and timetable entries. This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: busy
                    ? null
                    : () async {
                        setDialog(() => busy = true);
                        final done = await vm.remove(c.id);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, done);
                        }
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Delete'),
              ),
            ],
          ),
        );
      },
    );

    if (ok == null || !mounted) return;
    _snack(vm.message ?? '', error: !ok);
  }

  // Phone: tap a card to see Edit / Delete.
  Future<void> _showActions(CourseModel c) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                '${c.code} - ${c.name}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
              title: const Text('Edit'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text(
                'Delete',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'edit') {
      _openForm(existing: c, wide: false);
    } else if (action == 'delete') {
      _confirmDelete(c);
    }
  }

  Widget _searchRow(CourseViewModel vm) {
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TextField(
              controller: _searchController,
              onChanged: vm.setSearch,
              decoration: const InputDecoration(
                hintText: 'Search by code or name...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: () {
            vm.load();
            vm.loadOptions();
          },
        ),
      ],
    );
  }

  Widget _content(CourseViewModel vm, bool wide) {
    if (vm.isLoading && vm.courses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.error != null) {
      return _MessageView(
        icon: Icons.cloud_off_outlined,
        title: vm.error!,
        buttonText: 'Retry',
        onPressed: vm.load,
      );
    }

    if (vm.courses.isEmpty) {
      final searching = _searchController.text.trim().isNotEmpty;
      return _MessageView(
        icon: Icons.menu_book_outlined,
        title: searching ? 'No courses found' : 'No courses yet',
        buttonText: searching ? null : 'Add Course',
        onPressed: () => _openForm(wide: wide),
      );
    }

    if (wide) {
      return ListView.separated(
        itemCount: vm.courses.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, color: _borderColor),
        itemBuilder: (context, i) {
          final c = vm.courses[i];
          return _CourseRow(
            course: c,
            onEdit: () => _openForm(existing: c, wide: true),
            onDelete: () => _confirmDelete(c),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: vm.courses.length,
      itemBuilder: (context, i) {
        final c = vm.courses[i];
        return _CourseCard(course: c, onTap: () => _showActions(c));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: wide
              ? null
              : FloatingActionButton(
                  tooltip: 'Add Course',
                  onPressed: () => _openForm(wide: false),
                  child: const Icon(Icons.add),
                ),
          body: wide
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(child: _searchRow(vm)),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: () => _openForm(wide: true),
                                icon: const Icon(Icons.add),
                                label: const Text('Add Course'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: _borderColor),
                        const _TableHeader(),
                        const Divider(height: 1, color: _borderColor),
                        Expanded(child: _content(vm, true)),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                      child: _searchRow(vm),
                    ),
                    Expanded(child: _content(vm, false)),
                  ],
                ),
        );
      },
    );
  }
}

// ---------- Wide screen: table header and row ----------

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.textGrey,
      fontSize: 13,
    );
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: const Row(
        children: [
          Expanded(flex: 2, child: Text('Code', style: style)),
          Expanded(flex: 4, child: Text('Course name', style: style)),
          Expanded(flex: 3, child: Text('Department', style: style)),
          Expanded(flex: 3, child: Text('Lecturer', style: style)),
          SizedBox(
            width: 96,
            child: Text('Actions', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CourseRow({
    required this.course,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _optionalText(String? value, String emptyText) {
    return Text(
      value ?? emptyText,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: value == null ? AppColors.textGrey : AppColors.textDark,
        fontStyle: value == null ? FontStyle.italic : FontStyle.normal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      hoverColor: AppColors.primaryLight.withValues(alpha: 0.5),
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _CodeChip(code: course.code),
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                course.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: _optionalText(course.departmentName, 'No department'),
            ),
            Expanded(
              flex: 3,
              child: _optionalText(course.lecturerName, 'No lecturer'),
            ),
            SizedBox(
              width: 96,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined,
                        color: AppColors.primary),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.error),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeChip extends StatelessWidget {
  final String code;

  const _CodeChip({required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        code,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

// ---------- Phone: card ----------

class _CourseCard extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onTap;

  const _CourseCard({required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CodeChip(code: course.code),
                    const SizedBox(height: 8),
                    Text(
                      course.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.departmentName ?? 'No department',
                      style: const TextStyle(color: AppColors.textGrey),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      course.lecturerName == null
                          ? 'No lecturer'
                          : 'Lecturer: ${course.lecturerName}',
                      style: const TextStyle(color: AppColors.textGrey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_vert, color: AppColors.textGrey),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Empty and error state ----------

class _MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? buttonText;
  final VoidCallback onPressed;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.onPressed,
    this.buttonText,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.accent),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textGrey,
              ),
            ),
            if (buttonText != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onPressed, child: Text(buttonText!)),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------- Add / Edit form (used in the dialog and the bottom sheet) ----------

class _CourseForm extends StatefulWidget {
  final CourseViewModel vm;
  final CourseModel? existing;

  const _CourseForm({required this.vm, this.existing});

  @override
  State<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<_CourseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  int? _departmentId;
  int? _lecturerId;
  String? _error;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: widget.existing?.code ?? '');
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _departmentId = widget.existing?.departmentId;
    _lecturerId = widget.existing?.lecturerId;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final ok = await widget.vm.save(
      id: widget.existing?.id,
      code: _code.text.trim().toUpperCase(),
      name: _name.text.trim(),
      departmentId: _departmentId,
      lecturerId: _lecturerId,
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
    final departments = widget.vm.departments;
    final lecturers = widget.vm.lecturers;

    final deptItems = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('None')),
      ...departments.map(
        (d) => DropdownMenuItem<int?>(value: d.id, child: Text(d.name)),
      ),
    ];
    // Keep the current value selectable even if the list did not load.
    if (_departmentId != null &&
        !departments.any((d) => d.id == _departmentId)) {
      deptItems.add(
        DropdownMenuItem<int?>(
          value: _departmentId,
          child: Text(
              widget.existing?.departmentName ?? 'Department #$_departmentId'),
        ),
      );
    }

    final lecturerItems = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('None')),
      ...lecturers.map(
        (l) => DropdownMenuItem<int?>(value: l.id, child: Text(l.name)),
      ),
    ];
    if (_lecturerId != null && !lecturers.any((l) => l.id == _lecturerId)) {
      lecturerItems.add(
        DropdownMenuItem<int?>(
          value: _lecturerId,
          child: Text(widget.existing?.lecturerName ?? 'Lecturer #$_lecturerId'),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Course' : 'Add Course',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _code,
              enabled: !_saving,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Course code (for example IT101)',
                prefixIcon: Icon(Icons.tag),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Please enter the course code';
                if (text.length < 2) return 'Code is too short';
                if (text.length > 20) return 'Code is too long (max 20)';
                if (text.contains(' ')) return 'Code cannot contain spaces';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Course name',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Please enter the course name';
                if (text.length < 2) return 'Name is too short';
                if (text.length > 80) return 'Name is too long (max 80)';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _departmentId,
              isExpanded: true,
              items: deptItems,
              onChanged:
                  _saving ? null : (v) => setState(() => _departmentId = v),
              decoration: const InputDecoration(
                labelText: 'Department (optional)',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _lecturerId,
              isExpanded: true,
              items: lecturerItems,
              onChanged:
                  _saving ? null : (v) => setState(() => _lecturerId = v),
              decoration: const InputDecoration(
                labelText: 'Lecturer (optional)',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save'),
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
