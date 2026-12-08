import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/student_model.dart';
import 'package:ums_app/viewmodels/student_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

void _showSnack(BuildContext context, String? text, {required bool isError}) {
  if (text == null || text.isEmpty) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.error : AppColors.success,
    ),
  );
}

Future<void> _openForm(BuildContext context, {StudentModel? existing}) async {
  final vm = context.read<StudentViewModel>();
  if (vm.departments.isEmpty) await vm.loadDepartments();
  if (!context.mounted) return;

  final isWide = MediaQuery.of(context).size.width >= 700;
  final form = _StudentForm(vm: vm, existing: existing);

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

Future<void> _confirmDelete(BuildContext context, StudentModel student) async {
  final vm = context.read<StudentViewModel>();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete student'),
      content: Text(
        'Delete ${student.name} (@${student.username})?\n\n'
        'Their enrollments, attendance and grades will be deleted too. '
        'This cannot be undone.',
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

  final ok = await vm.remove(student.id);
  if (!context.mounted) return;
  _showSnack(context, vm.message, isError: !ok);
}

// Narrow screens: tap a card to choose Edit or Delete
void _showActions(BuildContext context, StudentModel student) {
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(ctx);
              _openForm(context, existing: student);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.error),
            title: const Text('Delete'),
            onTap: () {
              Navigator.pop(ctx);
              _confirmDelete(context, student);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class AdminStudentsPage extends StatelessWidget {
  const AdminStudentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StudentViewModel()
        ..load()
        ..loadDepartments(),
      child: const _StudentsView(),
    );
  }
}

class _StudentsView extends StatelessWidget {
  const _StudentsView();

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
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add student'),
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

// ---------- Toolbar: search, refresh, add ----------

class _Toolbar extends StatelessWidget {
  final bool isWide;

  const _Toolbar({required this.isWide});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<StudentViewModel>();

    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: vm.setSearch,
            decoration: const InputDecoration(
              hintText: 'Search by name or username',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Refresh',
          onPressed: vm.load,
          icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
        ),
        if (isWide) ...[
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add student'),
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
    final vm = context.watch<StudentViewModel>();

    if (vm.isLoading && vm.students.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.error != null && vm.students.isEmpty) {
      return _CenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: vm.error!,
        onRetry: vm.load,
      );
    }
    if (vm.students.isEmpty) {
      return const _CenteredMessage(
        icon: Icons.school_outlined,
        text: 'No students found',
      );
    }

    if (!isWide) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: vm.students.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _StudentCard(student: vm.students[i]),
      );
    }

    return Column(
      children: [
        const _TableHeader(),
        const Divider(height: 1, color: _borderColor),
        Expanded(
          child: ListView.separated(
            itemCount: vm.students.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: _borderColor),
            itemBuilder: (context, i) => _StudentRow(student: vm.students[i]),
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
          Expanded(flex: 3, child: Text('Name', style: style)),
          Expanded(flex: 2, child: Text('Username', style: style)),
          Expanded(flex: 3, child: Text('Department', style: style)),
          SizedBox(width: 96, child: Text('Actions', style: style)),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;

  const _Avatar(this.name);

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.primaryLight,
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  final StudentModel student;

  const _StudentRow({required this.student});

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<StudentViewModel>().isBusy;

    return InkWell(
      hoverColor: AppColors.background,
      onTap: busy ? null : () => _openForm(context, existing: student),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  _Avatar(student.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      student.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(flex: 2, child: Text('@${student.username}')),
            Expanded(
              flex: 3,
              child: Text(
                student.departmentName ?? '-',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(
              width: 96,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    onPressed: busy
                        ? null
                        : () => _openForm(context, existing: student),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                    onPressed: busy
                        ? null
                        : () => _confirmDelete(context, student),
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

class _StudentCard extends StatelessWidget {
  final StudentModel student;

  const _StudentCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showActions(context, student),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: [
              _Avatar(student.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${student.username}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      student.departmentName ?? 'No department',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textGrey,
                      ),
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

// ---------- Add / Edit form ----------

class _StudentForm extends StatefulWidget {
  final StudentViewModel vm;
  final StudentModel? existing;

  const _StudentForm({required this.vm, this.existing});

  @override
  State<_StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<_StudentForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  int? _departmentId;
  bool _hidePassword = true;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameController.text = e.name;
      _usernameController.text = e.username;
      _emailController.text = e.email ?? '';
      _departmentId = e.departmentId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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
      name: _nameController.text,
      username: _usernameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      departmentId: _departmentId,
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
    final selected = departments.any((d) => d.id == _departmentId)
        ? _departmentId
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit student' : 'Add student',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter the name'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _usernameController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Username',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Please enter a username';
                if (value.contains(' ')) return 'No spaces in the username';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              enabled: !_saving,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (optional)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isNotEmpty &&
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              enabled: !_saving,
              obscureText: _hidePassword,
              decoration: InputDecoration(
                labelText: _isEdit ? 'New password (optional)' : 'Password',
                helperText: _isEdit
                    ? 'Leave empty to keep the current password'
                    : null,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (v) {
                final value = v ?? '';
                if (!_isEdit && value.isEmpty) return 'Please enter a password';
                if (value.isNotEmpty && value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Department',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('No department'),
                ),
                for (final d in departments)
                  DropdownMenuItem<int?>(
                    value: d.id,
                    child: Text(d.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (v) => setState(() => _departmentId = v),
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
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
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
                        : Text(_isEdit ? 'Save changes' : 'Add student'),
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
